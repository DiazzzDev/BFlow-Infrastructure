# Contributing to BFlow Infrastructure

Thank you for helping keep BFlow's infrastructure clear, secure, and reviewable.

## Before you start

- Identify which stack owns the resource you want to change. The ECS MCP stack
  reads shared monolith resources; do not declare those resources in the MCP stack.
- Serverless stacks keep state separate from ECS.
- Review the stack examples and guides before changing configuration or templates.
- Never include credentials, secrets, production data, state files, or Terraform
  plans in a commit or pull request.

## Workflow

1. Create a branch and keep the change focused on one stack or a related
   documentation improvement.
2. If you change Terraform, run this from the repository root:

   ```bash
   bash scripts/validate-stacks.sh
   ```

   Local validation uses Terraform 1.17.3 and does not require AWS access.
3. If you change a diagram, update its source HTML and synchronize the static
   block with `node scripts/embed-monolith.mjs`. Check synchronization with
   `node scripts/embed-monolith.mjs --check`.
4. Open a pull request describing the scope, reason, validation results, and any
   operational impact. For infrastructure changes, include the plan summary
   and applicable rollback procedure.

The pipeline also checks security, local files, templates, artifacts, and the
DNS sync Lambda tests.

## Changes that affect AWS

A local plan with `-backend=false` only validates the configuration; it does not
represent the actual AWS state. To inspect remote state, follow the
[Terraform state guide](docs/migration/terraform-state.md) and confirm the AWS
account and backend before running commands. Production changes require an
operational review and an approved plan before applying.

## Pull requests

Include:

- What changed and why.
- The affected stack, resources, or documentation.
- Validation commands and their results.
- Risks, deployment sequence, and rollback steps when applicable.

By contributing, you agree that your contributions are distributed under the
[MIT License](LICENSE).
