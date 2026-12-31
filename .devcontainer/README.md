# BFlow Infrastructure Dev Container

The container installs Node.js 22, Codex CLI, Terraform 1.17.3 and AWS CLI v2. It does not copy or mount AWS credentials, environment files or Terraform variable files into the image.

## Open the workspace

Open this repository in VS Code and run **Dev Containers: Reopen in Container**. The first creation installs Codex CLI and prints the installed tool versions. Docker Desktop or another Dev Containers-compatible engine must be running.

## Sign in

Start Codex from the container terminal with `codex` and complete its interactive sign-in.

For AWS IAM Identity Center, configure a profile and sign in from the container terminal:

```sh
aws configure sso --profile bflow
aws sso login --profile bflow
export AWS_PROFILE=bflow
export AWS_REGION=us-east-1
aws sts get-caller-identity
```

The AWS profile is stored under the container user's home directory, not in this repository. The AWS CLI and Terraform commands use that profile after login. Reauthenticate with `aws sso login --profile bflow` when the SSO session expires.

Codex and AWS authentication are separate. Never put credentials in `.env`, `terraform.tfvars`, the devcontainer image, or committed files.
