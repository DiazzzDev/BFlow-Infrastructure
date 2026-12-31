# The MCP OAuth and protocol endpoints are handled by the application at $default.
# This override adds access logs without changing the route or stage contract.
resource "aws_apigatewayv2_stage" "default" {
  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_access.arn
    format = jsonencode({
      requestId       = "$context.requestId"
      routeKey        = "$context.routeKey"
      status          = "$context.status"
      integration     = "$context.integration.status"
      responseLatency = "$context.responseLatency"
    })
  }
}
