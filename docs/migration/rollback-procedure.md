# Rollback procedure

This procedure covers Terraform state extraction and returning traffic to ECS
if a future Serverless migration fails. State extraction alone does not change
AWS resources or traffic routes.

## Before migrating state

1. Confirm the AWS account and region with the operator.
2. Verify that the dedicated state bucket has versioning, encryption, and
   public access blocked.
3. Back up the current state to a protected local file. The ECS state files are
   currently local, so copy them before initializing the S3 backend:

   ```bash
   cp stacks/ecs/production/terraform.tfstate ecs-monolith-before-migration.tfstate
   cp stacks/ecs/mcp/production/terraform.tfstate ecs-mcp-before-migration.tfstate
   ```

   If a stack already uses S3, back it up with `terraform state pull` instead of
   copying a local state file. Do not commit backups to Git.

4. Confirm that each stack has its own S3 key and the correct `backend.hcl`.
5. Run `terraform init -migrate-state` in the new stack. Do not run
   `terraform apply` during migration.
6. Compare the number of addresses from `terraform state list` before and after.
   Run `terraform plan` for the monolith; the expected result is `No changes`.

## Revert the state location

If `init -migrate-state` fails before completing, stop and keep both original
state files. The command copies state; do not delete the local source files.

If you want to return to the original repositories after migration:

1. Freeze applies and save a copy of the current remote state:

   ```bash
   terraform -chdir=stacks/ecs/production state pull > ecs-monolith-rollback.tfstate
   terraform -chdir=stacks/ecs/mcp/production state pull > ecs-mcp-rollback.tfstate
   ```

2. Switch to the original Terraform directory in the corresponding repository,
   which still has its configuration and local state. Copy the latest backup
   there and push it to the local backend after checking the account, stack, and
   backup:

   ```bash
   cd ../BFlow-Backend/infra/terraform
   terraform state push -force ./ecs-monolith-rollback.tfstate
   cd ../../../bflow-mcp/infra/terraform
   terraform state push -force ./ecs-mcp-rollback.tfstate
   ```

3. Run `terraform state list` and `terraform plan` from the original
   repository. Continue only if the plan matches the environment. Keep the S3
   backend and its versions until the rollback is confirmed.

Do not run applies against both locations. There must be one active backend per
stack.

## Roll back a future Serverless route

The Serverless stack is separate from ECS, and its state does not manage
monolith resources. If a future activation fails:

1. Stop the Serverless deployment or route change and keep ECS active.
2. Restore the previous DNS/API target and redeploy the last stable ECS image
   through the monolith deployment workflow.
3. Verify ECS health, sign-in, and critical routes before closing the incident.
4. Keep Serverless state for investigation. Do not use `destroy` as a traffic
   rollback; review any destroy plan separately.

Terraform state changes do not require resource recreation, and a traffic
rollback must not modify ECS state.
