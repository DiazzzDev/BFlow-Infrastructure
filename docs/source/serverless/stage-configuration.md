# Stage configuration

The stage workflow does not load a `.env` file. `deploy-serverless.yml` runs
from BFlow-Infrastructure and reads its GitHub Environments. Terraform passes
each Lambda the names of SSM or Secrets Manager parameters; store values there.
A local `.env` does not configure or validate the AWS stack.

The central repository includes
`stacks/serverless/production/terraform.tfvars.example` as a Terraform
variable template with fictitious values. It is not a `.env` and contains no
usable credentials. The workflow reads the `TF_VARS_HCL` secret from each
`*-plan` environment. Store those GitHub Environment values in
BFlow-Infrastructure, not in the application repository.

## GitHub Environment template

Create `staging-plan`, `staging`, `production-plan`, and `production`. In
each environment, configure:

~~~text
AWS_ACCOUNT_ID       = <12-digit AWS account ID for this environment>
AWS_REGION           = <AWS region for this environment>
TF_STATE_BUCKET      = <existing state bucket>
TF_STATE_READY       = false until the owner reviews and imports the state
~~~

Also set `AWS_PLAN_ROLE_ARN` as a variable in `staging-plan` and
`production-plan`, `AWS_APPLY_ROLE_ARN` in `staging` and `production`, and the
`TF_VARS_HCL` secret in both plan environments. The migration workflow
separately uses `MONOLITH_FLYWAY_DISABLED` and the `FLYWAY_URL`,
`FLYWAY_USER`, and `FLYWAY_PASSWORD` secrets. Do not store sensitive values
in this repository.

`TF_VARS_HCL` must set these required Terraform inputs. This is a list of
names, not an executable file or sample values:

~~~hcl
# Complete in the TF_VARS_HCL secret in each *-plan environment.
# aws_region = ...
# database_url_parameter_name = ...
# polar_secret_parameter_name = ...
# alert_email = ...
# cognito_user_pool_id = ...
# cognito_web_client_id = ...
# cognito_mobile_client_id = ...
# cognito_mcp_client_id = ...
# cognito_domain = ...
# cognito_redirect_uri = ...
# receipt_storage_bucket = ...
# ses_from_identity_arn = ...
# email_frontend_url = ...
# email_logo_url = ...
# support_email = ...
# gmail_oauth_secret_arn = ...
~~~

Keep `enable_account_lifecycle_routes=false` and
`enable_account_hard_deletion=false` until the owner approves stage tests. Do
not put passwords, tokens, email credentials, or OAuth content in
`TF_VARS_HCL`; use the existing SSM SecureString parameters and Gmail secret.
See the [pipeline IAM guide](pipeline-iam.md) for the minimum roles. Their effective permissions still
require an approved stage plan and apply.

## Runtime value checklist

- Confirm the three Cognito client IDs and registered callback URI.
- Create or validate the SSM parameter names used by Terraform and place the
  database, Polar, and SES credentials there. Check the KMS key ARN that
  encrypts SecureString; do not copy values into Actions.
- Confirm the existing private receipt bucket, its region, and S3 permissions.
- Confirm the SES identity ARN and that the account can send outside the
  sandbox before enabling email.
- Confirm the existing Gmail OAuth secret and the monolith KMS alias; verify
  persisted-token decryption compatibility in stage.
- Set `TF_STATE_READY=true` only after preparing/importing state and reviewing
  a plan that does not recreate existing resources.

The central `scripts/serverless/check_deploy_config.py` preflight checks
required inputs without printing values. `scripts/serverless/check_runtime_inputs.py`
checks AWS references by metadata while creating the plan. Until run with real
stage roles, both leave effective existence and access **UNVERIFIED**.
