# Serverless infrastructure lifecycle

Infrastructure source, validation, and Terraform plan/apply live in
BFlow-Infrastructure. The Serverless application repository owns Go source,
unit/integration checks, and Lambda package creation.

## Validation and deployment

- `infrastructure-validation.yml` formats and validates the central Terraform
  stacks, scans the infrastructure repository, and checks Serverless code
  contracts against the central stack.
- The Serverless repository's `ci.yml` runs application checks and builds
  Linux ARM64 Lambda packages without Terraform.
- `deploy-serverless.yml` runs manually from the `main` branch of
  [BFlow-Infrastructure](https://github.com/DiazzzDev/BFlow-Infrastructure).
  It calls the Serverless application CI, builds packages from the app repo's
  `main`, creates a saved Terraform plan, then applies that exact plan behind
  the selected GitHub Environment approval.

Run a stage deployment with:

```bash
gh workflow run deploy-serverless.yml \
  --repo DiazzzDev/BFlow-Infrastructure \
  --ref main \
  -f target=staging \
  -f change=<release-or-change-id>
```

Use `target=production` for production after reviewing the stage result. The
workflow does not apply from pull requests or pushes.

## GitHub configuration

Create the `staging-plan`, `staging`, `production-plan`, and `production`
Environments in BFlow-Infrastructure. Set `AWS_ACCOUNT_ID`, `AWS_REGION`,
`TF_STATE_BUCKET`, and `TF_STATE_READY=true` in all four. Set
`AWS_PLAN_ROLE_ARN` in the two `*-plan` environments and
`AWS_APPLY_ROLE_ARN` in the two apply environments. Set the `TF_VARS_HCL`
secret in the plan environments only.

Copy the existing values from the Serverless repository's environments into
BFlow-Infrastructure through GitHub settings. Do not copy secret values into
this repository. Configure production reviewers and restrict the environments
to `main`.

The app source repository is
`DiazzzDev/BFlow-Financial-Engine-Serverless`. If it is private, configure
`SERVERLESS_REPOSITORY_READ_TOKEN` in BFlow-Infrastructure with read access to
that repository; public repositories need no extra token.

The plan and apply roles must trust GitHub OIDC for the BFlow-Infrastructure
repository and the matching environment subject. See
[`pipeline-iam.md`](pipeline-iam.md) for the exact subjects and least-privilege
policy scope. The old Serverless-repository subjects will not authorize the
central workflow.

## State and safeguards

The workflow retains the existing S3 state keys:

- `bflow-serverless/staging.tfstate`
- `bflow-serverless/production.tfstate`

It requires `TF_STATE_READY=true`, verifies the AWS account after assuming each
role, checks required Terraform inputs without printing their values, verifies
SSM and Secrets Manager metadata without reading secret values, and applies the
saved plan after the environment approval. Do not set `TF_STATE_READY=true`
until the remote state and a reviewed no-op plan are confirmed.

Database migrations remain in the Serverless application repository and must
run before deploying code that depends on an expanded schema. Keep the current
expand/contract order and backward compatibility during rollback.
