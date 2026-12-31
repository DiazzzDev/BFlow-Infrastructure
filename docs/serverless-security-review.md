# Serverless security review

## API Gateway routes and public contracts

The main HTTP API keeps its existing route keys and authorizer behavior. Requests continue to use the current cookie-or-bearer authorizer on routes marked `CUSTOM`; this change does not rename, remove, or add application routes.

The following routes intentionally remain public at API Gateway:

- `GET /api/v1/legal/{documentType}` and the generated `/api/v2/` equivalent serve public legal documents.
- `POST /api/v1/auth/session/restore`, `POST /api/v1/auth/session/logout`, and their `/api/v2/` equivalents operate on the existing session cookie.
- `GET /api/v1/plans`, `GET /api/v1/plans/{id}`, and their `/api/v2/` equivalents publish the plan catalog.
- `GET /api/v1/integrations/gmail/callback` and its `/api/v2/` equivalent complete the existing Gmail OAuth callback.
- `GET /api/v1/users/{userId}/picture` and its `/api/v2/` equivalent are public only when `enable_account_lifecycle_routes` is enabled.
- The subscription provider webhook uses a public Lambda Function URL because the payment provider calls it; the handler validates the provider signature.
- MCP uses the API Gateway `$default` route for OAuth discovery, callbacks, and MCP protocol requests. The application validates Cognito/OAuth tokens and the signed proxy request; API Gateway authorization would break those existing flows.

All other declared main API routes remain protected by the existing authorizer. The main API already sends stage access logs to CloudWatch; its access-log group now retains 365 days. MCP receives an access-log group with the same request ID, route, status, integration status, and latency fields and 365-day retention.

Runtime IAM policies continue to scope SSM reads, S3 prefixes, queues, SES identities, and application resources to their configured ARNs. MCP also places a permissions boundary on its Lambda role to cap the AWS managed basic logging policy to that function's log group and the single SecureString parameter it reads. The remaining resource wildcards are limited to KMS decrypts guarded by `kms:ViaService` plus the exact SSM parameter encryption context, Textract operations without resource-level IAM support, Rekognition's built-in moderation API, and the account-root KMS key-administration statement.

## Scheduled work failures

All ten existing EventBridge Scheduler resources retain their current expressions, disabled states, inputs, and two retry attempts. They now send failed target deliveries to the encrypted `bflow-serverless-scheduler-failures` queue. The four scheduled Lambda functions also send exhausted asynchronous execution failures to that queue after two attempts. Scheduler invocation errors and Lambda execution errors have different event formats; operators should inspect the failure source before replaying a message. A DLQ message is not replayed automatically.

## Proposed Lambda reserved concurrency — not applied

These are initial proposals only. They are intentionally absent from Terraform configuration and the plan. Review them against Lambda `ConcurrentExecutions`/`Throttles`, API route traffic, queue backlog, and the database connection budget before approving any limit.

| Function group | Proposed reserved concurrency |
| --- | ---: |
| `authz` | **PROPUESTO: 10** |
| `public_api` (each of legal/contact/auth) | **PROPUESTO: 5 each** |
| `read_api` (each of 11 domains) | **PROPUESTO: 2 each** |
| `write_api` (each of 9 domains) | **PROPUESTO: 2 each** |
| `subscription_webhooks` | **PROPUESTO: 5** |
| `receipt_ocr` request/result workers | **PROPUESTO: 2 each** |
| `maintenance` | **PROPUESTO: 1** (already configured) |
| `recurring` | **PROPUESTO: 1** |
| `gmail_jobs` | **PROPUESTO: 1** (already configured) |
| `gmail_auto_sync` | **PROPUESTO: 5** (already configured) |
| `gmail_import` | **PROPUESTO: 2** |
| `subscription_jobs` | **PROPUESTO: 1** (already configured) |
| `subscription_reminders` | **PROPUESTO: 5** (already configured) |
| MCP Lambda | **PROPUESTO: 5** |

For the database-backed read and write groups, two concurrent invocations per function with the configured one-connection pool cap the theoretical application-side pool at 40 connections. Confirm headroom for ECS and administrative clients before approval.

## ECS-only proposals

No `stacks/ecs/production` Terraform files were changed or planned. The local tree already contains uncommitted changes there; they are listed in the task report and remain outside these commits.

- ECR scan-on-push and immutable image tags are already present in the current local ECS configuration; keep them and verify the plan when the ECS work is reviewed.
- Replace the default security group's broad rules with no ingress and only the required egress, after confirming no workload depends on that default group.
- Removing `aws_db_instance.postgres` is destructive if `db_provider = "rds"` in the active state. The requested ECS restriction prohibits that change because its plan would destroy RDS. Before any removal, confirm the database has been migrated, take and verify a final snapshot, update the application secret/configuration, and obtain explicit approval for a plan showing the intended RDS destruction.

## Findings left for cost/architecture review

- The shared receipt-storage bucket is external to these Terraform stacks. Apply the public-access block and TLS deny policy at its owning stack after checking existing bucket policy ownership and upload/download clients.
- Most Lambda application log groups retain seven days. Extending every group to 365 days and adding customer-managed KMS keys changes recurring cost; review retention and audit needs by log group before changing them.
- The MCP artifact bucket remains SSE-S3 encrypted. Use a customer-managed KMS key only if package confidentiality or key-separation requirements justify the added key policy and cost.
- Lambda X-Ray tracing and code signing remain separate rollout decisions; code signing requires a signed-artifact publishing path, and tracing adds runtime permissions and service cost.
