output "lambda_function_name" {
  description = "Set as the GitHub Actions LAMBDA_FUNCTION_NAME variable."
  value       = aws_lambda_function.mcp.function_name
}

output "lambda_alias_name" {
  description = "Set as the GitHub Actions LAMBDA_ALIAS variable."
  value       = aws_lambda_alias.production.name
}

output "lambda_artifact_bucket_name" {
  description = "S3 bucket for the initial package and future workflow uploads under releases/."
  value       = aws_s3_bucket.lambda_artifacts.bucket
}

output "github_actions_role_arn" {
  description = "Set as the GitHub Actions AWS_ROLE_ARN variable. The workflow must be dispatched from main."
  value       = aws_iam_role.github_actions.arn
}

output "http_api_invoke_url" {
  description = "Default-stage HTTP API endpoint, available before custom-domain DNS validation."
  value       = aws_apigatewayv2_api.mcp.api_endpoint
}

output "acm_dns_validation_records" {
  description = "Create these ACM CNAME validation records in the DNS provider; they do not route traffic."
  value = [
    for option in aws_acm_certificate.mcp.domain_validation_options : {
      domain_name = option.domain_name
      name        = option.resource_record_name
      type        = option.resource_record_type
      value       = option.resource_record_value
    }
  ]
}

output "custom_domain_name" {
  description = "Custom API Gateway domain, created after ACM DNS validation is supplied."
  value       = try(aws_apigatewayv2_domain_name.mcp[0].domain_name, null)
}

output "proxy_signing_secret_parameter_arn" {
  description = "ARN authorized by the Lambda role; no parameter value is read or output."
  value       = local.parameter_arn
}
