variable "alert_email" {
  description = "Email address that receives infrastructure alarm notifications."
  type        = string
}

resource "aws_sns_topic" "alerts" {
  name              = "bflow-serverless-alerts"
  kms_master_key_id = aws_kms_key.receipt_ocr_sns.arn
  tags              = var.tags
}

data "aws_iam_policy_document" "alerts_topic" {
  statement {
    sid    = "AllowCloudWatchAlarmsToPublish"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.alerts.arn]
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

resource "aws_sns_topic_policy" "alerts" {
  arn    = aws_sns_topic.alerts.arn
  policy = data.aws_iam_policy_document.alerts_topic.json
}

resource "aws_sns_topic_subscription" "alerts_email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

locals {
  alarms = {
    lambda-errors = {
      namespace  = "AWS/Lambda"
      metric     = "Errors"
      threshold  = 5
      dimensions = {}
    }
    lambda-throttles = {
      namespace  = "AWS/Lambda"
      metric     = "Throttles"
      threshold  = 1
      dimensions = {}
    }
    api-5xx = {
      namespace  = "AWS/ApiGateway"
      metric     = "5xx"
      threshold  = 5
      dimensions = { ApiId = aws_apigatewayv2_api.read_api.id }
    }
    ocr-request-dlq = {
      namespace  = "AWS/SQS"
      metric     = "ApproximateNumberOfMessagesVisible"
      threshold  = 1
      dimensions = { QueueName = aws_sqs_queue.receipt_ocr_requests_dlq.name }
    }
    ocr-result-dlq = {
      namespace  = "AWS/SQS"
      metric     = "ApproximateNumberOfMessagesVisible"
      threshold  = 1
      dimensions = { QueueName = aws_sqs_queue.receipt_ocr_results_dlq.name }
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each                  = local.alarms
  alarm_name                = "bflow-${each.key}"
  alarm_description         = "BFlow ${each.key} threshold alarm."
  namespace                 = each.value.namespace
  metric_name               = each.value.metric
  dimensions                = each.value.dimensions
  statistic                 = endswith(each.key, "dlq") ? "Maximum" : "Sum"
  period                    = 300
  evaluation_periods        = 1
  threshold                 = each.value.threshold
  comparison_operator       = "GreaterThanOrEqualToThreshold"
  treat_missing_data        = "notBreaching"
  alarm_actions             = [aws_sns_topic.alerts.arn]
  insufficient_data_actions = []
  tags                      = var.tags
  depends_on                = [aws_sns_topic_policy.alerts]
}
