locals {
  maintenance_log_group_name = "/aws/lambda/bflow-maintenance"
  maintenance_parameter_arn  = "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${var.maintenance_database_url_parameter_name}"
  scheduler_group_arn        = "arn:${data.aws_partition.current.partition}:scheduler:${var.aws_region}:${data.aws_caller_identity.current.account_id}:schedule-group/default"
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_cloudwatch_log_group" "maintenance" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = local.maintenance_log_group_name
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "maintenance" {
  name = "bflow-maintenance-execution"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "maintenance" {
  name = "bflow-maintenance-runtime"
  role = aws_iam_role.maintenance.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "WriteMaintenanceLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.maintenance.arn}:*"
      },
      {
        Sid      = "ReadMaintenanceDatabaseParameter"
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = [local.maintenance_parameter_arn]
      },
      {
        Sid      = "DecryptMaintenanceDatabaseParameter"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}"
          }
          "ForAnyValue:StringEquals" = {
            "kms:EncryptionContext:PARAMETER_ARN" = [local.maintenance_parameter_arn]
          }
        }
      },
      {
        Sid    = "DeleteOrphanedReceiptStorageObjects"
        Effect = "Allow"
        Action = ["s3:DeleteObject"]
        Resource = [
          "arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/users/*",
          "arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/tmp/*",
        ]
      },
      {
        Sid      = "DeleteCognitoAccountAfterGracePeriod"
        Effect   = "Allow"
        Action   = ["cognito-idp:AdminDeleteUser"]
        Resource = "arn:${data.aws_partition.current.partition}:cognito-idp:${var.aws_region}:${data.aws_caller_identity.current.account_id}:userpool/${var.cognito_user_pool_id}"
      }
    ]
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "maintenance" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name                  = "bflow-maintenance"
  role                           = aws_iam_role.maintenance.arn
  filename                       = "${path.module}/${var.maintenance_lambda_zip_path}"
  source_code_hash               = filebase64sha256("${path.module}/${var.maintenance_lambda_zip_path}")
  handler                        = "bootstrap"
  runtime                        = "provided.al2023"
  architectures                  = ["arm64"]
  memory_size                    = 128
  timeout                        = 30
  reserved_concurrent_executions = 1

  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = {
      DATABASE_URL_PARAMETER_NAME   = var.maintenance_database_url_parameter_name
      DB_POOL_MAX_CONNS             = "1"
      LOG_LEVEL                     = "INFO"
      RECEIPT_STORAGE_BUCKET        = var.receipt_storage_bucket
      COGNITO_USER_POOL_ID          = var.cognito_user_pool_id
      ACCOUNT_HARD_DELETION_ENABLED = tostring(var.enable_account_hard_deletion)
    }
  }

  depends_on = [aws_cloudwatch_log_group.maintenance]
  tags       = var.tags
}

resource "aws_iam_role" "scheduler_invoke" {
  name = "bflow-scheduler-invoke"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "scheduler.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          "aws:SourceArn"     = local.scheduler_group_arn
        }
      }
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "scheduler_invoke" {
  name = "bflow-scheduler-invoke-targets"
  role = aws_iam_role.scheduler_invoke.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = ["lambda:InvokeFunction"]
      Resource = [
        aws_lambda_function.maintenance.arn,
        aws_lambda_function.recurring.arn,
        aws_lambda_function.subscription_jobs.arn,
        aws_lambda_function.gmail_jobs.arn,
      ]
    }]
  })
}

resource "aws_scheduler_schedule" "idempotency_cleanup" {
  name                = "bflow-idempotency-cleanup"
  description         = "Deletes expired idempotency keys; disabled until final cutover."
  schedule_expression = "cron(0 0/4 * * ? *)"
  state               = "DISABLED"
  flexible_time_window { mode = "OFF" }

  target {
    arn      = aws_lambda_function.maintenance.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "idempotency-cleanup" } })

    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }

    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}

resource "aws_scheduler_schedule" "wallet_invitation_cleanup" {
  name                = "bflow-wallet-invitation-cleanup"
  description         = "Expires overdue wallet invitations; disabled until final cutover."
  schedule_expression = "cron(0/12 * * * ? *)"
  state               = "DISABLED"
  flexible_time_window { mode = "OFF" }

  target {
    arn      = aws_lambda_function.maintenance.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "wallet-invitation-cleanup" } })

    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }

    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}

resource "aws_scheduler_schedule" "stored_file_cleanup" {
  name                = "bflow-stored-file-cleanup"
  description         = "Deletes only aged, unreferenced stored files; disabled until final cutover."
  schedule_expression = "cron(0 0/12 * * ? *)"
  state               = "DISABLED"
  flexible_time_window { mode = "OFF" }

  target {
    arn      = aws_lambda_function.maintenance.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "stored-file-cleanup" } })

    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }

    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}

resource "aws_scheduler_schedule" "account_hard_deletion" {
  name                = "bflow-account-hard-deletion"
  description         = "Permanently deletes accounts after the 30-day grace period; disabled until final cutover."
  schedule_expression = "cron(0 3 * * ? *)"
  state               = "DISABLED"
  flexible_time_window { mode = "OFF" }

  target {
    arn      = aws_lambda_function.maintenance.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "account-hard-deletion", dryRun = false } })

    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }

    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}
