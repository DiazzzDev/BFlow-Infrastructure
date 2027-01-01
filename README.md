# BFlow Infrastructure

[![Terraform](https://img.shields.io/badge/Terraform-1.17.3-7B42BC?logo=terraform)](https://developer.hashicorp.com/terraform)
[![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

BFlow's central infrastructure repository brings together Terraform stacks,
deployment templates, and architecture diagrams. Application code remains in
its source repositories.

## Getting started

1. Open the project in the devcontainer or install Terraform 1.17.3, Bash, and Python 3.
2. Choose the stack you want to change:

   | Stack | Scope |
   | --- | --- |
   | [`stacks/ecs/production`](stacks/ecs/production) | BFlow monolith running on ECS. |
   | [`stacks/ecs/mcp/production`](stacks/ecs/mcp/production) | MCP running on ECS; reads shared monolith resources. |
   | [`stacks/serverless/production`](stacks/serverless/production) | Experimental Serverless infrastructure with independent state. |
   | [`stacks/serverless/mcp/production`](stacks/serverless/mcp/production) | MCP on Lambda, isolated from the ECS MCP stack. |

3. Validate the stacks locally:

   ```bash
   bash scripts/validate-stacks.sh
   ```

   This validation does not use AWS credentials or initialize remote backends.
4. Open a pull request describing the affected stack, the reason for the change,
   and the validation results. For changes that affect AWS, document the plan
   and rollback procedure.

## Changes to AWS

GitHub Actions runs [`infrastructure-validation.yml`](.github/workflows/infrastructure-validation.yml)
for Terraform formatting, validation, and infrastructure security scans across
the central stacks. The manual [`deploy-serverless.yml`](.github/workflows/deploy-serverless.yml)
workflow owns Serverless plan/apply. The monolith and MCP ECS states are still
migrating; follow the state guide and do not apply those stacks until their
state handoffs and no-change plans are complete.

Production stacks use remote S3 state with a unique key. Before initializing or
migrating state, configure the backend and verify the AWS account. The
[remote state guide](docs/migration/terraform-state.md) lists the steps and
keys for each stack. Planning against AWS requires an authenticated session.
Do not run `apply` during a state migration.

Do not commit credentials, local `.env` values, `terraform.tfvars`, state files,
plans, or generated ZIP files. Use sanitized `.example` files and rotate
any secret that has been exposed.

## Documentation

- [State location and migration](docs/migration/terraform-state.md) · [Rollback](docs/migration/rollback-procedure.md)
- [Architecture diagrams](docs/architecture/README.md)
- Serverless rollout: [stage configuration](docs/source/serverless/stage-configuration.md),
  [read canary](docs/source/serverless/deploy-reads.md), and
  [write canary](docs/source/serverless/deploy-writes.md).

The diagram site is in [`website/`](website/). The source HTML for the monolith
diagram is `website/assets/monolith-diagram.html`. After editing it, run
`node scripts/embed-monolith.mjs` to update the static block in
`website/index.html`. Run `node scripts/embed-monolith.mjs --check` to verify that
the files are synchronized.
