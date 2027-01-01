resource "aws_cloudwatch_log_group" "api_access" {
  name              = "/aws/apigateway/bflow-mcp"
  retention_in_days = 365
  tags              = var.tags
}
