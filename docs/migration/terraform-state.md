# Remote backend and state migration

Each production stack uses an S3 backend and a unique state key. Never share a
key between stacks: Terraform could confuse resources and modify the wrong state.

Centralizing the configuration does not change AWS resources or Terraform
addresses. State is moved so each stack can be managed from this repository.

| Stack | S3 key | Status |
| --- | --- | --- |
| `stacks/ecs/production` | `bflow/ecs/monolith/production/terraform.tfstate` | Migrating from local state. |
| `stacks/ecs/mcp/production` | `bflow/ecs/mcp/production/terraform.tfstate` | Migrating from local state. |
| `stacks/serverless/production` | `bflow-serverless/production.tfstate` | Keep the existing remote key. |
| `stacks/serverless/mcp/production` | `bflow-serverless/mcp/production.tfstate` | Independent key declared by the stack. |

## Prepare the backend

The bucket must be dedicated to Terraform state, versioned, encrypted, and
blocked from public access. You need an authenticated AWS session and permission
to read and write state. The backend uses the operator's AWS profile; do not
store credentials in Terraform.

In each stack, copy `backend.hcl.example` to `backend.hcl` and replace the example
bucket with the existing bucket. Do not commit `backend.hcl`. The keys and region
are already set in the examples.

In PowerShell, select the authenticated profile before running Terraform:

```powershell
$env:AWS_PROFILE = "YOUR_AWS_PROFILE"
```

The devcontainer and CI use Terraform 1.17.3. The ECS stacks use `use_lockfile`,
available starting with Terraform 1.10.

## Migrate the ECS states

The monolith and MCP local state files were copied into their new directories
as Git-ignored files. The originals remain intact in their source repositories.
Confirm the AWS account, bucket, and key before migrating each stack.

From the repository root, initialize each backend and migrate its state:

```powershell
terraform -chdir=stacks/ecs/production init -migrate-state -backend-config=backend.hcl
terraform -chdir=stacks/ecs/mcp/production init -migrate-state -backend-config=backend.hcl
```

After each migration, compare `terraform state list` with the source state and
run `terraform plan`:

```powershell
terraform -chdir=stacks/ecs/production state list
terraform -chdir=stacks/ecs/production plan
terraform -chdir=stacks/ecs/mcp/production state list
terraform -chdir=stacks/ecs/mcp/production plan
```

The plan must reflect the current environment without unintended changes. The
expected monolith result is `No changes`. **Do not run `apply` during state
migration.** If unexpected differences appear, stop and review the configuration
and IDs before continuing.

## Serverless states

The existing Serverless stack keeps the key
`bflow-serverless/production.tfstate`. Do not replace it with a new key or import
its resources as part of the ECS migration. Serverless MCP has its own key and
does not share state with ECS MCP. Before initializing a backend for the first
time, confirm whether that stack already has state.

## Local configuration and secrets

Start from the sanitized `terraform.tfvars.example` and `.env.example` files.
Local `.env` values, `terraform.tfvars`, `*.auto.tfvars`, state files, plans,
and generated artifacts are ignored by Git; keep the local configuration next
to its stack or template. Commit only examples without credentials.

If a secret is exposed, rotate the affected credential first. Deleting it in a
new commit does not remove it from Git history; follow the project's incident
response process before publishing again.

## Rollback

To restore the previous state location or roll back a future traffic migration,
follow the [rollback procedure](rollback-procedure.md). Do not run applies
against both locations. Each stack must have only one active backend.
