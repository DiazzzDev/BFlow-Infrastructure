locals {
  receipt_ocr_results_topic_arn      = "arn:${data.aws_partition.current.partition}:sns:${var.aws_region}:${data.aws_caller_identity.current.account_id}:bflow-receipt-ocr-results"
  receipt_ocr_database_parameter_arn = local.write_parameter_arns["gmail"]
  alerts_topic_arn                   = "arn:${data.aws_partition.current.partition}:sns:${var.aws_region}:${data.aws_caller_identity.current.account_id}:bflow-serverless-alerts"
  cloudwatch_alarm_arn_pattern       = "arn:${data.aws_partition.current.partition}:cloudwatch:${var.aws_region}:${data.aws_caller_identity.current.account_id}:alarm:*"
}

resource "aws_sqs_queue" "receipt_ocr_requests_dlq" {
  name                      = "bflow-receipt-ocr-requests-dlq"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
  tags                      = var.tags
}

resource "aws_sqs_queue" "receipt_ocr_requests" {
  name                       = "bflow-receipt-ocr-requests"
  visibility_timeout_seconds = 180
  sqs_managed_sse_enabled    = true
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.receipt_ocr_requests_dlq.arn
    maxReceiveCount     = 5
  })
  tags = var.tags
}

resource "aws_sqs_queue" "receipt_ocr_results_dlq" {
  name                      = "bflow-receipt-ocr-results-dlq"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
  tags                      = var.tags
}

resource "aws_sqs_queue" "receipt_ocr_results" {
  name                       = "bflow-receipt-ocr-results"
  visibility_timeout_seconds = 360
  sqs_managed_sse_enabled    = true
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.receipt_ocr_results_dlq.arn
    maxReceiveCount     = 5
  })
  tags = var.tags
}

resource "aws_sns_topic" "receipt_ocr_results" {
  name              = "bflow-receipt-ocr-results"
  kms_master_key_id = aws_kms_key.receipt_ocr_sns.arn
  tags              = var.tags
}

data "aws_iam_policy_document" "receipt_ocr_sns_kms" {
  statement {
    sid    = "EnableAccountIAMPermissions"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    actions   = ["kms:*"]
    resources = ["*"]
  }

  statement {
    sid    = "AllowReceiptTopicEncryption"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["sns.amazonaws.com"]
    }
    actions   = ["kms:Decrypt", "kms:GenerateDataKey"]
    resources = ["*"]
    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [local.receipt_ocr_results_topic_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "kms:EncryptionContext:aws:sns:topicArn"
      values   = [local.receipt_ocr_results_topic_arn]
    }
  }

  statement {
    sid    = "AllowAlertsTopicEncryption"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["sns.amazonaws.com"]
    }
    actions   = ["kms:Decrypt", "kms:GenerateDataKey"]
    resources = ["*"]
    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [local.alerts_topic_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "kms:EncryptionContext:aws:sns:topicArn"
      values   = [local.alerts_topic_arn]
    }
  }

  statement {
    sid    = "AllowCloudWatchAlarmNotifications"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }
    actions   = ["kms:Decrypt", "kms:GenerateDataKey*"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = [local.cloudwatch_alarm_arn_pattern]
    }
  }
}

resource "aws_kms_key" "receipt_ocr_sns" {
  description             = "Encrypts the receipt OCR results topic."
  deletion_window_in_days = 30
  enable_key_rotation     = true
  policy                  = data.aws_iam_policy_document.receipt_ocr_sns_kms.json
  tags                    = var.tags
}

resource "aws_s3_bucket_cors_configuration" "receipt_uploads" {
  bucket = var.receipt_storage_bucket
  cors_rule {
    allowed_headers = ["Content-Type"]
    allowed_methods = ["PUT"]
    allowed_origins = var.receipt_upload_allowed_origins
    expose_headers  = ["ETag"]
    max_age_seconds = 300
  }
}

resource "aws_sqs_queue_policy" "receipt_ocr_results" {
  queue_url = aws_sqs_queue.receipt_ocr_results.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowTextractTopic"
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.receipt_ocr_results.arn
      Condition = { ArnEquals = { "aws:SourceArn" = aws_sns_topic.receipt_ocr_results.arn } }
    }]
  })
}

resource "aws_sns_topic_subscription" "receipt_ocr_results" {
  topic_arn            = aws_sns_topic.receipt_ocr_results.arn
  protocol             = "sqs"
  endpoint             = aws_sqs_queue.receipt_ocr_results.arn
  raw_message_delivery = false
  depends_on           = [aws_sqs_queue_policy.receipt_ocr_results]
}

resource "aws_iam_role" "textract_notification" {
  name = "bflow-receipt-textract-notification"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "textract.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id } }
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "textract_notification" {
  name = "publish-receipt-results"
  role = aws_iam_role.textract_notification.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["sns:Publish"]
        Resource = aws_sns_topic.receipt_ocr_results.arn
      },
      {
        Effect   = "Allow"
        Action   = ["kms:GenerateDataKey*", "kms:Decrypt"]
        Resource = aws_kms_key.receipt_ocr_sns.arn
      }
    ]
  })
}

locals {
  receipt_ocr_functions = {
    request = {
      name       = "bflow-receipt-ocr-request"
      zip_path   = var.receipt_ocr_request_lambda_zip_path
      queue_arn  = aws_sqs_queue.receipt_ocr_requests.arn
      queue_url  = aws_sqs_queue.receipt_ocr_requests.url
      timeout    = 60
      batch_size = 5
      environment = {
        DATABASE_URL_PARAMETER_NAME    = var.write_database_url_parameter_names["gmail"]
        DB_POOL_MAX_CONNS              = tostring(var.db_pool_max_conns)
        RECEIPT_STORAGE_BUCKET         = var.receipt_storage_bucket
        RECEIPT_OCR_RESULTS_TOPIC_ARN  = aws_sns_topic.receipt_ocr_results.arn
        TEXTRACT_NOTIFICATION_ROLE_ARN = aws_iam_role.textract_notification.arn
      }
    }
    result = {
      name       = "bflow-receipt-ocr-result"
      zip_path   = var.receipt_ocr_result_lambda_zip_path
      queue_arn  = aws_sqs_queue.receipt_ocr_results.arn
      queue_url  = aws_sqs_queue.receipt_ocr_results.url
      timeout    = 120
      batch_size = 2
      environment = {
        DATABASE_URL_PARAMETER_NAME             = var.write_database_url_parameter_names["gmail"]
        DB_POOL_MAX_CONNS                       = tostring(var.db_pool_max_conns)
        RECEIPT_STORAGE_BUCKET                  = var.receipt_storage_bucket
        RECEIPT_OCR_RESULTS_TOPIC_ARN           = aws_sns_topic.receipt_ocr_results.arn
        TEXTRACT_NOTIFICATION_ROLE_ARN          = aws_iam_role.textract_notification.arn
        AWS_SES_FROM_EMAIL_PARAMETER_NAME       = var.ses_from_email_parameter_name
        FCM_SERVICE_ACCOUNT_JSON_PARAMETER_NAME = var.fcm_service_account_json_parameter_name
        APP_FRONTEND_URL                        = var.email_frontend_url
        APP_EMAIL_LOGO_URL                      = var.email_logo_url
        SUPPORT_EMAIL                           = var.support_email
        LOG_LEVEL                               = "INFO"
      }
    }
  }
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_cloudwatch_log_group" "receipt_ocr" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  for_each          = local.receipt_ocr_functions
  name              = "/aws/lambda/${each.value.name}"
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "receipt_ocr" {
  for_each = local.receipt_ocr_functions
  name     = "${each.value.name}-execution"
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

resource "aws_iam_role_policy" "receipt_ocr" {
  for_each = local.receipt_ocr_functions
  name     = "${each.value.name}-runtime"
  role     = aws_iam_role.receipt_ocr[each.key].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.receipt_ocr[each.key].arn}:*"
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = [local.receipt_ocr_database_parameter_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals               = { "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}" }
          "ForAnyValue:StringEquals" = { "kms:EncryptionContext:PARAMETER_ARN" = [local.receipt_ocr_database_parameter_arn] }
        }
      },
      {
        Effect   = "Allow"
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
        Resource = each.value.queue_arn
      },
      each.key == "request" ? {
        Effect   = "Allow"
        Action   = ["textract:StartExpenseAnalysis"]
        Resource = "*"
        } : {
        Effect   = "Allow"
        Action   = ["textract:GetExpenseAnalysis"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = ["s3:GetObject"]
        Resource = [
          "arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/users/*/*.jpg",
          "arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/users/*/*.jpeg",
          "arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/users/*/*.png",
          "arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/users/*/*.pdf",
          "arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/tmp/gmail/*",
        ]
      },
      each.key == "result" ? {
        Effect   = "Allow"
        Action   = ["s3:DeleteObject"]
        Resource = ["arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/tmp/gmail/*"]
        } : {
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = ["arn:${data.aws_partition.current.partition}:s3:::${var.receipt_storage_bucket}/users/*"]
      }
    ]
  })
}

resource "aws_iam_role_policy" "receipt_ocr_result_notifications" {
  name = "bflow-receipt-ocr-result-notifications"
  role = aws_iam_role.receipt_ocr["result"].id
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = concat(local.notification_runtime_statements, [local.budget_email_statement])
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "receipt_ocr" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  for_each                       = local.receipt_ocr_functions
  function_name                  = each.value.name
  role                           = aws_iam_role.receipt_ocr[each.key].arn
  filename                       = "${path.module}/${each.value.zip_path}"
  source_code_hash               = filebase64sha256("${path.module}/${each.value.zip_path}")
  handler                        = "bootstrap"
  runtime                        = "provided.al2023"
  architectures                  = ["arm64"]
  memory_size                    = 512
  timeout                        = each.value.timeout
  reserved_concurrent_executions = var.reserved_concurrent_executions
  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = each.value.environment
  }
  depends_on = [aws_cloudwatch_log_group.receipt_ocr]
  tags       = var.tags
}

resource "aws_lambda_event_source_mapping" "receipt_ocr" {
  for_each                           = local.receipt_ocr_functions
  event_source_arn                   = each.value.queue_arn
  function_name                      = aws_lambda_function.receipt_ocr[each.key].arn
  batch_size                         = each.value.batch_size
  function_response_types            = ["ReportBatchItemFailures"]
  maximum_batching_window_in_seconds = 2
  enabled                            = true
}
