# Owner's runbook: read deployment and canary

This runbook has not been executed against AWS, Cognito, Cloudflare, or the
production pooler. Use it only with a stage AWS account and temporary
credentials. The Terraform root uses fixed resource names such as
`bflow-read-api` and `bflow-dashboard`; stage must use an AWS account separate
from production.

## API Gateway release and stage

The central pipeline builds packages from the Serverless repository's `main`
branch and runs Terraform from `stacks/serverless/production`. Do not apply
Terraform from this runbook or store local state in the application repository.

Run `deploy-serverless.yml` from BFlow-Infrastructure for `staging` with a
change identifier. Review the saved plan and approve the environment before
apply. The workflow applies the entire root, including the
`subscription-webhooks` Function URL, not only API Gateway.

Use the workflow outputs for the base URL, authorizer, and Lambda names.
Terraform configuration and plan secrets live in BFlow-Infrastructure GitHub
Environments; see [stage configuration](stage-configuration.md).

## SSM parameters

Configure parameter names in Terraform, never their values:

| Purpose | Terraform variable | Example repository name | Lambda environment variable |
|---|---|---|---|
| Read-only pooler URL | `database_url_parameter_name` | `/bflow/serverless/database-url` | `DATABASE_URL_PARAMETER_NAME` |
| Polar webhook secret (Lambda in the same root) | `polar_secret_parameter_name` | `/bflow/serverless/polar-webhook-secret` | `POLAR_WEBHOOK_SECRET_PARAMETER_NAME` |

The names come from
`stacks/serverless/production/terraform.tfvars.example`. The owner must confirm
that they exist in the stage account and region and that the database parameter
contains a read-only role. To check names without reading values:

~~~powershell
aws ssm describe-parameters --parameter-filters "Key=Name,Option=Equals,Values=/bflow/serverless/database-url" --query "Parameters[].Name" --output text
aws ssm describe-parameters --parameter-filters "Key=Name,Option=Equals,Values=/bflow/serverless/polar-webhook-secret" --query "Parameters[].Name" --output text
~~~

**UNVERIFIED:** Actual names, existence, KMS policy, values, and database role
in the stage/production account.

## Read-only pooler measurement

With `psql` and `pgbench` installed, load `BFLOW_POOLER_TEST_URL` from the
approved secret manager into a protected local session. Do not put the URL in
the repository, a file, shell history, or logs. The script forces TLS,
`default_transaction_read_only=on`, checks that the role is not elevated and
has no DML privileges on user tables, and caps the benchmark at **5 clients**:

~~~powershell
.\tools\perf\measure-pooler-readonly.ps1 -DurationSeconds 60
Remove-Item Env:BFLOW_POOLER_TEST_URL
~~~

The benchmark runs only `pgbench -S` (SELECT), reports throughput and latency,
and never runs `pgbench -i`. Do not increase the client count. The script has
not been run against production; the result and pooler limits remain
**UNVERIFIED**.

## Cognito authorizer

The Terraform authorizer accepts the web, mobile, and bflow-mcp app clients.
The pipeline passes audiences through `TF_VAR_cognito_web_client_id`,
`TF_VAR_cognito_mobile_client_id`, and `TF_VAR_cognito_mcp_client_id`. Obtain
a temporary access token through each client's real stage flow; do not store
or print tokens. In PowerShell 7, set the stage URL and sensitive values only
through the approved local mechanism:

~~~powershell
$env:READ_API_BASE_URL = "<read_api_base_url from the workflow summary>"
$env:COGNITO_WEB_CLIENT_ID = "<web-app-client-id>"
$env:COGNITO_MOBILE_CLIENT_ID = "<mobile-app-client-id>"
$env:COGNITO_MCP_CLIENT_ID = "<bflow-mcp-app-client-id>"
$env:WEB_ACCESS_TOKEN = "<temporary-web-access-token>"
$env:MOBILE_ACCESS_TOKEN = "<temporary-mobile-access-token>"
$env:MCP_ACCESS_TOKEN = "<temporary-bflow-mcp-access-token>"
~~~

Decode the payload locally and call the authenticated endpoint with each
token. The check must fail if `token_use` is not `access` or `client_id` does
not match the expected client:

~~~powershell
function Test-ReadClient($Label, $Token, $ClientId) {
    $parts = $Token.Split(".")
    if ($parts.Length -ne 3) { throw "$Label token is not a JWT" }
    $payload = $parts[1].Replace("-", "+").Replace("_", "/")
    while (($payload.Length % 4) -ne 0) { $payload += "=" }
    $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)) | ConvertFrom-Json
    if ($claims.token_use -ne "access") { throw "$Label token_use is not access" }
    if ($claims.client_id -ne $ClientId) { throw "$Label client_id does not match" }
    $response = Invoke-WebRequest -Method Get -Uri ($env:READ_API_BASE_URL + "/api/v1/categories") -Headers @{ Authorization = "Bearer $Token" } -SkipHttpErrorCheck
    if ($response.StatusCode -ne 200) { throw "$Label authorizer returned HTTP $($response.StatusCode)" }
    Write-Output "$Label access token accepted"
}
Test-ReadClient "web" $env:WEB_ACCESS_TOKEN $env:COGNITO_WEB_CLIENT_ID
Test-ReadClient "mobile" $env:MOBILE_ACCESS_TOKEN $env:COGNITO_MOBILE_CLIENT_ID
Test-ReadClient "bflow-mcp" $env:MCP_ACCESS_TOKEN $env:COGNITO_MCP_CLIENT_ID
Remove-Item Env:WEB_ACCESS_TOKEN, Env:MOBILE_ACCESS_TOKEN, Env:MCP_ACCESS_TOKEN
~~~

This checks all three audiences and that the Lambda accepts
`token_use=access`. It does not test native API Gateway rejection of expired
tokens, invalid signatures, or JWKS failures.

**UNVERIFIED:** The real User Pool, app client IDs, issuer, login flows, and
web/mobile token shapes are not available in the repository. The real
authorizer, native rejections, CORS, and Lambda-to-Supabase connection require
a stage run.

## Cloudflare GET canary and route order

The repository contains no Worker, Origin Rule, route ID, zone ID, or
production Cloudflare origin. Terraform creates an execute-api endpoint and
does not manage Cloudflare. The origin change and canary percentage are
therefore **UNVERIFIED** here. Do not invent IDs or change routing until the
owner identifies the active routing mechanism.

After that mechanism is confirmed, route one path at a time. First send a
direct canary request to stage, compare status and response envelope with the
monolith, and leave the other paths on the monolith. Promote only that path;
restore that same path to the monolith origin if it differs. Follow this order,
from lower to higher data exposure:

1. `GET /api/v1/categories`
2. `GET /api/v1/notifications`; `GET /api/v1/notifications/unread-count`
3. `GET /api/v1/dashboard/balance`; `GET /api/v1/dashboard/averages`;
   `GET /api/v1/dashboard/recent-activity`;
   `GET /api/v1/dashboard/budgets-health`
4. `GET /api/v1/wallets`; `GET /api/v1/wallets/{id}`;
   `GET /api/v1/wallets/{id}/info`; `GET /api/v1/wallets/{id}/expenses`;
   `GET /api/v1/wallets/{id}/incomes`; `GET /api/v1/wallets/{id}/members`
5. `GET /api/v1/transactions`;
   `GET /api/v1/wallets/{walletId}/transactions`
6. `GET /api/v1/budgets`; `GET /api/v1/budgets/{id}/detail`;
   `GET /api/v1/budgets/{id}/status`;
   `GET /api/v1/budgets/wallet/{walletId}`;
   `GET /api/v1/budgets/wallet/{walletId}/summary`

Before and after each change, the owner checks the public path and stage URL
over HTTPS. Example:

~~~powershell
Invoke-WebRequest -Method Get -Uri ($env:READ_API_BASE_URL + "/api/v1/categories") -Headers @{ Authorization = "Bearer $env:WEB_ACCESS_TOKEN" } -SkipHttpErrorCheck
Invoke-WebRequest -Method Get -Uri ($env:PUBLIC_API_BASE_URL + "/api/v1/categories") -Headers @{ Authorization = "Bearer $env:WEB_ACCESS_TOKEN" } -SkipHttpErrorCheck
~~~

To roll back one path, restore the saved monolith origin for that same
expression in the confirmed Cloudflare control, publish the rule, and repeat
the request against `PUBLIC_API_BASE_URL`. Do not roll back other paths if only
one failed. Save the previous configuration for each path before changing it.

**UNVERIFIED:** Public API hostname, monolith hostname, Cloudflare routing
mechanism, match precedence, production traffic weighting, active route per
path, and the tenant's rollback command. The repository has no evidence for a
Cloudflare mutation command or that any path is currently routed there.
