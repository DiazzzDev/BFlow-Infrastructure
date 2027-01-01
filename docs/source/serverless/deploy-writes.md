# Owner's runbook: writes, stage, and canary

This runbook has not been executed against AWS, Supabase, or Cloudflare. No
Terraform plan or apply was run, no remote role was created, and no public
routes were changed. Start in an isolated stage account and project.

## 1. Create the role and apply reviewed grants

In Supabase, create the `bflow_go_rw` database role with `LOGIN`. Set its
password directly in the approved secret manager; do not copy it into the
repository, Terraform, terminal output, or command history. From the
BFlow-Serverless repository root, run `docs/sql/bflow_go_rw.sql` as the stage
database administrator. The SQL revokes this role's previous grants in
`public` and grants the Go route matrix, maintenance and recurring permissions,
and minimum `SELECT, INSERT, UPDATE` on shared table `shedlock`, plus
`DELETE` on `recurring_transactions` for CRUD. It contains no DDL or sequence
permissions.

~~~powershell
$env:BFLOW_STAGE_ADMIN_URL = "<stage admin database URL loaded from the approved secret manager>"
psql $env:BFLOW_STAGE_ADMIN_URL -v ON_ERROR_STOP=1 -f docs/sql/bflow_go_rw.sql
psql $env:BFLOW_STAGE_ADMIN_URL -v ON_ERROR_STOP=1 -c "SELECT grantee, table_name, privilege_type FROM information_schema.role_table_grants WHERE grantee = 'bflow_go_rw' AND table_schema = 'public' ORDER BY table_name, privilege_type"
Remove-Item Env:BFLOW_STAGE_ADMIN_URL
~~~

Compare the query with `docs/sql/bflow_go_rw.sql`. Use the administrator
connection only to install and review grants. Lambdas connect as `bflow_go_rw`.
The repository does not contain the URL or password.

## 2. Create SSM parameters

Create each parameter as `SecureString` with the approved KMS key. Set each
database URL to use the stage `bflow_go_rw` user. Terraform and this runbook
contain names only:

| Lambda | SSM name |
|---|---|
| categories-write | `/bflow/serverless/write/categories/database-url` |
| budgets-write | `/bflow/serverless/write/budgets/database-url` |
| wallets-write | `/bflow/serverless/write/wallets/database-url` |
| incomes-write | `/bflow/serverless/write/incomes/database-url` |
| expenses-write | `/bflow/serverless/write/expenses/database-url` |
| transfers-write | `/bflow/serverless/write/transfers/database-url` |
| recurring-crud | `/bflow/serverless/write/recurring-crud/database-url` |
| maintenance | `/bflow/serverless/maintenance/database-url` |
| recurring | `/bflow/serverless/recurring/database-url` |
| expenses-write and recurring | `/bflow/serverless/notifications/ses-from-address` |

Check that all ten names exist; do not display their values:

~~~powershell
$parameterNames = @(
  "/bflow/serverless/write/categories/database-url",
  "/bflow/serverless/write/budgets/database-url",
  "/bflow/serverless/write/wallets/database-url",
  "/bflow/serverless/write/incomes/database-url",
  "/bflow/serverless/write/expenses/database-url",
  "/bflow/serverless/write/transfers/database-url",
  "/bflow/serverless/write/recurring-crud/database-url",
  "/bflow/serverless/maintenance/database-url",
  "/bflow/serverless/recurring/database-url",
  "/bflow/serverless/notifications/ses-from-address"
)
foreach ($name in $parameterNames) {
  aws ssm describe-parameters --parameter-filters "Key=Name,Option=Equals,Values=$name" --query "Parameters[].Name" --output text
}
~~~

## 3. Package and apply to stage

BFlow-Infrastructure builds the write, maintenance, and recurring packages from
the Serverless repository's `main` branch. Run `deploy-serverless.yml` in the
central repository with `target=staging` and a change identifier. The plan
covers the entire root, including reads and `subscription-webhooks`; review all
routes and resources before approving apply.

The workflow reads `TF_VARS_HCL` from BFlow-Infrastructure plan environments
and uses the remote backend `bflow-serverless/<target>.tfstate`. Do not create
`terraform.tfvars` or local state in the Serverless repository. Keep the
`read` stage; new routes are added to the same HTTP API and stage.

The workflow summary publishes the non-sensitive outputs needed for the
canary, including `read_api_base_url` and Lambda names.

API Gateway write limits are proposals: 5 requests per second and burst 10 per
route. Measure them during the canary before accepting them. The eight write
Lambdas use separate IAM roles; each role can read only its own SSM parameter
and write logs to its own group. No reserved concurrency limit is configured.

`bflow-maintenance` deletes only idempotency keys whose `expires_at` is earlier
than the current cutoff, matching the monolith. Its four-hour schedule is
created as `DISABLED`; do not enable it before final cutover.

The schedules for `bflow-flag-overdue-subscriptions`,
`bflow-send-renewal-reminders`, and
`bflow-reconcile-pending-subscriptions` are declared `DISABLED`. The
`bflow-subscription-reminders` consumer is limited to five concurrent
executions. Do not enable EventBridge until approved cutover and after the
monolith's equivalent scheduler has stopped.

`bflow-recurring` creates due transactions and advances each row under a lock.
Its five-minute schedule is also created as `DISABLED`. Do not enable it while
ECS runs `RecurringScheduler`. Both processes use the row lock to exclude one
another, but the ECS scheduler also holds a ShedLock that does not coordinate
with the AWS schedule. The final cutover runbook must first disable the ECS
scheduler and confirm that no executions remain in progress.

## 4. Test the authorizer and canary

The HTTP API shares the existing Cognito authorizer. Before routing traffic,
obtain a temporary stage access token for each client and check locally that
each JWT has `token_use=access` and the expected `client_id`. Follow
`Test-ReadClient` in the [read deployment runbook](deploy-reads.md), using the
base URL from the workflow and an authenticated GET. Do not print or store
tokens.

Create a stage-only test user and canary data. First send the request directly
to the stage URL and verify status, body, and affected rows. Then route only
that public path to Go and repeat the same request through the public hostname.
Leave other paths on the monolith. Record the previous origin for each path
and validate the public request before promoting the next one.

Write routing order, starting with categories and budgets:

1. `POST /api/v1/categories`.
2. `POST /api/v1/budgets`, `PATCH /api/v1/budgets/{id}`,
   `DELETE /api/v1/budgets/{id}`.
3. Wallets: `POST /api/v1/wallets`, `PATCH /api/v1/wallets/{id}`,
   `PUT /api/v1/wallets/{id}/opening-balance`,
   `PUT /api/v1/wallets/{id}/default`, `DELETE /api/v1/wallets/{id}`,
   `DELETE /api/v1/wallets/{walletId}/members/{memberId}`, and
   `DELETE /api/v1/wallets/{walletId}/members/me`.
4. Incomes: `POST /api/v1/incomes`, `POST /api/v1/incomes/quick`,
   `PUT /api/v1/incomes/{id}`, `DELETE /api/v1/incomes/{id}`.
5. Expenses: `POST /api/v1/expenses`, `POST /api/v1/expenses/quick`,
   `PUT /api/v1/expenses/{id}`, `DELETE /api/v1/expenses/{id}`.
6. Transfers: only `POST /api/v1/tranfers`, preserving the monolith's
   misspelling.
7. Recurring CRUD: `GET /api/v1/recurring`,
   `GET /api/v1/recurring/{id}`, `GET /api/v1/recurring/wallet/{walletId}`,
   `POST /api/v1/recurring`, `PUT /api/v1/recurring/{id}`,
   `DELETE /api/v1/recurring/{id}`, and the three
   `PATCH /api/v1/recurring/{id}/{activate|deactivate|end-date}` routes.
   This package does not create transactions; the worker remains separate and
   its schedule is `DISABLED`.

Categories supports POST only. Do not add PUT, PATCH, or DELETE. Do not route
`/api/v1/transfers`.

## 5. Roll back one route

If a route fails, restore the saved monolith origin for that same expression
in Cloudflare, publish the change, and repeat the public request with the
temporary token. Leave other routes in their current state. If all traffic
must return, roll back in this order: recurring-crud, transfers, expenses,
incomes, wallets, budgets, categories. Confirm the monolith's status and
response body before continuing.

## UNVERIFIED

- Stage AWS account and profile, account name, User Pool, client IDs, real SSM
  parameters, KMS keys, ZIP artifacts, and plan/apply.
- Stage Supabase project, remote role creation, password, effective grants,
  and pooler compatibility with the connection limit.
- Public and monolith hostnames, Cloudflare mechanism, rule precedence,
  canary support, route IDs, active origin, and exact command to change or
  restore a route. This checkout has no Worker, zone ID, or Cloudflare
  configuration; do not invent values or change a route before identifying
  the active rule.
- Real authorizer tests with web/mobile clients, acceptance of the
  `Idempotency-Key` header, canary behavior, and stage write results.
