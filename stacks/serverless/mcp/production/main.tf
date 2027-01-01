data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}
data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  parameter_arn = "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${var.proxy_signing_secret_parameter_name}"
  lambda_artifact_bucket_name = coalesce(
    var.lambda_artifact_bucket_name,
    "${data.aws_caller_identity.current.account_id}-bflow-mcp-lambda-artifacts-${var.aws_region}"
  )

  lambda_web_adapter_layer_arn = coalesce(
    var.lambda_web_adapter_layer_arn,
    "arn:${data.aws_partition.current.partition}:lambda:${var.aws_region}:753240598075:layer:LambdaAdapterLayerX86:30"
  )

  acm_validation_complete = length(var.acm_validation_record_fqdns) > 0

  lambda_environment = {
    SPRING_PROFILES_ACTIVE                   = "prod"
    COGNITO_ISSUER_URI                       = var.cognito_issuer_uri
    COGNITO_HOSTED_UI_DOMAIN                 = var.cognito_hosted_ui_domain
    COGNITO_APP_CLIENT_ID                    = var.cognito_app_client_id
    COGNITO_DEFAULT_IDENTITY_PROVIDER        = var.cognito_default_identity_provider
    BFLOW_API_BASE_URL                       = var.bflow_api_base_url
    BFLOW_MCP_PUBLIC_BASE_URL                = var.mcp_public_base_url
    BFLOW_MCP_RESOURCE_IDENTIFIER            = var.mcp_public_base_url
    BFLOW_MCP_PROXY_ALLOWED_REDIRECT_URIS    = join(",", var.proxy_allowed_redirect_uris)
    BFLOW_MCP_CIMD_ALLOWED_CLIENT_IDS        = join(",", var.cimd_allowed_client_ids)
    BFLOW_MCP_PROXY_SIGNING_SECRET_PARAMETER = var.proxy_signing_secret_parameter_name
    PORT                                     = "8081"
    AWS_LWA_PORT                             = "8081"
    AWS_LWA_READINESS_CHECK_PATH             = "/actuator/health/readiness"
    AWS_LAMBDA_EXEC_WRAPPER                  = "/opt/bootstrap"
  }
}

resource "aws_cloudwatch_log_group" "mcp" {
  name              = "/aws/lambda/${var.lambda_function_name}"
  retention_in_days = 14
  tags              = var.tags
}

data "aws_iam_policy_document" "lambda_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_execution" {
  name               = var.lambda_execution_role_name
  assume_role_policy = data.aws_iam_policy_document.lambda_trust.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "lambda_parameter_access" {
  name = "bflow-mcp-read-proxy-signing-secret"
  role = aws_iam_role.lambda_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [{
        Sid      = "ReadProxySigningParameter"
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = local.parameter_arn
      }],
      var.proxy_signing_secret_kms_key_arn == null ? [] : [{
        Sid      = "DecryptProxySigningParameter"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = var.proxy_signing_secret_kms_key_arn
      }]
    )
  })
}

resource "aws_ssm_parameter" "proxy_signing_secret" {
  name             = var.proxy_signing_secret_parameter_name
  description      = "Signing secret consumed by the production bflow-mcp Lambda."
  type             = "SecureString"
  key_id           = var.proxy_signing_secret_kms_key_arn
  value_wo         = var.proxy_signing_secret
  value_wo_version = var.proxy_signing_secret_version
  tags             = var.tags
}

resource "aws_s3_bucket" "lambda_artifacts" {
  bucket = local.lambda_artifact_bucket_name
  tags   = var.tags
}

resource "aws_s3_bucket_public_access_block" "lambda_artifacts" {
  bucket                  = aws_s3_bucket.lambda_artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "lambda_artifacts" {
  bucket = aws_s3_bucket.lambda_artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "lambda_artifacts" {
  bucket = aws_s3_bucket.lambda_artifacts.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_object" "lambda_package" {
  bucket                 = aws_s3_bucket.lambda_artifacts.id
  key                    = "initial/${filesha256(var.lambda_zip_path)}.zip"
  source                 = var.lambda_zip_path
  server_side_encryption = "AES256"
  tags                   = var.tags

  depends_on = [
    aws_s3_bucket_public_access_block.lambda_artifacts,
    aws_s3_bucket_server_side_encryption_configuration.lambda_artifacts,
    aws_s3_bucket_versioning.lambda_artifacts,
  ]
}

resource "aws_lambda_function" "mcp" {
  function_name     = var.lambda_function_name
  role              = aws_iam_role.lambda_execution.arn
  s3_bucket         = aws_s3_object.lambda_package.bucket
  s3_key            = aws_s3_object.lambda_package.key
  s3_object_version = aws_s3_object.lambda_package.version_id
  source_code_hash  = filebase64sha256(var.lambda_zip_path)
  handler           = "run.sh"
  runtime           = "java25"
  architectures     = ["x86_64"]
  layers            = [local.lambda_web_adapter_layer_arn]
  memory_size       = 1769
  timeout           = 29
  publish           = true

  snap_start {
    apply_on = "PublishedVersions"
  }

  environment {
    variables = local.lambda_environment
  }

  tags = var.tags

  depends_on = [
    aws_cloudwatch_log_group.mcp,
    aws_iam_role_policy_attachment.lambda_logs,
    aws_iam_role_policy.lambda_parameter_access,
    aws_ssm_parameter.proxy_signing_secret,
    aws_s3_object.lambda_package,
  ]

  lifecycle {
    # CI owns subsequent code releases; Terraform owns the initial package and
    # configuration without rolling the function back to the checked-in ZIP.
    ignore_changes = [s3_bucket, s3_key, s3_object_version, source_code_hash]

    precondition {
      condition     = fileexists(var.lambda_zip_path)
      error_message = "lambda_zip_path must point to the real bflow-mcp Lambda ZIP; build it with ./mvnw -B clean verify before plan or apply."
    }
  }
}

resource "aws_lambda_alias" "production" {
  name             = "production"
  description      = "Production version of bflow-mcp."
  function_name    = aws_lambda_function.mcp.function_name
  function_version = aws_lambda_function.mcp.version

  lifecycle {
    # deploy-lambda.yml publishes a new version and moves this alias.
    ignore_changes = [function_version]
  }
}

resource "aws_apigatewayv2_api" "mcp" {
  name          = "bflow-mcp"
  protocol_type = "HTTP"
  description   = "HTTP API for the production bflow-mcp Lambda."
  tags          = var.tags
}

resource "aws_apigatewayv2_integration" "mcp" {
  api_id                 = aws_apigatewayv2_api.mcp.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_alias.production.arn
  integration_method     = "POST"
  payload_format_version = "2.0"
  timeout_milliseconds   = 29000
}

resource "aws_apigatewayv2_route" "default" {
  api_id    = aws_apigatewayv2_api.mcp.id
  route_key = "$default"
  target    = "integrations/${aws_apigatewayv2_integration.mcp.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.mcp.id
  name        = "$default"
  auto_deploy = true
  tags        = var.tags

  default_route_settings {
    throttling_rate_limit  = var.api_throttling_rate_limit
    throttling_burst_limit = var.api_throttling_burst_limit
  }
}

resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "AllowHttpApiInvokeProductionAlias"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.mcp.function_name
  qualifier     = aws_lambda_alias.production.name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.mcp.execution_arn}/*/*"
}

resource "aws_acm_certificate" "mcp" {
  domain_name       = var.api_domain_name
  validation_method = "DNS"
  tags              = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_acm_certificate_validation" "mcp" {
  count = local.acm_validation_complete ? 1 : 0

  certificate_arn         = aws_acm_certificate.mcp.arn
  validation_record_fqdns = var.acm_validation_record_fqdns
}

resource "aws_apigatewayv2_domain_name" "mcp" {
  count       = local.acm_validation_complete ? 1 : 0
  domain_name = var.api_domain_name
  tags        = var.tags

  domain_name_configuration {
    certificate_arn = aws_acm_certificate_validation.mcp[0].certificate_arn
    endpoint_type   = "REGIONAL"
    security_policy = "TLS_1_2"
  }
}

resource "aws_apigatewayv2_api_mapping" "mcp" {
  count       = local.acm_validation_complete ? 1 : 0
  api_id      = aws_apigatewayv2_api.mcp.id
  domain_name = aws_apigatewayv2_domain_name.mcp[0].domain_name
  stage       = aws_apigatewayv2_stage.default.name
}

data "aws_iam_policy_document" "github_actions_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:DiazzzDev/bflow-mcp:ref:refs/heads/main"]
    }
  }
}

resource "aws_iam_role" "github_actions" {
  name               = var.github_actions_role_name
  assume_role_policy = data.aws_iam_policy_document.github_actions_trust.json
  tags               = var.tags
}

resource "aws_iam_role_policy" "github_actions_deploy" {
  name = "bflow-mcp-lambda-deploy"
  role = aws_iam_role.github_actions.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "UpdateAndPublishLambdaCode"
        Effect = "Allow"
        Action = [
          "lambda:UpdateFunctionCode",
          "lambda:PublishVersion",
        ]
        Resource = aws_lambda_function.mcp.arn
      },
      {
        Sid      = "WaitForLambdaVersions"
        Effect   = "Allow"
        Action   = ["lambda:GetFunctionConfiguration"]
        Resource = [aws_lambda_function.mcp.arn, "${aws_lambda_function.mcp.arn}:*"]
      },
      {
        Sid      = "MoveProductionAlias"
        Effect   = "Allow"
        Action   = ["lambda:UpdateAlias"]
        Resource = aws_lambda_alias.production.arn
      },
      {
        Sid      = "UploadAndReadLambdaArtifact"
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject"]
        Resource = "${aws_s3_bucket.lambda_artifacts.arn}/releases/*"
      },
    ]
  })
}
