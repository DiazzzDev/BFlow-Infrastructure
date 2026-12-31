resource "aws_s3_bucket_policy" "lambda_artifacts_tls" {
  bucket = aws_s3_bucket.lambda_artifacts.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource = [
        aws_s3_bucket.lambda_artifacts.arn,
        "${aws_s3_bucket.lambda_artifacts.arn}/*",
      ]
      Condition = {
        Bool = { "aws:SecureTransport" = "false" }
      }
    }]
  })
}

resource "aws_iam_policy" "lambda_execution_boundary" {
  name = "${var.lambda_execution_role_name}-permissions-boundary"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid      = "WriteOnlyThisLambdaLogGroup"
          Effect   = "Allow"
          Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
          Resource = "${aws_cloudwatch_log_group.mcp.arn}:*"
        },
        {
          Sid      = "ReadOnlyProxySigningParameter"
          Effect   = "Allow"
          Action   = ["ssm:GetParameter"]
          Resource = local.parameter_arn
        },
      ],
      var.proxy_signing_secret_kms_key_arn == null ? [] : [
        {
          Sid      = "DecryptOnlyProxySigningParameter"
          Effect   = "Allow"
          Action   = ["kms:Decrypt"]
          Resource = var.proxy_signing_secret_kms_key_arn
        }
      ]
    )
  })
  tags = var.tags
}
