# BFlow AWS architecture

The [interactive diagram](index.html) separates the application services, the
receipt OCR flow, and the release/DNS update process. Its HTML includes the
required SVGs and official icons, plus accessible tooltips and theme behavior. It
opens without external dependencies. Source icons are kept in `icons/`.

The inventory was checked against `.github/workflows/deploy.yml` to explain
deployment paths and distinguish resources created by the workflow from those
managed by Terraform. Diagram tooltips describe each service, the `.tf` files
that define it, and its connections.

The source SVGs are from [AWS Architecture Icons](https://aws.amazon.com/architecture/icons/)
(Q3 2026 package); copies used by the site are kept in `icons/` and embedded
in the HTML. The [GitHub](https://brand.github.com/foundations/logo) and
[Cloudflare](https://www.cloudflare.com/logo/) logos used in the flow are also
kept in `icons/` and embedded in the HTML.

## Receipt OCR flow

1. The ECS API stores the original file in the private S3 bucket and records the request.
2. The application sends the receipt ID to the encrypted SQS request queue.
3. The ECS worker resolves the object key and calls Textract's asynchronous
   `AnalyzeExpense` API with the S3 object.
4. Textract publishes completion to SNS; the subscription delivers the
   notification to the SQS results queue.
5. The ECS worker calls `GetExpenseAnalysis`, maps the extracted fields, and
   updates the receipt status so the user can review the suggestion.

Terraform creates S3, the queues and SNS topic, and the role that allows
Textract to publish. **Textract is an integration with an AWS-managed API, not a
resource provisioned by this Terraform configuration.** DLQs receive messages
that exceed the retry limit.

## DNS synchronization and cost

The `bflow-studio.com` domain was purchased through Cloudflare, which offers
free DNS record management. The optional sync updates the ECS task's public IP
directly and avoids the cost of maintaining an Application Load Balancer (ALB).
An A record must already exist in Cloudflare; Lambda only updates its content.

The Lambda queries ECS to find the newest RUNNING task and calls the EC2
`DescribeNetworkInterfaces` API to get the public IP of its ENI. **No EC2
instance runs for this process**; EC2 is used only as a control-plane API. This
sync is optional and disabled by default.

## Service responsibilities

| Service / resource | Responsibility in BFlow | IaC / condition |
| --- | --- | --- |
| Amazon VPC | Main `10.0.0.0/16` network with DNS enabled. | `network.tf` · `aws_vpc.main` |
| Internet Gateway | Public Internet route for public subnets. | `network.tf` · `aws_internet_gateway.main` and public route table |
| Public subnets (2 AZs) | Automatically assign public IPs and associate with the public route table. | `network.tf` · `aws_subnet.public` (count 2) |
| Private subnets (2 AZs) | Private subnets and route tables with no default Internet route. | `network.tf` · `aws_subnet.private`, `aws_route_table.private` (count 2) |
| ECS/RDS security groups | Configurable ECS ingress rules; RDS accepts PostgreSQL from the ECS security group. | `network.tf` · ECS always; RDS only when `db_provider=rds` |
| Amazon ECS cluster | Groups backend tasks; Container Insights is disabled. | `storage-and-compute.tf` · `aws_ecs_cluster.main` |
| ECS Fargate service/task | Runs the API in both public subnets; the workflow registers the task definition and creates or updates the service. | `.github/workflows/deploy.yml` · not declared as a Terraform resource |
| Amazon ECR | Private, immutable repository for backend images; scans on push. | `storage-and-compute.tf` · `aws_ecr_repository.backend`; lifecycle policy is optional |
| Amazon S3 | Application files; blocks public access, encrypts with AES-256, and configures lifecycle/CORS. | `storage-and-compute.tf` · `aws_s3_bucket.files` and related resources |
| AWS Secrets Manager | Containers for database and Wompi secrets, with Cloudflare optional. Values are managed outside Terraform state. | `storage-and-compute.tf`; `dns-sync.tf` for optional Cloudflare |
| Amazon SQS | OCR request/result queues, two DLQs, SQS-managed encryption, and policies. | `iam-and-messaging.tf` |
| Amazon SNS | OCR results topic with SQS subscription and an alerts topic with email subscription. | `iam-and-messaging.tf`; `observability.tf` |
| AWS Lambda | Go function that syncs DNS to the public IP of ECS tasks. | `dns-sync.tf` · only when `dns_sync_enabled=true` and a ZIP is configured; default `false` |
| Amazon EventBridge | ECS rules invoke DNS sync when a task starts and publish failures to SNS. | Optional `dns-sync.tf`; task failure alerts in `observability.tf` |
| Amazon CloudWatch | Log groups, metric filters, HTTP/latency/CPU/memory alarms, and dashboard. | `storage-and-compute.tf`; `dns-sync.tf`; `observability.tf` |
| AWS IAM | ECS execution and task roles/policies, Textract, DNS Lambda, and GitHub Actions; GitHub OIDC provider. | `iam-and-messaging.tf`; `dns-sync.tf`; `github-and-outputs.tf` |
| Amazon Cognito User Pool Client | Mobile OAuth client attached to an existing user pool. | `github-and-outputs.tf` · only when `manage_cognito_client=true` and `cognito_user_pool_id` is set |
| Amazon RDS for PostgreSQL | Optional encrypted, private database with a subnet group in both private subnets. | `storage-and-compute.tf` and `network.tf` · only when `db_provider=rds`; default is `supabase` |
| AWS Budgets | Monthly cost budget; 50/80/100% notifications when email addresses are configured. | `storage-and-compute.tf` · `aws_budgets_budget.monthly` |
| GitHub Actions + OIDC | Validates the environment, builds and publishes the image, registers the task definition, and deploys ECS without persistent AWS keys. | `.github/workflows/deploy.yml`; OIDC provider/role in `github-and-outputs.tf` |
| Cloudflare DNS | Stores the configured A record (for example, `bflow-studio.com`) pointing to the task's current public IP. | External service; optional `dns-sync.tf` + `infra/dns-sync/main.go`; record name/ID/zone/token come from `CLOUDFLARE_DNS_RECORD_NAME` and other fields in `bflow/cloudflare-dns` |

## Not found in IaC

These items are shown as external workflow steps or documented here, but are
not created as AWS resources by Terraform:

- **ECS service and task definition:** shown in the release flow because
  `.github/workflows/deploy.yml` generates the definition, registers tasks, and
  creates or updates the service. Terraform declares only the cluster and
  related roles.
- **Supabase database:** the default provider (`db_provider=supabase`), but the
  Supabase project and database are external to this Terraform configuration.
- **Amazon Cognito User Pool:** Terraform can create an OAuth client for an
  existing pool; the pool itself is not created here.
- **Amazon Textract:** the queues, topic, and roles/permissions to start and
  read analyses are in IaC; the Textract service/API is not provisioned as a
  Terraform resource.
- **Amazon SES:** the application and workflow use email configuration, but
  there is no SES resource or SES policy in `infra/terraform/`.
- **AWS X-Ray:** the task role allows `xray:PutTraceSegments` and `deploy.yml`
  configures the agent/exporter; these `.tf` files define no X-Ray resource.
- **Cloudflare DNS zone and records:** the optional process updates the
  configured A record through the Cloudflare API. For the apex domain,
  `CLOUDFLARE_DNS_RECORD_NAME` must be `bflow-studio.com`. The record name,
  zone ID, record ID, and token are in `bflow/cloudflare-dns`; the zone and
  record are not Terraform resources.
- **NAT Gateway and Application Load Balancer:** Terraform declares neither;
  the private route tables also have no Internet route.
- **GitHub Actions as a runtime service:** the workflow is part of the
  deployment process, not an AWS Terraform resource. Its OIDC provider and
  IAM role are declared here.

## Source files

- `infra/terraform/network.tf`
- `infra/terraform/storage-and-compute.tf`
- `infra/terraform/iam-and-messaging.tf`
- `infra/terraform/dns-sync.tf`
- `infra/terraform/observability.tf`
- `infra/terraform/github-and-outputs.tf`
- `.github/workflows/deploy.yml`
