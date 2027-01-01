resource "aws_secretsmanager_secret" "cloudflare_dns" { # nosemgrep: terraform.aws.security.aws-secretsmanager-secret-unencrypted.aws-secretsmanager-secret-unencrypted -- AWS-managed Secrets Manager key encrypts this secret at rest; a customer-managed key is intentionally omitted to avoid extra key-management cost.
  count                   = var.dns_sync_enabled ? 1 : 0
  name                    = "${var.project_name}/cloudflare-dns"
  recovery_window_in_days = 7
}

data "aws_iam_policy_document" "dns_sync_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "dns_sync" {
  count              = var.dns_sync_enabled ? 1 : 0
  name               = "${var.project_name}-dns-sync-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.dns_sync_trust.json
}

resource "aws_iam_role_policy" "dns_sync" {
  count = var.dns_sync_enabled ? 1 : 0
  name  = "${var.project_name}-dns-sync-access"
  role  = aws_iam_role.dns_sync[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecs:ListTasks", "ecs:DescribeTasks", "ec2:DescribeNetworkInterfaces"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"] # nosemgrep: terraform.lang.security.iam.no-iam-data-exfiltration.no-iam-data-exfiltration -- Access is restricted to the single Cloudflare secret ARN below and only this Lambda role can assume the role.
        Resource = aws_secretsmanager_secret.cloudflare_dns[0].arn
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["xray:PutTraceSegments", "xray:PutTelemetryRecords"]
        Resource = "*"
      }
    ]
  })
}

resource "aws_lambda_function" "dns_sync" {
  count            = var.dns_sync_enabled ? 1 : 0
  function_name    = "${var.project_name}-dns-sync"
  role             = aws_iam_role.dns_sync[0].arn
  filename         = var.dns_sync_zip_path
  source_code_hash = filebase64sha256(var.dns_sync_zip_path)
  handler          = "bootstrap"
  runtime          = "provided.al2023"
  architectures    = ["arm64"]
  timeout          = 15
  memory_size      = 128

  tracing_config {
    mode = "Active"
  }

  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted -- Lambda encrypts environment variables with its AWS-managed key; no plaintext secret values are stored here.
    variables = {
      ECS_CLUSTER_NAME           = var.ecs_cluster_name
      ECS_SERVICE_NAME           = var.ecs_service_name
      CLOUDFLARE_SECRET_ARN      = aws_secretsmanager_secret.cloudflare_dns[0].arn
      CLOUDFLARE_ZONE_ID         = var.dns_sync_cloudflare_zone_id
      CLOUDFLARE_DNS_RECORD_ID   = var.dns_sync_cloudflare_record_id
      CLOUDFLARE_DNS_RECORD_NAME = var.dns_sync_cloudflare_record_name
    }
  }

  lifecycle {
    precondition {
      condition = alltrue([
        trimspace(var.dns_sync_cloudflare_zone_id) != "",
        trimspace(var.dns_sync_cloudflare_record_id) != "",
        trimspace(var.dns_sync_cloudflare_record_name) != "",
      ])
      error_message = "Set dns_sync_cloudflare_zone_id, dns_sync_cloudflare_record_id, and dns_sync_cloudflare_record_name when DNS sync is enabled."
    }
  }
}

resource "aws_cloudwatch_event_rule" "ecs_service_steady_state" {
  # Shared by the monolith and MCP Lambdas, even when monolith DNS sync is off.
  count       = 1
  name        = "${var.project_name}-ecs-service-steady-state"
  description = "Shared DNS sync trigger for healthy, steady ECS services"
  event_pattern = jsonencode({
    source      = ["aws.ecs"]
    detail-type = ["ECS Service Action"]
    detail = {
      eventName  = ["SERVICE_STEADY_STATE"]
      clusterArn = [aws_ecs_cluster.main.arn]
    }
  })
}

resource "aws_cloudwatch_event_target" "dns_sync" {
  count     = var.dns_sync_enabled ? 1 : 0
  rule      = aws_cloudwatch_event_rule.ecs_service_steady_state[0].name
  target_id = "1"
  arn       = aws_lambda_function.dns_sync[0].arn
}

resource "aws_lambda_permission" "eventbridge" {
  count         = var.dns_sync_enabled ? 1 : 0
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dns_sync[0].function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.ecs_service_steady_state[0].arn
}
