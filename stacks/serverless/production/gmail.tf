data "aws_kms_alias" "gmail_refresh_tokens" {
  name = "alias/bflow-gmail-refresh-tokens"
}

locals {
  gmail_database_parameter_arn = local.write_parameter_arns["gmail"]
  gmail_api_base_url = (
    var.gmail_api_base_url != "" ? trimsuffix(var.gmail_api_base_url, "/") :
    "${aws_apigatewayv2_api.read_api.api_endpoint}/${aws_apigatewayv2_stage.read_api.name}"
  )
  gmail_secrets_runtime = [
    {
      Sid      = "ReadGmailOAuthClientSecret"
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = [var.gmail_oauth_secret_arn]
    },
    {
      Sid      = "DecryptGmailRefreshTokens"
      Effect   = "Allow"
      Action   = ["kms:Decrypt"]
      Resource = [data.aws_kms_alias.gmail_refresh_tokens.target_key_arn]
    }
  ]
  gmail_database_read_runtime = [
    {
      Sid      = "ReadGmailDatabaseParameter"
      Effect   = "Allow"
      Action   = ["ssm:GetParameter"]
      Resource = [local.gmail_database_parameter_arn]
    },
    {
      Sid      = "DecryptGmailDatabaseParameter"
      Effect   = "Allow"
      Action   = ["kms:Decrypt"]
      Resource = "*"
      Condition = {
        StringEquals               = { "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}" }
        "ForAnyValue:StringEquals" = { "kms:EncryptionContext:PARAMETER_ARN" = [local.gmail_database_parameter_arn] }
      }
    }
  ]
}

resource "aws_sqs_queue" "gmail_imports_dlq" {
  name                      = "bflow-gmail-imports-dlq"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
  tags                      = var.tags
}

resource "aws_sqs_queue" "gmail_imports" {
  name                       = "bflow-gmail-imports"
  visibility_timeout_seconds = 900
  message_retention_seconds  = 1209600
  sqs_managed_sse_enabled    = true
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.gmail_imports_dlq.arn
    maxReceiveCount     = 5
  })
  tags = var.tags
}

resource "aws_sqs_queue" "gmail_auto_sync_dlq" {
  name                      = "bflow-gmail-auto-sync-dlq.fifo"
  fifo_queue                = true
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
  tags                      = var.tags
}

resource "aws_sqs_queue" "gmail_auto_sync" {
  name                        = "bflow-gmail-auto-sync.fifo"
  fifo_queue                  = true
  content_based_deduplication = false
  visibility_timeout_seconds  = 900
  message_retention_seconds   = 1209600
  sqs_managed_sse_enabled     = true
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.gmail_auto_sync_dlq.arn
    maxReceiveCount     = 5
  })
  tags = var.tags
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_cloudwatch_log_group" "gmail_jobs" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = "/aws/lambda/bflow-gmail-jobs"
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "gmail_jobs" {
  name = "bflow-gmail-jobs-execution"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "lambda.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "gmail_jobs" {
  name = "bflow-gmail-jobs-runtime"
  role = aws_iam_role.gmail_jobs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Sid      = "WriteGmailJobLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.gmail_jobs.arn}:*"
      }
      ], local.gmail_database_read_runtime, [
      {
        Sid      = "QueueGmailAutoSyncJobs"
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = [aws_sqs_queue.gmail_auto_sync.arn]
      }
    ])
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "gmail_jobs" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name                  = "bflow-gmail-jobs"
  role                           = aws_iam_role.gmail_jobs.arn
  filename                       = "${path.module}/../dist/gmail-jobs.zip"
  source_code_hash               = filebase64sha256("${path.module}/../dist/gmail-jobs.zip")
  handler                        = "bootstrap"
  runtime                        = "provided.al2023"
  architectures                  = ["arm64"]
  memory_size                    = 256
  timeout                        = 120
  reserved_concurrent_executions = 1

  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = {
      DATABASE_URL_PARAMETER_NAME = var.write_database_url_parameter_names["gmail"]
      DB_POOL_MAX_CONNS           = tostring(var.db_pool_max_conns)
      GMAIL_AUTO_SYNC_QUEUE_URL   = aws_sqs_queue.gmail_auto_sync.url
      LOG_LEVEL                   = "INFO"
    }
  }
  depends_on = [aws_cloudwatch_log_group.gmail_jobs]
  tags       = var.tags
}

resource "aws_scheduler_schedule" "gmail_auto_sync" {
  name                = "bflow-gmail-auto-sync"
  description         = "Synchronizes connected Gmail integrations; disabled until the owner enables the Go job."
  schedule_expression = "rate(10 minutes)"
  state               = "DISABLED"
  flexible_time_window { mode = "OFF" }
  target {
    arn      = aws_lambda_function.gmail_jobs.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "gmail-auto-sync" } })
    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }
    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}

resource "aws_scheduler_schedule" "gmail_oauth_state_cleanup" {
  name                         = "bflow-gmail-oauth-state-cleanup"
  description                  = "Removes expired Gmail OAuth state; disabled until the owner enables the Go job."
  schedule_expression          = "cron(20 3 * * ? *)"
  schedule_expression_timezone = "America/El_Salvador"
  state                        = "DISABLED"
  flexible_time_window { mode = "OFF" }
  target {
    arn      = aws_lambda_function.gmail_jobs.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "gmail-oauth-state-cleanup" } })
    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }
    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_cloudwatch_log_group" "gmail_auto_sync" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = "/aws/lambda/bflow-gmail-auto-sync"
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "gmail_auto_sync" {
  name = "bflow-gmail-auto-sync-execution"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "lambda.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "gmail_auto_sync" {
  name = "bflow-gmail-auto-sync-runtime"
  role = aws_iam_role.gmail_auto_sync.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Sid      = "WriteGmailAutoSyncLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.gmail_auto_sync.arn}:*"
      },
      {
        Sid      = "ConsumeGmailAutoSyncJobs"
        Effect   = "Allow"
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes", "sqs:ChangeMessageVisibility"]
        Resource = [aws_sqs_queue.gmail_auto_sync.arn]
      },
      {
        Sid      = "QueueGmailImports"
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = [aws_sqs_queue.gmail_imports.arn]
      }
    ], local.gmail_database_read_runtime, local.gmail_secrets_runtime)
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "gmail_auto_sync" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name                  = "bflow-gmail-auto-sync"
  role                           = aws_iam_role.gmail_auto_sync.arn
  filename                       = "${path.module}/../dist/gmail-auto-sync.zip"
  source_code_hash               = filebase64sha256("${path.module}/../dist/gmail-auto-sync.zip")
  handler                        = "bootstrap"
  runtime                        = "provided.al2023"
  architectures                  = ["arm64"]
  memory_size                    = 512
  timeout                        = 120
  reserved_concurrent_executions = 5

  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = {
      DATABASE_URL_PARAMETER_NAME = var.write_database_url_parameter_names["gmail"]
      DB_POOL_MAX_CONNS           = tostring(var.db_pool_max_conns)
      GMAIL_IMPORT_QUEUE_URL      = aws_sqs_queue.gmail_imports.url
      GMAIL_OAUTH_SECRET_ARN      = var.gmail_oauth_secret_arn
      GMAIL_API_BASE_URL          = local.gmail_api_base_url
      APP_FRONTEND_URL            = var.email_frontend_url
      LOG_LEVEL                   = "INFO"
    }
  }
  depends_on = [aws_cloudwatch_log_group.gmail_auto_sync]
  tags       = var.tags
}

resource "aws_lambda_event_source_mapping" "gmail_auto_sync" {
  event_source_arn        = aws_sqs_queue.gmail_auto_sync.arn
  function_name           = aws_lambda_function.gmail_auto_sync.arn
  batch_size              = 1
  function_response_types = ["ReportBatchItemFailures"]
  scaling_config { maximum_concurrency = 5 }
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_cloudwatch_log_group" "gmail_import" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = "/aws/lambda/bflow-gmail-import"
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "gmail_import" {
  name = "bflow-gmail-import-execution"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "lambda.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "gmail_import" {
  name = "bflow-gmail-import-runtime"
  role = aws_iam_role.gmail_import.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Sid      = "WriteGmailImportLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.gmail_import.arn}:*"
      },
      {
        Sid      = "ConsumeGmailImportQueue"
        Effect   = "Allow"
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes", "sqs:ChangeMessageVisibility"]
        Resource = [aws_sqs_queue.gmail_imports.arn]
      },
      {
        Sid      = "AccessGmailStagingObjects"
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject"]
        Resource = ["arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/tmp/gmail/*"]
      },
      {
        Sid      = "StartGmailExpenseAnalysis"
        Effect   = "Allow"
        Action   = ["textract:StartExpenseAnalysis"]
        Resource = "*"
      }
      ], local.gmail_database_read_runtime, local.gmail_secrets_runtime,
    local.notification_runtime_statements, [local.budget_email_statement])
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "gmail_import" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name                  = "bflow-gmail-import"
  role                           = aws_iam_role.gmail_import.arn
  filename                       = "${path.module}/../dist/gmail-import.zip"
  source_code_hash               = filebase64sha256("${path.module}/../dist/gmail-import.zip")
  handler                        = "bootstrap"
  runtime                        = "provided.al2023"
  architectures                  = ["arm64"]
  memory_size                    = 512
  timeout                        = 120
  reserved_concurrent_executions = var.reserved_concurrent_executions

  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = {
      DATABASE_URL_PARAMETER_NAME             = var.write_database_url_parameter_names["gmail"]
      DB_POOL_MAX_CONNS                       = tostring(var.db_pool_max_conns)
      GMAIL_OAUTH_SECRET_ARN                  = var.gmail_oauth_secret_arn
      GMAIL_API_BASE_URL                      = local.gmail_api_base_url
      APP_FRONTEND_URL                        = var.email_frontend_url
      APP_EMAIL_LOGO_URL                      = var.email_logo_url
      SUPPORT_EMAIL                           = var.support_email
      AWS_SES_FROM_EMAIL_PARAMETER_NAME       = var.ses_from_email_parameter_name
      FCM_SERVICE_ACCOUNT_JSON_PARAMETER_NAME = var.fcm_service_account_json_parameter_name
      RECEIPT_STORAGE_BUCKET                  = var.receipt_storage_bucket
      RECEIPT_OCR_RESULTS_TOPIC_ARN           = aws_sns_topic.receipt_ocr_results.arn
      TEXTRACT_NOTIFICATION_ROLE_ARN          = aws_iam_role.textract_notification.arn
      LOG_LEVEL                               = "INFO"
    }
  }
  depends_on = [aws_cloudwatch_log_group.gmail_import]
  tags       = var.tags
}

resource "aws_lambda_event_source_mapping" "gmail_import" {
  event_source_arn        = aws_sqs_queue.gmail_imports.arn
  function_name           = aws_lambda_function.gmail_import.arn
  batch_size              = 5
  function_response_types = ["ReportBatchItemFailures"]
  scaling_config { maximum_concurrency = 5 }
}
