locals {
  recurring_log_group_name = "/aws/lambda/bflow-recurring"
  recurring_parameter_arn  = "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${var.recurring_database_url_parameter_name}"
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_cloudwatch_log_group" "recurring" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = local.recurring_log_group_name
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "recurring" {
  name = "bflow-recurring-execution"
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

resource "aws_iam_role_policy" "recurring" {
  name = "bflow-recurring-runtime"
  role = aws_iam_role.recurring.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Sid      = "WriteRecurringLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.recurring.arn}:*"
      },
      {
        Sid      = "ReadRecurringDatabaseParameter"
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = [local.recurring_parameter_arn]
      },
      {
        Sid      = "DecryptRecurringDatabaseParameter"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}"
          }
          "ForAnyValue:StringEquals" = {
            "kms:EncryptionContext:PARAMETER_ARN" = [local.recurring_parameter_arn]
          }
        }
      }
      ], [
      {
        Sid      = "ReadNotificationConfiguration"
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = local.notification_parameter_arns
      },
      {
        Sid      = "DecryptNotificationConfiguration"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}"
          }
          "ForAnyValue:StringEquals" = {
            "kms:EncryptionContext:PARAMETER_ARN" = local.notification_parameter_arns
          }
        }
      },
      ], [{
        Sid      = "SendRecurringBudgetNotificationEmail"
        Effect   = "Allow"
        Action   = ["ses:SendEmail"]
        Resource = [var.ses_from_identity_arn]
    }])
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "recurring" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name    = "bflow-recurring"
  role             = aws_iam_role.recurring.arn
  filename         = "${path.module}/${var.recurring_lambda_zip_path}"
  source_code_hash = filebase64sha256("${path.module}/${var.recurring_lambda_zip_path}")
  handler          = "bootstrap"
  runtime          = "provided.al2023"
  architectures    = ["arm64"]
  memory_size      = 256
  timeout          = 300

  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = {
      DATABASE_URL_PARAMETER_NAME             = var.recurring_database_url_parameter_name
      DB_POOL_MAX_CONNS                       = tostring(var.db_pool_max_conns)
      LOG_LEVEL                               = "INFO"
      AWS_SES_FROM_EMAIL_PARAMETER_NAME       = var.ses_from_email_parameter_name
      FCM_SERVICE_ACCOUNT_JSON_PARAMETER_NAME = var.fcm_service_account_json_parameter_name
      APP_FRONTEND_URL                        = var.email_frontend_url
      APP_EMAIL_LOGO_URL                      = var.email_logo_url
      SUPPORT_EMAIL                           = var.support_email
      RECURRING_MAX_PER_INVOCATION            = "500"
      RECURRING_DEADLINE_MARGIN               = "10s"
    }
  }

  depends_on = [aws_cloudwatch_log_group.recurring]
  tags       = var.tags
}

resource "aws_scheduler_schedule" "recurring" {
  name                = "bflow-recurring-transactions"
  description         = "Executes due recurring transactions; disabled until ECS scheduling is stopped."
  schedule_expression = "cron(0/5 * * * ? *)"
  state               = "DISABLED"
  flexible_time_window { mode = "OFF" }

  target {
    arn      = aws_lambda_function.recurring.arn
    role_arn = aws_iam_role.scheduler_invoke.arn
    input    = jsonencode({ detail = { job = "recurring-transactions" } })

    dead_letter_config {
      arn = aws_sqs_queue.scheduler_failures.arn
    }

    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}
