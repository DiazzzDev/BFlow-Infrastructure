variable "aws_region" {
  type        = string
  description = "AWS region for the MCP Lambda, HTTP API, ACM certificate, and SSM parameter."
  default     = "us-east-1"
}

variable "lambda_zip_path" {
  type        = string
  description = "Path to the real ZIP built from bflow-mcp. Required so a validation placeholder cannot be used for plan or apply."
}

variable "lambda_artifact_bucket_name" {
  type        = string
  description = "Optional S3 bucket name for the Lambda deployment package. The default includes the AWS account ID and region."
  default     = null
  nullable    = true
}

variable "lambda_function_name" {
  type        = string
  description = "Lambda function name; also set as the GitHub Actions LAMBDA_FUNCTION_NAME variable."
  default     = "bflow-mcp"
}

variable "lambda_execution_role_name" {
  type        = string
  description = "Execution role assumed by the MCP Lambda."
  default     = "bflow-mcp-lambda-execution-role"
}

variable "github_actions_role_name" {
  type        = string
  description = "OIDC role used by the existing bflow-mcp deploy-lambda.yml workflow."
  default     = "bflow-mcp-lambda-deploy-role"
}

variable "proxy_signing_secret_parameter_name" {
  type        = string
  description = "SSM SecureString name read by the MCP application at startup."
  default     = "/prod/bflow-mcp/BFLOW_MCP_PROXY_SIGNING_SECRET"
}

variable "proxy_signing_secret" {
  type        = string
  description = "Write-only value for the new SSM parameter. Supply via TF_VAR_proxy_signing_secret from a protected environment, never via tfvars or a CLI argument."
  sensitive   = true
  ephemeral   = true
  nullable    = false
}

variable "proxy_signing_secret_version" {
  type        = number
  description = "Non-secret version marker for value_wo; increment it when rotating the SSM parameter value managed by this stack."
  default     = 1
}

variable "proxy_signing_secret_kms_key_arn" {
  type        = string
  description = "Optional customer-managed KMS key ARN for the SecureString. Leave null to use the SSM default key."
  default     = null
  nullable    = true
}

variable "lambda_web_adapter_layer_arn" {
  type        = string
  description = "Optional override for the x86_64 Lambda Web Adapter layer ARN."
  default     = null
  nullable    = true
}

variable "api_domain_name" {
  type        = string
  description = "Custom domain for the MCP HTTP API."
  default     = "mcp.bflow-studio.com"
}

variable "acm_validation_record_fqdns" {
  type        = list(string)
  description = "FQDNs of ACM DNS validation records created outside Terraform. Keep empty until the ACM CNAME validation record has been added; no traffic DNS record is managed here."
  default     = []
}

variable "api_throttling_rate_limit" {
  type        = number
  description = "Default route request rate limit for the HTTP API, in requests per second."
  default     = 10
}

variable "api_throttling_burst_limit" {
  type        = number
  description = "Default route burst limit for the HTTP API."
  default     = 20
}

variable "cognito_issuer_uri" {
  type        = string
  description = "Current non-secret Cognito issuer used by the ECS MCP service."
  default     = "https://cognito-idp.us-east-1.amazonaws.com/us-east-1_M6tN3H360"
}

variable "cognito_hosted_ui_domain" {
  type        = string
  description = "Current non-secret Cognito hosted UI domain used by the ECS MCP service."
  default     = "auth.bflow-studio.com"
}

variable "cognito_app_client_id" {
  type        = string
  description = "Current public Cognito app client ID used by the ECS MCP service."
  default     = "45bvmv37rrpeq1j2rdp04i9a8"
}

variable "cognito_default_identity_provider" {
  type        = string
  description = "Optional default Cognito identity provider; empty matches the current ECS configuration."
  default     = ""
}

variable "bflow_api_base_url" {
  type        = string
  description = "Current non-secret BFlow API base URL used by the ECS MCP service."
  default     = "https://api.bflow-studio.com/"
}

variable "mcp_public_base_url" {
  type        = string
  description = "Public MCP origin and OAuth resource identifier."
  default     = "https://mcp.bflow-studio.com"
}

variable "proxy_allowed_redirect_uris" {
  type        = list(string)
  description = "Allowed OAuth callback URIs, carried over from the current non-secret ECS configuration."
  default = [
    "https://chatgpt.com/connector_platform_oauth_redirect",
    "https://claude.ai/api/mcp/auth_callback",
  ]
}

variable "cimd_allowed_client_ids" {
  type        = list(string)
  description = "Allowed CIMD client metadata URLs, carried over from the current non-secret ECS configuration."
  default = [
    "https://github.com/copilot/cli/client-metadata.json",
    "https://claude.ai/oauth/mcp-oauth-client-metadata",
  ]
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources that support tags."
  default = {
    Project     = "bflow-mcp"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}
