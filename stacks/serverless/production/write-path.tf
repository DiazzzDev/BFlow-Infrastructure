locals {
  write_domains = toset(["categories", "budgets", "wallets", "incomes", "expenses", "transfers", "recurring-crud", "subscriptions", "gmail"])
  write_log_group_names = {
    for domain in local.write_domains : domain => "/aws/lambda/bflow-${domain}-write"
  }
  write_parameter_arns = {
    for domain in local.write_domains : domain => "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${var.write_database_url_parameter_names[domain]}"
  }
  notification_parameter_names = compact([
    var.ses_from_email_parameter_name,
    var.fcm_service_account_json_parameter_name,
  ])
  notification_parameter_arns = [
    for name in local.notification_parameter_names : "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${name}"
  ]
  notification_runtime_statements = [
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
  ]
  polar_access_token_parameter_arn = "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${var.polar_access_token_parameter_name}"
  polar_runtime_statements = [
    {
      Sid      = "ReadPolarApiAccessToken"
      Effect   = "Allow"
      Action   = ["ssm:GetParameter"]
      Resource = [local.polar_access_token_parameter_arn]
    },
    {
      Sid      = "DecryptPolarApiAccessToken"
      Effect   = "Allow"
      Action   = ["kms:Decrypt"]
      Resource = "*"
      Condition = {
        StringEquals = {
          "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}"
        }
        "ForAnyValue:StringEquals" = {
          "kms:EncryptionContext:PARAMETER_ARN" = [local.polar_access_token_parameter_arn]
        }
      }
    },
  ]
  gmail_api_runtime_statements = [
    {
      Sid      = "ReadGmailOAuthClientSecret"
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = [var.gmail_oauth_secret_arn]
    },
    {
      Sid      = "EncryptAndDecryptGmailRefreshTokens"
      Effect   = "Allow"
      Action   = ["kms:Encrypt", "kms:Decrypt"]
      Resource = [data.aws_kms_alias.gmail_refresh_tokens.target_key_arn]
    },
    {
      Sid      = "QueueGmailImports"
      Effect   = "Allow"
      Action   = ["sqs:SendMessage"]
      Resource = [aws_sqs_queue.gmail_imports.arn]
    }
  ]
  budget_email_statement = {
    Sid      = "SendBudgetNotificationEmail"
    Effect   = "Allow"
    Action   = ["ses:SendEmail"]
    Resource = [var.ses_from_identity_arn]
  }
  write_routes_v1 = {
    "POST /api/v1/categories"                                   = "categories"
    "POST /api/v1/budgets"                                      = "budgets"
    "PATCH /api/v1/budgets/{id}"                                = "budgets"
    "DELETE /api/v1/budgets/{id}"                               = "budgets"
    "POST /api/v1/wallets"                                      = "wallets"
    "PATCH /api/v1/wallets/{id}"                                = "wallets"
    "PUT /api/v1/wallets/{id}/opening-balance"                  = "wallets"
    "PUT /api/v1/wallets/{id}/default"                          = "wallets"
    "DELETE /api/v1/wallets/{id}"                               = "wallets"
    "DELETE /api/v1/wallets/{walletId}/members/{memberId}"      = "wallets"
    "DELETE /api/v1/wallets/{walletId}/members/me"              = "wallets"
    "GET /api/v1/wallets/{walletId}/collaborators/search"       = "wallets"
    "POST /api/v1/wallets/{walletId}/invitations"               = "wallets"
    "GET /api/v1/wallets/{walletId}/invitations/sent"           = "wallets"
    "GET /api/v1/wallets/invitations"                           = "wallets"
    "POST /api/v1/wallets/invitations/{token}/accept"           = "wallets"
    "POST /api/v1/wallets/invitations/{token}/reject"           = "wallets"
    "POST /api/v1/wallets/invitations/id/{invitationId}/accept" = "wallets"
    "POST /api/v1/wallets/invitations/id/{invitationId}/reject" = "wallets"
    "DELETE /api/v1/wallets/invitations/{invitationId}"         = "wallets"
    "POST /api/v1/incomes"                                      = "incomes"
    "POST /api/v1/incomes/quick"                                = "incomes"
    "PUT /api/v1/incomes/{id}"                                  = "incomes"
    "DELETE /api/v1/incomes/{id}"                               = "incomes"
    "POST /api/v1/expenses"                                     = "expenses"
    "POST /api/v1/import/csv"                                   = "expenses"
    "POST /api/v1/expenses/quick"                               = "expenses"
    "PUT /api/v1/expenses/{id}"                                 = "expenses"
    "DELETE /api/v1/expenses/{id}"                              = "expenses"
    "POST /api/v1/tranfers"                                     = "transfers"
    "GET /api/v1/subscriptions"                                 = "subscriptions"
    "GET /api/v1/subscriptions/current"                         = "subscriptions"
    "POST /api/v1/subscriptions/checkout"                       = "subscriptions"
    "POST /api/v1/subscriptions/portal"                         = "subscriptions"
    "PATCH /api/v1/subscriptions/{id}/cancel"                   = "subscriptions"
    "GET /api/v1/recurring"                                     = "recurring-crud"
    "GET /api/v1/recurring/{id}"                                = "recurring-crud"
    "GET /api/v1/recurring/wallet/{walletId}"                   = "recurring-crud"
    "POST /api/v1/recurring"                                    = "recurring-crud"
    "PUT /api/v1/recurring/{id}"                                = "recurring-crud"
    "DELETE /api/v1/recurring/{id}"                             = "recurring-crud"
    "PATCH /api/v1/recurring/{id}/activate"                     = "recurring-crud"
    "PATCH /api/v1/recurring/{id}/deactivate"                   = "recurring-crud"
    "PATCH /api/v1/recurring/{id}/end-date"                     = "recurring-crud"
    "GET /api/v1/integrations/gmail/status"                     = "gmail"
    "GET /api/v1/integrations/gmail/connect"                    = "gmail"
    "GET /api/v1/integrations/gmail/callback"                   = "gmail"
    "GET /api/v1/integrations/gmail/imports"                    = "gmail"
    "POST /api/v1/integrations/gmail/sync"                      = "gmail"
    "DELETE /api/v1/integrations/gmail"                         = "gmail"
  }
  write_public_routes = toset([
    "GET /api/v1/integrations/gmail/callback",
    "GET /api/v2/integrations/gmail/callback",
  ])
  write_routes_v2 = {
    for route, domain in local.write_routes_v1 : (
      route == "POST /api/v1/tranfers" ? "POST /api/v2/transfers" : replace(route, "/api/v1/", "/api/v2/")
    ) => domain
  }
  write_routes = merge(local.write_routes_v1, local.write_routes_v2)
  write_route_paths = {
    for route in keys(local.write_routes) : route => replace(replace(replace(replace(replace(split(" ", route)[1], "{id}", "*"), "{walletId}", "*"), "{memberId}", "*"), "{token}", "*"), "{invitationId}", "*")
  }
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_cloudwatch_log_group" "write_api" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  for_each          = local.write_domains
  name              = local.write_log_group_names[each.key]
  retention_in_days = 7
  tags              = var.tags
}

resource "aws_iam_role" "write_api" {
  for_each = local.write_domains
  name     = "bflow-${each.key}-write-execution"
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

resource "aws_iam_role_policy" "write_api" {
  for_each = local.write_domains
  name     = "bflow-${each.key}-write-runtime"
  role     = aws_iam_role.write_api[each.key].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid      = "WriteFunctionLogs"
          Effect   = "Allow"
          Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
          Resource = "${aws_cloudwatch_log_group.write_api[each.key].arn}:*"
        },
        {
          Sid      = "ReadConfiguredDatabaseParameter"
          Effect   = "Allow"
          Action   = ["ssm:GetParameter"]
          Resource = [local.write_parameter_arns[each.key]]
        },
        {
          Sid      = "DecryptConfiguredDatabaseParameter"
          Effect   = "Allow"
          Action   = ["kms:Decrypt"]
          Resource = "*"
          Condition = {
            StringEquals = {
              "kms:ViaService" = "ssm.${var.aws_region}.${data.aws_partition.current.dns_suffix}"
            }
            "ForAnyValue:StringEquals" = {
              "kms:EncryptionContext:PARAMETER_ARN" = [local.write_parameter_arns[each.key]]
            }
          }
        }
      ],
      [for statement in local.notification_runtime_statements : statement if each.key == "expenses"],
      [for statement in local.notification_runtime_statements : statement if each.key == "wallets"],
      [for statement in [local.budget_email_statement] : statement if each.key == "expenses"],
      [for statement in [local.budget_email_statement] : statement if each.key == "wallets"],
      [for statement in local.polar_runtime_statements : statement if each.key == "subscriptions"],
      [for statement in local.gmail_api_runtime_statements : statement if each.key == "gmail"],
    )
  })
}

# Semgrep exception reviewed in docs/security-exceptions.md.
resource "aws_lambda_function" "write_api" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  for_each                       = local.write_domains
  function_name                  = "bflow-${each.key}-write"
  role                           = aws_iam_role.write_api[each.key].arn
  filename                       = "${path.module}/${var.write_lambda_zip_paths[each.key]}"
  source_code_hash               = filebase64sha256("${path.module}/${var.write_lambda_zip_paths[each.key]}")
  handler                        = "bootstrap"
  runtime                        = "provided.al2023"
  architectures                  = ["arm64"]
  memory_size                    = 256
  timeout                        = 30
  reserved_concurrent_executions = var.reserved_concurrent_executions

  # Semgrep exception reviewed in docs/security-exceptions.md.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = merge({
      DATABASE_URL_PARAMETER_NAME = var.write_database_url_parameter_names[each.key]
      DB_POOL_MAX_CONNS           = tostring(var.db_pool_max_conns)
      LOG_LEVEL                   = "INFO"
      }, contains(["expenses", "wallets"], each.key) ? {
      AWS_SES_FROM_EMAIL_PARAMETER_NAME = var.ses_from_email_parameter_name
      APP_FRONTEND_URL                  = var.email_frontend_url
      APP_EMAIL_LOGO_URL                = var.email_logo_url
      SUPPORT_EMAIL                     = var.support_email
      } : {}, each.key == "expenses" ? {
      FCM_SERVICE_ACCOUNT_JSON_PARAMETER_NAME = var.fcm_service_account_json_parameter_name
      } : {}, each.key == "subscriptions" ? {
      POLAR_ACCESS_TOKEN_PARAMETER_NAME = var.polar_access_token_parameter_name
      POLAR_ENVIRONMENT                 = var.polar_environment
      POLAR_PRODUCT_ID_PRO_MONTHLY      = var.polar_product_id_pro_monthly
      POLAR_PRODUCT_ID_PRO_YEARLY       = var.polar_product_id_pro_yearly
      POLAR_APP_BASE_URL                = var.email_frontend_url
      } : each.key == "gmail" ? {
      GMAIL_IMPORT_QUEUE_URL = aws_sqs_queue.gmail_imports.url
      GMAIL_OAUTH_SECRET_ARN = var.gmail_oauth_secret_arn
      GMAIL_API_BASE_URL     = local.gmail_api_base_url
      APP_FRONTEND_URL       = var.email_frontend_url
    } : {})
  }

  depends_on = [aws_cloudwatch_log_group.write_api]
  tags       = var.tags
}

resource "aws_apigatewayv2_integration" "write_api" {
  for_each = local.write_domains
  api_id   = aws_apigatewayv2_api.read_api.id

  integration_type       = "AWS_PROXY"
  integration_method     = "POST"
  integration_uri        = aws_lambda_function.write_api[each.key].invoke_arn
  payload_format_version = "2.0"
  timeout_milliseconds   = 30000
}

resource "aws_apigatewayv2_route" "write_api" {
  for_each  = local.write_routes
  api_id    = aws_apigatewayv2_api.read_api.id
  route_key = each.key
  target    = "integrations/${aws_apigatewayv2_integration.write_api[each.value].id}"

  authorization_type = contains(local.write_public_routes, each.key) ? "NONE" : "CUSTOM"
  authorizer_id      = contains(local.write_public_routes, each.key) ? null : aws_apigatewayv2_authorizer.cookie_or_bearer.id
}

resource "aws_lambda_permission" "write_api" {
  for_each      = local.write_routes
  statement_id  = "AllowWriteRoute-${substr(sha1(each.key), 0, 12)}"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.write_api[each.value].function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.read_api.execution_arn}/*/${split(" ", each.key)[0]}/${local.write_route_paths[each.key]}"
}
