# CI/CD inputs and AWS permissions

This file describes the access required by the workflows in this repository.
It is a policy specification, not evidence that AWS roles are configured. The
AWS roles, their OIDC trust policies, and the production GitHub approvals have
not been verified against an AWS account.

## GitHub Environments

Create `staging-plan`, `staging`, `production-plan`, and `production`. Set these
environment variables in all four environments: `AWS_ACCOUNT_ID` (12 digits),
`AWS_REGION`, `TF_STATE_BUCKET`, and `TF_STATE_READY=true`. Set
`AWS_PLAN_ROLE_ARN` in the two `*-plan` environments and `AWS_APPLY_ROLE_ARN` in
the two apply environments. Plan environments also need the `TF_VARS_HCL`
secret. The plan preflight checks all required Terraform variables and sample
placeholders without printing their values. The apply preflight independently
checks its state handoff, role, account, and backend variables.

The plan role checks runtime references with `ssm:DescribeParameters` and
`secretsmanager:DescribeSecret`. It does not call `GetParameter` or
`GetSecretValue`; the preflight checks the SSM parameter type and Gmail OAuth
secret metadata without reading their values. Terraform then validates the
configuration and provider read permissions during `terraform plan`.

`database-migrations.yml` has a separate contract: environment variable
`MONOLITH_FLYWAY_DISABLED=true` and secrets `FLYWAY_URL`, `FLYWAY_USER`, and
`FLYWAY_PASSWORD`. Its preflight already requires TLS, rejects the Lambda
runtime database roles, and refuses transaction-pooler port 6543. Migration
credentials are not needed by Go, Terraform, or Semgrep CI. `SONAR_TOKEN` is
optional today; when absent, the workflow reports that Sonar was skipped.

## Monolith configuration handoff

`BFlow-Backend/src/main/resources/application.yml` has required settings that
are not GitHub Actions inputs: `COGNITO_ISSUER_URI`, `LOGO_URL`,
`AWS_REGION`, `AWS_SES_FROM_EMAIL`, `S3_BUCKET`, receipt OCR request/results
queue URLs, the OCR results topic ARN, `TEXTRACT_SNS_ROLE_ARN`,
`COGNITO_USER_POOL_ID`, `WOMPI_CLIENT_ID`, and `WOMPI_CLIENT_SECRET`. Keep the
monolith values in its own runtime secret/configuration store.

The datasource placeholders have local defaults, so Spring can start without
production values unless the release process checks them separately. Production
must override `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD`, and
set `DB_SSL_MODE` to require TLS. The default `COGNITO_WEB_CLIENT_ID` and local
URLs are also not a production validation. Gmail credentials and Polar tokens
default to empty; those integrations need their real runtime secrets before
enabling the related behavior.

Before a cutover, the owner must reconcile the Cognito pool and audiences, email
sender/logo, storage and OCR resources, database endpoint/TLS/credentials, and
payment-provider settings with the serverless environment. The serverless
deploy validates the references it owns; it does not read the monolith's
runtime secret store.

The serverless Terraform inputs map to existing or explicitly managed runtime
references: Cognito pool/client IDs, the private receipt bucket, SES identity,
email URLs, SSM parameter names for database/Polar/SES settings, and the
existing Gmail OAuth secret ARN. Database passwords and provider tokens belong
in SSM SecureString or Secrets Manager, never in `TF_VARS_HCL`. The serverless
stack uses Polar; it does not consume Wompi credentials.

## OIDC trust

Use separate plan and apply roles for each environment. Trust the GitHub OIDC
provider `token.actions.githubusercontent.com`, audience `sts.amazonaws.com`,
and an exact subject such as
`repo:DiazzzDev/BFlow-Infrastructure:environment:staging-plan`,
`repo:DiazzzDev/BFlow-Infrastructure:environment:production-plan`,
`repo:DiazzzDev/BFlow-Infrastructure:environment:staging`, or
`repo:DiazzzDev/BFlow-Infrastructure:environment:production`. Do not trust a
repository-wide wildcard subject. The deploy job
requests only `contents: read` and `id-token: write`; CI jobs do not receive
AWS credentials.

## Plan role actions

Scope S3 state access to the state bucket and `bflow-serverless/*` keys. The
plan role needs `s3:ListBucket` (restricted by `s3:prefix`), `s3:GetObject` for
the state objects, and `s3:GetObject`, `s3:PutObject`, and `s3:DeleteObject`
for the `.tflock` lock objects. Terraform's S3 lock file is written even by a
plan.

Scope provider reads to the BFlow resources where AWS supports resource-level
permissions. The current Terraform inventory needs these read actions:

| Service | Read actions |
| --- | --- |
| IAM | `iam:GetRole`, `iam:GetRolePolicy`, `iam:ListRolePolicies`, `iam:ListRoleTags` |
| Lambda | `lambda:GetFunction`, `lambda:GetFunctionConfiguration`, `lambda:GetPolicy`, `lambda:GetEventSourceMapping`, `lambda:ListVersionsByFunction`, `lambda:ListTags`, `lambda:ListEventSourceMappings` |
| CloudWatch Logs / alarms | `logs:DescribeLogGroups`, `logs:ListTagsForResource`, `cloudwatch:DescribeAlarms`, `cloudwatch:ListTagsForResource` |
| API Gateway | `apigateway:GET` |
| SQS | `sqs:GetQueueAttributes`, `sqs:GetQueueUrl`, `sqs:ListQueueTags`, `sqs:ListQueues` |
| SNS | `sns:GetTopicAttributes`, `sns:GetSubscriptionAttributes`, `sns:ListSubscriptionsByTopic`, `sns:ListTagsForResource` |
| KMS | `kms:DescribeKey`, `kms:GetKeyPolicy`, `kms:ListAliases`, `kms:ListResourceTags` |
| EventBridge Scheduler | `scheduler:GetSchedule`, `scheduler:ListTagsForResource` |
| S3 / runtime references | `s3:GetBucketCORS`, `s3:GetBucketLocation`, `ssm:DescribeParameters`, `secretsmanager:DescribeSecret` |

AWS list/describe APIs that do not support resource ARNs require `Resource: "*"`;
keep that exception limited to those read actions. `sts:GetCallerIdentity` is
used after role assumption and does not need an allow statement.

## Apply role actions

The apply role needs the plan read actions plus the following mutations for
the resources declared in `stacks/serverless/production/`. Keep resource ARNs scoped to the
environment, resource prefixes, or the existing receipt bucket. `List*`
actions that do not support resource ARNs require `Resource: "*"`; do not use
that wildcard for resource-level writes.

| Service | Apply actions to scope |
| --- | --- |
| IAM | `iam:CreateRole`, `iam:DeleteRole`, `iam:PutRolePolicy`, `iam:DeleteRolePolicy`, `iam:UpdateAssumeRolePolicy`, `iam:TagRole`, `iam:UntagRole`, `iam:PassRole` |
| Lambda | `lambda:CreateFunction`, `lambda:UpdateFunctionCode`, `lambda:UpdateFunctionConfiguration`, `lambda:DeleteFunction`, `lambda:AddPermission`, `lambda:RemovePermission`, `lambda:CreateEventSourceMapping`, `lambda:UpdateEventSourceMapping`, `lambda:DeleteEventSourceMapping`, `lambda:TagResource`, `lambda:UntagResource` |
| CloudWatch Logs | `logs:CreateLogGroup`, `logs:DeleteLogGroup`, `logs:PutRetentionPolicy`, `logs:DeleteRetentionPolicy`, `logs:TagResource`, `logs:UntagResource` |
| CloudWatch alarms | `cloudwatch:PutMetricAlarm`, `cloudwatch:DeleteAlarms`, `cloudwatch:TagResource`, `cloudwatch:UntagResource` |
| API Gateway v2 | `apigateway:POST`, `apigateway:PUT`, `apigateway:PATCH`, `apigateway:DELETE` |
| SQS | `sqs:CreateQueue`, `sqs:DeleteQueue`, `sqs:SetQueueAttributes`, `sqs:TagQueue`, `sqs:UntagQueue` |
| SNS | `sns:CreateTopic`, `sns:DeleteTopic`, `sns:SetTopicAttributes`, `sns:Subscribe`, `sns:Unsubscribe`, `sns:SetSubscriptionAttributes`, `sns:TagResource`, `sns:UntagResource` |
| KMS | `kms:CreateKey`, `kms:PutKeyPolicy`, `kms:CreateAlias`, `kms:UpdateAlias`, `kms:DeleteAlias`, `kms:ScheduleKeyDeletion`, `kms:CancelKeyDeletion`, `kms:TagResource`, `kms:UntagResource` |
| EventBridge Scheduler | `scheduler:CreateSchedule`, `scheduler:UpdateSchedule`, `scheduler:DeleteSchedule`, `scheduler:TagResource`, `scheduler:UntagResource` |
| S3 CORS | `s3:PutBucketCORS`, `s3:DeleteBucketCORS` on the specific existing receipt bucket |

Retain the plan role's required read actions in the apply role. Scope
`iam:PassRole` to the declared `bflow-*` execution roles and constrain
`iam:PassedToService` to `lambda.amazonaws.com`, `scheduler.amazonaws.com`,
and `textract.amazonaws.com`. Keep state access on the same
environment-specific key. Do not attach `AdministratorAccess` or allow one
environment's role to write another environment's state.

This action list is a static inventory for the owner to check against the
actual policies. It is not proof that these are the final minimum permissions:
provider behavior and the role's effective policies have not been tested in
AWS. A staging plan must pass with the read role, and a reviewed staging apply
must pass with the apply role before production can be considered. Production
remains blocked on the owner's environment approval and verified state
handoff; CI success alone is not production readiness. The Lambda authorization
reference treats `GetEventSourceMapping` and `ListEventSourceMappings` as
separate actions. CloudWatch Logs exposes resource tag APIs and legacy
log-group-specific tag APIs; the AWS provider locked here uses the resource
tag API family for log-group state. Confirm effective permissions with a stage
plan before treating this static list as complete. See the [Lambda IAM action
reference](https://docs.aws.amazon.com/service-authorization/latest/reference/list_lambda.html)
and [CloudWatch Logs IAM action
reference](https://docs.aws.amazon.com/service-authorization/latest/reference/list_logs.html).
The locked AWS provider `6.75.0` uses `ListTagsForResource`, `TagResource`, and
`UntagResource` for CloudWatch Logs tags; see its [versioned tag adapter](https://github.com/hashicorp/terraform-provider-aws/blob/v6.75.0/internal/service/logs/tags_gen.go).
