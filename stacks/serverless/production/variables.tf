variable "aws_region" {
  description = "AWS region to deploy the subscription webhook Lambda."
  type        = string
}

variable "function_name" {
  description = "Lambda function name."
  type        = string
  default     = "bflow-subscription-webhooks"
}

variable "lambda_zip_path" {
  description = "Path to the built provided.al2023 ARM64 Lambda archive."
  type        = string
  default     = "../dist/subscription-webhooks.zip"
}

variable "database_url_parameter_name" {
  description = "Name of the SSM SecureString containing the Supabase pooler URL."
  type        = string

  validation {
    condition     = startswith(var.database_url_parameter_name, "/") && !strcontains(var.database_url_parameter_name, "*")
    error_message = "The database SSM parameter name must be an absolute path without wildcards."
  }
}

variable "polar_secret_parameter_name" {
  description = "Name of the SSM SecureString containing Polar's webhook secret."
  type        = string

  validation {
    condition     = startswith(var.polar_secret_parameter_name, "/") && !strcontains(var.polar_secret_parameter_name, "*")
    error_message = "The Polar SSM parameter name must be an absolute path without wildcards."
  }
}

variable "polar_access_token_parameter_name" {
  description = "Name of the SSM SecureString containing the Polar API access token; separate from the webhook signing secret."
  type        = string
  default     = "/bflow/serverless/payments/polar-access-token"

  validation {
    condition     = startswith(var.polar_access_token_parameter_name, "/") && !strcontains(var.polar_access_token_parameter_name, "*")
    error_message = "The Polar API token parameter name must be an absolute path without wildcards."
  }
}

variable "polar_environment" {
  description = "Polar API environment selected by deployment configuration."
  type        = string
  default     = "sandbox"
  validation {
    condition     = contains(["sandbox", "production"], lower(var.polar_environment))
    error_message = "polar_environment must be sandbox or production."
  }
}

variable "polar_product_id_pro_monthly" {
  description = "Polar product ID used for monthly Pro checkouts."
  type        = string
  default     = ""
}

variable "polar_product_id_pro_yearly" {
  description = "Polar product ID used for yearly Pro checkouts."
  type        = string
  default     = ""
}

variable "cognito_user_pool_id" {
  description = "Cognito user pool ID that issues the access tokens accepted by the monolith."
  type        = string

  validation {
    condition     = length(trimspace(var.cognito_user_pool_id)) > 0
    error_message = "The Cognito user pool ID is required."
  }
}

variable "enable_account_lifecycle_routes" {
  description = "Expose the five Q26 account lifecycle routes only after the owner approves the stage cutover."
  type        = bool
  default     = false
}

variable "enable_account_hard_deletion" {
  description = "Emergency gate for destructive account hard deletion; keep disabled until the owner approves stage."
  type        = bool
  default     = false
}

variable "cognito_web_client_id" {
  description = "Web Cognito app-client audience accepted by the API authorizer."
  type        = string
}

variable "cognito_mobile_client_id" {
  description = "Mobile Cognito app-client audience accepted by the API authorizer."
  type        = string
}

variable "cognito_mcp_client_id" {
  description = "bflow-mcp Cognito app-client audience accepted by the API authorizer."
  type        = string
}

variable "cognito_domain" {
  description = "Cognito Hosted UI domain, with or without the https scheme."
  type        = string
}

variable "cognito_redirect_uri" {
  description = "Exact OAuth callback URI registered on the Cognito web app client."
  type        = string
}

variable "session_allowed_origins" {
  description = "Exact browser origins allowed to establish, restore, and close web sessions."
  type        = list(string)
  default = [
    "http://localhost:5173",
    "http://localhost:5174",
    "http://127.0.0.1:5173",
    "http://127.0.0.1:5174",
    "https://bflow-2why.onrender.com",
    "https://www.bflow-studio.com",
  ]
}

variable "authz_lambda_zip_path" {
  description = "Path, relative to terraform/, for the cookie-or-bearer Cognito authorizer Lambda archive."
  type        = string
  default     = "../dist/authz.zip"
}

variable "read_lambda_zip_paths" {
  description = "Paths, relative to terraform/, for the read and user API Lambda archives."
  type        = map(string)
  default = {
    dashboard     = "../dist/dashboard.zip"
    wallets       = "../dist/wallets.zip"
    transactions  = "../dist/transactions.zip"
    transfers     = "../dist/transfers.zip"
    plans         = "../dist/plans.zip"
    budgets       = "../dist/budgets.zip"
    categories    = "../dist/categories.zip"
    notifications = "../dist/notifications.zip"
    users         = "../dist/users.zip"
    files         = "../dist/files.zip"
    receipts      = "../dist/receipts.zip"
  }

  validation {
    condition = length(setsubtract(
      toset(keys(var.read_lambda_zip_paths)),
      toset(["dashboard", "wallets", "transactions", "transfers", "plans", "budgets", "categories", "notifications", "users", "files", "receipts"])
      )) == 0 && length(setsubtract(
      toset(["dashboard", "wallets", "transactions", "transfers", "plans", "budgets", "categories", "notifications", "users", "files", "receipts"]),
      toset(keys(var.read_lambda_zip_paths))
    )) == 0
    error_message = "read_lambda_zip_paths must provide exactly the read, user, plan, transfer, file, and receipt API domain archives."
  }
}

variable "receipt_storage_bucket" {
  description = "Existing private S3 bucket used for receipt uploads and Textract input."
  type        = string
}

variable "receipt_upload_allowed_origins" {
  description = "Browser origins allowed to PUT receipt files to the private S3 bucket."
  type        = list(string)
  default     = ["http://localhost:5173", "http://localhost:5174", "https://www.bflow-studio.com"]
}

variable "receipt_ocr_request_lambda_zip_path" {
  type    = string
  default = "../dist/receipt-ocr-request.zip"
}

variable "receipt_ocr_result_lambda_zip_path" {
  type    = string
  default = "../dist/receipt-ocr-result.zip"
}

variable "read_api_stage_name" {
  description = "HTTP API stage name. The API uses the default execute-api endpoint."
  type        = string
  default     = "read"
}

variable "read_lambda_memory_size" {
  description = "Starting memory allocation; tune using stage measurements before production."
  type        = number
  default     = 256

  validation {
    condition     = var.read_lambda_memory_size >= 128 && var.read_lambda_memory_size <= 10240 && floor(var.read_lambda_memory_size) == var.read_lambda_memory_size
    error_message = "Lambda memory must be an integer between 128 and 10240 MiB."
  }
}

variable "read_api_throttling_rate_limit" {
  description = "Proposed per-route HTTP API token-bucket rate; see ADR-0003 before production."
  type        = number
  default     = 0.555556
}

variable "read_api_throttling_burst_limit" {
  description = "Proposed per-route HTTP API token-bucket burst; see ADR-0003 before production."
  type        = number
  default     = 100
}

variable "write_lambda_zip_paths" {
  description = "Paths, relative to terraform/, for the write API Lambda archives."
  type        = map(string)
  default = {
    categories       = "../dist/categories-write.zip"
    budgets          = "../dist/budgets-write.zip"
    wallets          = "../dist/wallets-write.zip"
    incomes          = "../dist/incomes-write.zip"
    expenses         = "../dist/expenses-write.zip"
    transfers        = "../dist/transfers-write.zip"
    "recurring-crud" = "../dist/recurring-crud.zip"
    subscriptions    = "../dist/subscriptions-write.zip"
    gmail            = "../dist/gmail.zip"
  }

  validation {
    condition = length(setsubtract(toset(keys(var.write_lambda_zip_paths)), toset([
      "categories", "budgets", "wallets", "incomes", "expenses", "transfers", "recurring-crud", "subscriptions", "gmail"
      ]))) == 0 && length(setsubtract(toset([
      "categories", "budgets", "wallets", "incomes", "expenses", "transfers", "recurring-crud", "subscriptions", "gmail"
    ]), toset(keys(var.write_lambda_zip_paths)))) == 0
    error_message = "write_lambda_zip_paths must provide exactly the configured write API domain archives."
  }
}

variable "public_lambda_zip_paths" {
  description = "Paths, relative to terraform/, for legal, contact, and auth session Lambda archives."
  type        = map(string)
  default = {
    legal   = "../dist/legal.zip"
    contact = "../dist/contact.zip"
    auth    = "../dist/auth.zip"
  }

  validation {
    condition     = length(setsubtract(toset(keys(var.public_lambda_zip_paths)), toset(["legal", "contact", "auth"]))) == 0 && length(setsubtract(toset(["legal", "contact", "auth"]), toset(keys(var.public_lambda_zip_paths)))) == 0
    error_message = "public_lambda_zip_paths must provide exactly legal, contact, and auth archives."
  }
}

variable "write_database_url_parameter_names" {
  description = "SSM SecureString parameter names for each write Lambda database URL."
  type        = map(string)
  default = {
    categories       = "/bflow/serverless/write/categories/database-url"
    budgets          = "/bflow/serverless/write/budgets/database-url"
    wallets          = "/bflow/serverless/write/wallets/database-url"
    incomes          = "/bflow/serverless/write/incomes/database-url"
    expenses         = "/bflow/serverless/write/expenses/database-url"
    transfers        = "/bflow/serverless/write/transfers/database-url"
    "recurring-crud" = "/bflow/serverless/write/recurring-crud/database-url"
    subscriptions    = "/bflow/serverless/write/subscriptions/database-url"
    gmail            = "/bflow/serverless/write/gmail/database-url"
  }

  validation {
    condition = length(setsubtract(toset(keys(var.write_database_url_parameter_names)), toset([
      "categories", "budgets", "wallets", "incomes", "expenses", "transfers", "recurring-crud", "subscriptions", "gmail"
      ]))) == 0 && length(setsubtract(toset([
      "categories", "budgets", "wallets", "incomes", "expenses", "transfers", "recurring-crud", "subscriptions", "gmail"
      ]), toset(keys(var.write_database_url_parameter_names)))) == 0 && alltrue([
      for name in values(var.write_database_url_parameter_names) : startswith(name, "/") && !strcontains(name, "*")
    ])
    error_message = "Write DB parameter names must contain exactly the configured domains and be absolute paths without wildcards."
  }
}

variable "write_api_throttling_rate_limit" {
  description = "Proposed per-route HTTP API token-bucket rate for write routes; validate during canary."
  type        = number
  default     = 5
}

variable "write_api_throttling_burst_limit" {
  description = "Proposed per-route HTTP API token-bucket burst for write routes; validate during canary."
  type        = number
  default     = 10
}

variable "ses_from_email_parameter_name" {
  description = "SSM SecureString parameter name containing the verified SES sender address."
  type        = string
  default     = "/bflow/serverless/notifications/ses-from-address"
  validation {
    condition     = startswith(var.ses_from_email_parameter_name, "/") && !strcontains(var.ses_from_email_parameter_name, "*")
    error_message = "The SES sender parameter name must be an absolute path without wildcards."
  }
}

variable "fcm_service_account_json_parameter_name" {
  description = "SSM SecureString parameter name containing the Firebase service account JSON."
  type        = string
  default     = "/bflow/serverless/notifications/fcm-service-account-json"
  validation {
    condition     = startswith(var.fcm_service_account_json_parameter_name, "/") && !strcontains(var.fcm_service_account_json_parameter_name, "*")
    error_message = "The FCM service account parameter name must be an absolute path without wildcards."
  }
}

variable "ses_from_identity_arn" {
  description = "SES identity ARN that scopes SendEmail to the configured sender."
  type        = string
}

variable "email_frontend_url" {
  description = "Frontend base URL used in email templates."
  type        = string
}

variable "email_logo_url" {
  description = "Logo URL used in email templates."
  type        = string
}

variable "support_email" {
  description = "Support address rendered in email templates."
  type        = string
}

variable "maintenance_lambda_zip_path" {
  description = "Path, relative to terraform/, for the maintenance Lambda archive."
  type        = string
  default     = "../dist/maintenance.zip"
}

variable "recurring_lambda_zip_path" {
  description = "Path, relative to terraform/, for the recurring transaction Lambda archive."
  type        = string
  default     = "../dist/recurring.zip"
}

variable "recurring_database_url_parameter_name" {
  description = "SSM SecureString parameter name for the recurring worker database URL."
  type        = string
  default     = "/bflow/serverless/recurring/database-url"

  validation {
    condition     = startswith(var.recurring_database_url_parameter_name, "/") && !strcontains(var.recurring_database_url_parameter_name, "*")
    error_message = "The recurring database URL parameter name must be an absolute path without wildcards."
  }
}

variable "maintenance_database_url_parameter_name" {
  description = "SSM SecureString name for the maintenance Lambda database URL."
  type        = string
  default     = "/bflow/serverless/maintenance/database-url"

  validation {
    condition     = startswith(var.maintenance_database_url_parameter_name, "/") && !strcontains(var.maintenance_database_url_parameter_name, "*")
    error_message = "Maintenance database parameter name must be an absolute path without wildcards."
  }
}

variable "gmail_oauth_secret_arn" {
  description = "ARN of the existing Secrets Manager secret used by the monolith for Gmail OAuth client credentials."
  type        = string
}

variable "gmail_api_base_url" {
  description = "Optional public API base URL for the Gmail OAuth callback; defaults to the configured HTTP API stage URL."
  type        = string
  default     = ""
}

variable "reserved_concurrent_executions" {
  description = "Optional Lambda concurrency cap. -1 leaves concurrency unreserved."
  type        = number
  default     = -1

  validation {
    condition     = var.reserved_concurrent_executions == -1 || (var.reserved_concurrent_executions >= 1 && floor(var.reserved_concurrent_executions) == var.reserved_concurrent_executions)
    error_message = "Reserved concurrency must be -1 or a positive integer."
  }
}

variable "db_pool_max_conns" {
  description = "Maximum pgx connections per Lambda execution environment."
  type        = number
  default     = 1

  validation {
    condition     = var.db_pool_max_conns >= 1 && floor(var.db_pool_max_conns) == var.db_pool_max_conns
    error_message = "DB pool maximum must be a positive integer."
  }
}

variable "tags" {
  description = "Tags applied to created AWS resources."
  type        = map(string)
  default     = {}
}
