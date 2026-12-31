locals {
  subscription_reminders_queue_arn   = "arn:${data.aws_partition.current.partition}:sqs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:bflow-subscription-renewal-reminders.fifo"
  subscription_jobs_db_parameter_arn = local.write_parameter_arns["subscriptions"]
  subscription_worker_parameter_names = concat(
    [var.write_database_url_parameter_names["subscriptions"], var.polar_access_token_parameter_name],
    local.notification_parameter_names,
  )
  subscription_worker_parameter_arns = [
    for name in local.subscription_worker_parameter_names : "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${name}"
  ]
}

resource "aws_sqs_queue" "subscription_reminders_dlq" {
  name                      = "bflow-subscription-renewal-reminders-dlq.fifo"
  fifo_queue                = true
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
  tags                      = var.tags
}

resource "aws_sqs_queue" "subscription_reminders" {
  name                        = "bflow-subscription-renewal-reminders.fifo"
  fifo_queue                  = true
  content_based_deduplication = false
  visibility_timeout_seconds  = 180
  message_retention_seconds   = 1209600
  sqs_managed_sse_enabled     = true
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.subscription_reminders_dlq.arn
    maxReceiveCount     = 5
  })
  tags = var.tags
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_cloudwatch_log_group" "subscription_jobs" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = "/aws/lambda/bflow-subscriptions-jobs"
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "subscription_jobs" {
  name = "bflow-subscriptions-jobs-execution"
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

resource "aws_iam_role_policy" "subscription_jobs" {
  name = "bflow-subscriptions-jobs-runtime"
  role = aws_iam_role.subscription_jobs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "WriteSubscriptionJobLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.subscription_jobs.arn}:*"
      },
      {
        Sid      = "ReadSubscriptionsDatabaseParameter"
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = [local.subscription_jobs_db_parameter_arn]
      },
      {
        Sid      = "DecryptSubscriptionsDatabaseParameter"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}"
          }
          "ForAnyValue:StringEquals" = {
            "kms:EncryptionContext:PARAMETER_ARN" = [local.subscription_jobs_db_parameter_arn]
          }
        }
      },
      {
        Sid      = "EnqueueRenewalReminders"
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = [aws_sqs_queue.subscription_reminders.arn]
      }
    ]
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "subscription_jobs" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name                  = "bflow-subscriptions-jobs"
  role                           = aws_iam_role.subscription_jobs.arn
  filename                       = "${path.module}/../dist/subscriptions-jobs.zip"
  source_code_hash               = filebase64sha256("${path.module}/../dist/subscriptions-jobs.zip")
  handler                        = "bootstrap"
  runtime                        = "provided.al2023"
  architectures                  = ["arm64"]
  memory_size                    = 256
  timeout                        = 120
  reserved_concurrent_executions = 1

  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = {
      DATABASE_URL_PARAMETER_NAME = var.write_database_url_parameter_names["subscriptions"]
      DB_POOL_MAX_CONNS           = tostring(var.db_pool_max_conns)
      LOG_LEVEL                   = "INFO"
      RENEWAL_REMINDERS_QUEUE_URL = aws_sqs_queue.subscription_reminders.url
    }
  }

  depends_on = [aws_cloudwatch_log_group.subscription_jobs]
  tags       = var.tags
}

resource "aws_cloudwatch_log_group" "subscription_reminders" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = "/aws/lambda/bflow-subscription-reminders"
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "subscription_reminders" {
  name = "bflow-subscription-reminders-execution"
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

resource "aws_iam_role_policy" "subscription_reminders" {
  name = "bflow-subscription-reminders-runtime"
  role = aws_iam_role.subscription_reminders.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "WriteRenewalWorkerLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.subscription_reminders.arn}:*"
      },
      {
        Sid      = "ReadSubscriptionWorkerConfiguration"
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = local.subscription_worker_parameter_arns
      },
      {
        Sid      = "DecryptSubscriptionWorkerConfiguration"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}"
          }
          "ForAnyValue:StringEquals" = {
            "kms:EncryptionContext:PARAMETER_ARN" = local.subscription_worker_parameter_arns
          }
        }
      },
      {
        Sid      = "ConsumeRenewalReminders"
        Effect   = "Allow"
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes", "sqs:ChangeMessageVisibility"]
        Resource = [aws_sqs_queue.subscription_reminders.arn]
      },
      {
        Sid      = "SendRenewalReminderEmail"
        Effect   = "Allow"
        Action   = ["ses:SendEmail"]
        Resource = [var.ses_from_identity_arn]
      }
    ]
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "subscription_reminders" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name                  = "bflow-subscription-reminders"
  role                           = aws_iam_role.subscription_reminders.arn
  filename                       = "${path.module}/../dist/subscription-reminders.zip"
  source_code_hash               = filebase64sha256("${path.module}/../dist/subscription-reminders.zip")
  handler                        = "bootstrap"
  runtime                        = "provided.al2023"
  architectures                  = ["arm64"]
  memory_size                    = 256
  timeout                        = 30
  reserved_concurrent_executions = 5

  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = {
      DATABASE_URL_PARAMETER_NAME             = var.write_database_url_parameter_names["subscriptions"]
      DB_POOL_MAX_CONNS                       = tostring(var.db_pool_max_conns)
      LOG_LEVEL                               = "INFO"
      POLAR_ACCESS_TOKEN_PARAMETER_NAME       = var.polar_access_token_parameter_name
      POLAR_ENVIRONMENT                       = var.polar_environment
      POLAR_PRODUCT_ID_PRO_MONTHLY            = var.polar_product_id_pro_monthly
      POLAR_PRODUCT_ID_PRO_YEARLY             = var.polar_product_id_pro_yearly
      POLAR_APP_BASE_URL                      = var.email_frontend_url
      AWS_SES_FROM_EMAIL_PARAMETER_NAME       = var.ses_from_email_parameter_name
      FCM_SERVICE_ACCOUNT_JSON_PARAMETER_NAME = var.fcm_service_account_json_parameter_name
      APP_FRONTEND_URL                        = var.email_frontend_url
      APP_EMAIL_LOGO_URL                      = var.email_logo_url
      SUPPORT_EMAIL                           = var.support_email
    }
  }

  depends_on = [aws_cloudwatch_log_group.subscription_reminders]
  tags       = var.tags
}

resource "aws_lambda_event_source_mapping" "subscription_reminders" {
  event_source_arn = aws_sqs_queue.subscription_reminders.arn
  function_name    = aws_lambda_function.subscription_reminders.arn
  batch_size       = 1
  scaling_config {
    maximum_concurrency = 5
  }
}

resource "aws_scheduler_schedule" "flag_overdue_subscriptions" {
  name                         = "bflow-flag-overdue-subscriptions"
  description                  = "Marks overdue subscriptions; disabled until the owner enables Go job execution."
  schedule_expression          = "cron(0/15 * * * ? *)"
  schedule_expression_timezone = "America/El_Salvador"
  state                        = "DISABLED"
  flexible_time_window { mode = "OFF" }
  target {
    arn      = aws_lambda_function.subscription_jobs.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "flag-overdue-subscriptions" } })
    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }
    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}

resource "aws_scheduler_schedule" "send_renewal_reminders" {
  name                         = "bflow-send-renewal-reminders"
  description                  = "Fans out renewal reminders; disabled until the owner enables Go job execution."
  schedule_expression          = "cron(30 6 * * ? *)"
  schedule_expression_timezone = "America/El_Salvador"
  state                        = "DISABLED"
  flexible_time_window { mode = "OFF" }
  target {
    arn      = aws_lambda_function.subscription_jobs.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "send-renewal-reminders" } })
    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }
    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}

resource "aws_scheduler_schedule" "reconcile_pending_subscriptions" {
  name                         = "bflow-reconcile-pending-subscriptions"
  description                  = "Expires stale Polar checkout requests; disabled until the owner enables Go job execution."
  schedule_expression          = "cron(0/15 * * * ? *)"
  schedule_expression_timezone = "America/El_Salvador"
  state                        = "DISABLED"
  flexible_time_window { mode = "OFF" }
  target {
    arn      = aws_lambda_function.subscription_jobs.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "reconcile-pending-subscriptions" } })
    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }
    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "subscription_reminders_visible" {
  alarm_name          = "bflow-subscription-reminders-visible"
  alarm_description   = "Renewal reminder messages are waiting for the worker."
  namespace           = "AWS/SQS"
  metric_name         = "ApproximateNumberOfMessagesVisible"
  statistic           = "Maximum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  dimensions          = { QueueName = aws_sqs_queue.subscription_reminders.name }
  alarm_actions       = [aws_sns_topic.alerts.arn]
  tags                = var.tags
}

resource "aws_cloudwatch_metric_alarm" "subscription_reminders_dlq_visible" {
  alarm_name          = "bflow-subscription-reminders-dlq-visible"
  alarm_description   = "Renewal reminder messages require investigation before redrive."
  namespace           = "AWS/SQS"
  metric_name         = "ApproximateNumberOfMessagesVisible"
  statistic           = "Maximum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  dimensions          = { QueueName = aws_sqs_queue.subscription_reminders_dlq.name }
  alarm_actions       = [aws_sns_topic.alerts.arn]
  tags                = var.tags
}
