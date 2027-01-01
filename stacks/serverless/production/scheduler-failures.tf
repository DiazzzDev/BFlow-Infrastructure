resource "aws_sqs_queue" "scheduler_failures" {
  name                      = "bflow-serverless-scheduler-failures"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
  tags                      = var.tags
}

locals {
  scheduled_lambda_arns = {
    maintenance       = aws_lambda_function.maintenance.arn
    recurring         = aws_lambda_function.recurring.arn
    subscription_jobs = aws_lambda_function.subscription_jobs.arn
    gmail_jobs        = aws_lambda_function.gmail_jobs.arn
  }

  scheduled_lambda_role_ids = {
    maintenance       = aws_iam_role.maintenance.id
    recurring         = aws_iam_role.recurring.id
    subscription_jobs = aws_iam_role.subscription_jobs.id
    gmail_jobs        = aws_iam_role.gmail_jobs.id
  }
}

resource "aws_iam_role_policy" "scheduler_failure_delivery" {
  name = "bflow-scheduler-failure-delivery"
  role = aws_iam_role.scheduler_invoke.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["sqs:SendMessage"]
      Resource = aws_sqs_queue.scheduler_failures.arn
    }]
  })
}

resource "aws_iam_role_policy" "scheduled_lambda_failure_delivery" {
  for_each = local.scheduled_lambda_role_ids
  name     = "bflow-${each.key}-failure-delivery"
  role     = each.value

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["sqs:SendMessage"]
      Resource = aws_sqs_queue.scheduler_failures.arn
    }]
  })
}

resource "aws_lambda_function_event_invoke_config" "scheduled_lambdas" {
  for_each               = local.scheduled_lambda_arns
  function_name          = each.value
  maximum_retry_attempts = 2

  destination_config {
    on_failure {
      destination = aws_sqs_queue.scheduler_failures.arn
    }
  }

  depends_on = [aws_iam_role_policy.scheduled_lambda_failure_delivery]
}
