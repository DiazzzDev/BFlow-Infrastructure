output "function_url" {
  description = "Public Polar webhook URL. Configure it in Polar with /api/v1/webhooks/polar appended."
  value       = aws_lambda_function_url.subscription_webhooks.function_url
}

output "lambda_function_name" {
  description = "Subscription webhook Lambda function name."
  value       = aws_lambda_function.subscription_webhooks.function_name
}

output "log_group_name" {
  description = "CloudWatch log group with 7-day retention."
  value       = aws_cloudwatch_log_group.subscription_webhooks.name
}

output "read_api_base_url" {
  description = "Default execute-api endpoint for the read API stage."
  value       = "${aws_apigatewayv2_api.read_api.api_endpoint}/${aws_apigatewayv2_stage.read_api.name}"
}

output "read_api_lambda_names" {
  description = "Names of the seven read and user API Lambda functions."
  value       = { for domain, function in aws_lambda_function.read_api : domain => function.function_name }
}

output "read_api_authorizer_id" {
  description = "Cognito cookie-or-bearer Lambda authorizer ID for the HTTP API."
  value       = aws_apigatewayv2_authorizer.cookie_or_bearer.id
}

output "write_api_lambda_names" {
  description = "Names of the write-domain Lambda functions."
  value       = { for domain, function in aws_lambda_function.write_api : domain => function.function_name }
}

output "public_api_lambda_names" {
  description = "Names of the legal and contact API Lambda functions."
  value       = { for domain, function in aws_lambda_function.public_api : domain => function.function_name }
}

output "maintenance_lambda_name" {
  description = "Name of the disabled-by-default maintenance Lambda."
  value       = aws_lambda_function.maintenance.function_name
}

output "idempotency_cleanup_schedule_arn" {
  description = "EventBridge Scheduler ARN; schedule is disabled by default."
  value       = aws_scheduler_schedule.idempotency_cleanup.arn
}
