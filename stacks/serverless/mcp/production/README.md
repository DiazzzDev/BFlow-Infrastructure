# bflow-mcp Lambda production stack

This stack owns the serverless MCP deployment in a separate S3 state key. It does not manage or migrate the ECS MCP stack's state.

## Initial ZIP

Build the artifact from the read-only `bflow-mcp` checkout at `origin/main`:

```sh
./mvnw -B clean verify
```

The ZIP is `target/bflow-mcp-0.0.1-SNAPSHOT-lambda.zip`. From this stack directory, pass this value as `lambda_zip_path`:

```text
../../../../../bflow-mcp/target/bflow-mcp-0.0.1-SNAPSHOT-lambda.zip
```

`lambda_zip_path` has no default, so a validation-only placeholder cannot be selected by plan or apply.

Terraform uploads this initial package to the stack's private, versioned S3 artifact bucket and creates the Lambda from that S3 object. This is required because the current ZIP is larger than Lambda's 50 MB direct-upload limit.

## Signing parameter

The parameter was checked with `ssm:DescribeParameters` and is absent. This stack creates it directly; it does not import or delete an existing parameter. The resource uses `SecureString`, `value_wo`, and the non-secret `value_wo_version` marker. Do not call `get-parameter` or use an SSM data source.

Provide `TF_VAR_proxy_signing_secret` from a protected environment. Configure `proxy_signing_secret_kms_key_arn` only if you intentionally use a customer-managed key.

`proxy_signing_secret` is both sensitive and ephemeral. Do not put it in a `.tfvars` file, a command-line `-var`, a plan file, or logs. Supply it again in the environment when applying a saved plan. Increment `proxy_signing_secret_version` when rotating a value managed by this stack; publish a new Lambda version afterward because SnapStart preserves the initialized application state.

## ACM custom domain

The first apply requests the DNS-validated ACM certificate and outputs `acm_dns_validation_records`. Add only the displayed ACM validation CNAME in the DNS provider, then set `acm_validation_record_fqdns` to that record's FQDN and run plan/apply again. This stack does not create an A, AAAA, or traffic CNAME record.

## GitHub Actions deployment

The existing `bflow-mcp/.github/workflows/deploy-lambda.yml` is used; this stack does not create a workflow. Its OIDC role accepts only `repo:DiazzzDev/bflow-mcp:ref:refs/heads/main`. Set the workflow variables `AWS_REGION=us-east-1`, `AWS_ROLE_ARN` to `github_actions_role_arn`, `LAMBDA_FUNCTION_NAME` to `lambda_function_name`, `LAMBDA_ALIAS=production`, and `LAMBDA_ARTIFACT_BUCKET` to `lambda_artifact_bucket_name`, then dispatch the workflow from `main`.

The current workflow uses `--zip-file` for direct Lambda upload. The initial ZIP exceeds that direct-upload limit, so future releases also need the existing workflow updated to upload the ZIP to the output `lambda_artifact_bucket_name` under `releases/` and call `update-function-code` with `--s3-bucket` and `--s3-key`. The OIDC role is scoped to that prefix. The bflow-mcp repo was kept read-only in this change.
