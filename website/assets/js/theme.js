(() => {
  const root = document.documentElement;
  const themeKey = 'bflow-architecture-theme';
  const media = window.matchMedia('(prefers-color-scheme: dark)');

  const copy = {
    en: {
      'document.title': 'BFlow Infrastructure documentation',
      'document.description': 'BFlow infrastructure architecture: production ECS and Go Lambda entrypoints.',
      'a11y.skip': 'Skip to documentation', 'a11y.viewNavigation': 'Architecture view',
      'a11y.deploymentModel': 'Deployment model', 'a11y.legend': 'Diagram legend',
      'a11y.diagramControls': 'Diagram controls', 'a11y.serverlessView': 'Serverless view mode',
      'a11y.monolithDiagram': 'Monolith architecture diagram', 'a11y.serverlessDiagram': 'Serverless architecture diagram', 'a11y.serverlessInventory': 'Serverless Lambda inventory',
      'a11y.inventoryStatus': 'Inventory status legend', 'a11y.ocrSteps': 'Receipt OCR steps',
      'a11y.zoomIn': 'Zoom in', 'a11y.zoomOut': 'Zoom out', 'a11y.zoomReset': 'Reset zoom',
      'a11y.theme': 'Color theme',
      'tabs.monolith': 'Monolith', 'tabs.serverless': 'Serverless', 'header.openStudio': 'Open Studio', 'header.studioShort': 'Studio',
      'theme.auto': 'Auto', 'theme.light': 'Light', 'theme.dark': 'Dark',
      'page.title.monolith': 'BFlow ECS monolith architecture',
      'page.subtitle.monolith': 'Production ECS topology, network boundaries and release path.',
      'page.title.serverless': 'BFlow Serverless architecture',
      'page.subtitle.serverless': 'Go Lambda entrypoints, triggers and data flow.',
      'status.verified': 'Verified', 'status.pending': 'Pending', 'status.shared': 'Optional',
      'monolith.diagramTitle': 'Monolith ECS production topology',
      'monolith.svgTitle': 'BFlow monolith on AWS ECS',
      'monolith.svgDesc': 'Web and mobile clients resolve Cloudflare-proxied DNS and send HTTPS through the Internet Gateway to ECS. The BFlow API and bflow-mcp run as separate Fargate services with one desired task each. GitHub Actions deploys through OIDC and ECR.',
      'monolith.awsCloud': 'AWS Cloud', 'monolith.region': 'Region us-east-1', 'monolith.vpc': 'VPC 10.0.0.0/16',
      'monolith.publicSubnets': 'Public subnets 2 AZ', 'monolith.privateSubnets': 'Private subnets no IGW route',
      'monolith.clients': 'Web & mobile', 'monolith.clientsRole': 'HTTPS client',
      'monolith.cloudflare': 'Cloudflare proxy', 'monolith.cloudflareRole': 'HTTPS; task A record',
      'monolith.supabase': 'Supabase DB', 'monolith.supabaseRole': 'PostgreSQL external',
      'monolith.gateway': 'Internet gateway', 'monolith.gatewayRole': 'Public route',
      'monolith.fargate': 'Fargate tasks', 'monolith.fargateRole': 'BFlow API 2 AZ',
      'monolith.privateA': 'Private A, AZ A', 'monolith.privateAAddress': '10.0.10.0/24, no NAT',
      'monolith.privateB': 'Private B, AZ B', 'monolith.privateBAddress': '10.0.20.0/24, no NAT',
      'monolith.rds': 'Optional RDS', 'monolith.rdsRole': 'Supabase is default', 'monolith.regionalServices': 'Regional services',
      'monolith.cognito': 'Cognito', 'monolith.secrets': 'Secrets Manager', 'monolith.cloudwatch': 'CloudWatch',
      'monolith.s3': 'S3 files', 'monolith.sqs': 'SQS', 'monolith.textract': 'Textract', 'monolith.sns': 'SNS',
      'monolith.ses': 'SES', 'monolith.xray': 'AWS X-Ray', 'monolith.budgets': 'Budgets',
      'monolith.releaseTitle': 'CI/CD and task DNS sync', 'monolith.github': 'GitHub Actions',
      'monolith.githubRole': 'Push, CI, deploy', 'monolith.oidc': 'IAM OIDC', 'monolith.oidcRole': 'Scoped role',
      'monolith.ecr': 'Amazon ECR', 'monolith.ecrRole': 'Image, commit SHA',
      'monolith.ecs': 'ECS cluster', 'monolith.ecsRole': 'Fargate service',
      'monolith.eventbridge': 'EventBridge', 'monolith.eventbridgeRole': 'RUNNING event',
      'monolith.dnsLambda': 'DNS Lambda', 'monolith.dnsLambdaRole': 'Update A record',
      'monolith.dns': 'Cloudflare', 'monolith.dnsRole': 'DNS',
      'monolith.ocrTitle': 'Receipt OCR with S3 and Textract',
      'monolith.ocr1Title': 'Upload', 'monolith.ocr1': 'ECS stores the receipt image in private S3.',
      'monolith.ocr2Title': 'Queue request', 'monolith.ocr2': 'The app sends its receipt ID to encrypted SQS.',
      'monolith.ocr3Title': 'Start analysis', 'monolith.ocr3': 'A worker starts asynchronous expense analysis.',
      'monolith.ocr4Title': 'Analyze', 'monolith.ocr4': 'Textract reads the object from S3.',
      'monolith.ocr5Title': 'Notify', 'monolith.ocr5': 'SNS delivers completion to the results queue.',
      'monolith.ocr6Title': 'Save result', 'monolith.ocr6': 'ECS stores extracted fields for review.',
      'inventory.heading': 'Serverless Lambda architecture', 'inventory.count': '34 repository entrypoints',
      'inventory.tableTitle': 'Lambda entrypoints',
      'serverlessView.diagram': 'Diagram', 'serverlessView.table': 'Table', 'serverlessView.both': 'Both',
      'serverless.diagramTitle': 'Serverless runtime and integrations',
      'serverless.legendHttp': 'HTTPS and API routes', 'serverless.legendAsync': 'Async events, queues and DLQs', 'serverless.legendData': 'PostgreSQL via Supavisor', 'serverless.legendExternal': 'External integration',
      'serverless.svgTitle': 'BFlow Serverless runtime',
      'serverless.svgDesc': 'Web and mobile clients call API Gateway. A Cognito JWT Lambda authorizer protects routes; legal routes and selected session routes are public. Read and write Lambda domains use Supavisor for PostgreSQL. Subscription writes call Polar outbound; signed Polar webhooks enter through a Lambda Function URL and are deduplicated. EventBridge schedules remain disabled pending cutover, and SQS queues route failed messages to explicit DLQs.',
      'serverless.clients': 'Web and mobile', 'serverless.clientsRole': 'HTTPS clients',
      'serverless.apiGateway': 'API Gateway', 'serverless.apiGatewayRole': 'HTTP API',
      'serverless.authorizer': 'JWT authorizer', 'serverless.authorizerRole': 'Cognito JWT authorizer', 'serverless.authMechanism': 'Cookie or Bearer JWT',
      'serverless.polar': 'Polar', 'serverless.polarRole': 'Subscriptions',
      'serverless.functionUrl': 'Lambda Function URL', 'serverless.signedWebhook': 'Signed webhook',
      'serverless.publicGroup': 'Public and session routes', 'serverless.publicScope': 'Session, contact and legal routes',
      'serverless.apiLegalRoutes': 'GET legal documents  NONE', 'serverless.apiContactRoutes': 'POST contact  CUSTOM',
      'serverless.apiAuthSessionRoutes': 'Session/password  CUSTOM', 'serverless.apiAuthRestoreRoutes': 'Restore/logout  NONE',
      'serverless.readGroup': 'Read API functions', 'serverless.writeGroup': 'Write API functions',
      'serverless.supabase': 'Supabase', 'serverless.postgres': 'PostgreSQL data store',
      'serverless.webhookLambda': 'bflow-subscription-webhooks', 'serverless.webhookRole': 'Polar subscription events',
      'serverless.eventBridgeGroup': 'EventBridge Scheduler', 'serverless.scheduleTrigger': 'Cron schedules disabled',
      'serverless.sqsGroup': 'SQS event source mappings', 'serverless.queueTrigger': 'Visibility, batch and DLQ below',
      'serverless.apiPlane': 'HTTP API and identity', 'serverless.domainGroup': 'API Lambda domains',
      'serverless.authRouteLabel': 'CUSTOM routes use Cognito JWT', 'serverless.cognitoKeys': 'Issuer JWKS',
      'serverless.jwksFlow': 'JWKS', 'serverless.invoke': 'Invoke',
      'serverless.eventBridgeRules2': 'Scheduler / 2 rules', 'serverless.eventBridgeRules4': 'Scheduler / 4 rules',
      'serverless.eventBridgeRules1': 'Scheduler / 1 rule', 'serverless.eventBridgeRules3': 'Scheduler / 3 rules',
      'serverless.publicLegal': 'bflow-legal  GET legal docs  NONE',
      'serverless.publicContact': 'bflow-contact  POST contact  CUSTOM',
      'serverless.publicAuth': 'bflow-auth',
      'serverless.publicAuthSession': 'session/password CUSTOM', 'serverless.publicAuthRestore': 'restore/logout NONE',
      'serverless.readScopes': 'Account and finance reads', 'serverless.readRoutes': 'CUSTOM by default; plans are public',
      'serverless.writeScopes': 'Finance and integrations', 'serverless.writeRoutes': 'CUSTOM; Gmail callback is public',
      'serverless.polarBand': 'Polar subscriptions and webhook', 'serverless.polarApi': 'Outbound API: checkout, portal, cancel',
      'serverless.polarCaller': 'Caller: bflow-subscriptions-write',
      'serverless.webhookVerify': 'Verify HMAC; timestamp <= 5 min',
      'serverless.webhookIdempotency': 'Idempotent by event ID / DB txn',
      'serverless.authGranularity': 'Keep bflow-auth isolated for session handling and bflow-contact for SES permissions. Keep bflow-legal with public read-only routes; do not merge it into protected read/write domains.',
      'serverless.dbPooler': 'Supavisor pooler', 'serverless.dbPoolRole': 'TLS; pgxpool, default max 1/Lambda',
      'serverless.dbConnection': 'PostgreSQL pooled connection',
      'serverless.jobBand': 'Scheduled Lambda jobs', 'serverless.jobGmail': '2 schedules; DISABLED',
      'serverless.jobMaintenance': '4 schedules; DISABLED', 'serverless.jobRecurringState': '1 schedule; DISABLED',
      'serverless.jobSubscriptions': '3 schedules; DISABLED', 'serverless.jobTarget': 'Lambda target',
      'serverless.jobGmailDesc': 'Auto-sync and OAuth cleanup', 'serverless.jobMaintenanceDesc': 'Idempotency and cleanup',
      'serverless.jobRecurringDesc': 'Due transactions', 'serverless.jobSubscriptionsDesc': 'Overdue and reminders',
      'serverless.scheduleCutover': 'DISABLED pending migration: jobs await Go enablement or final cutover; recurring waits until ECS scheduling stops.',
      'serverless.queueBand': 'SQS delivery and dead-letter queues', 'serverless.gmailQueueGroup': 'Gmail processing',
      'serverless.ocrQueueGroup': 'Receipt OCR', 'serverless.subscriptionQueueGroup': 'Subscription reminders',
      'serverless.queueConsumer': 'Consumer', 'serverless.queuePolicy': 'Visibility {seconds}s  Batch {batch}  Retry {retries}',
      'serverless.badgeVis900': 'Vis 900s', 'serverless.badgeVis180': 'Vis 180s', 'serverless.badgeVis360': 'Vis 360s',
      'serverless.badgeBatch1': 'Batch 1', 'serverless.badgeBatch2': 'Batch 2', 'serverless.badgeBatch5': 'Batch 5',
      'serverless.badgeMax5': 'Max 5', 'serverless.badgeRetry5': 'Retry 5', 'serverless.badge14d': '14d',
      'serverless.badgeVisibility': 'Visibility timeout', 'serverless.badgeRetries': 'Max receives before DLQ',
      'serverless.scheduleDetails': 'EventBridge Scheduler schedules', 'serverless.scheduleStateNote': 'All schedules are DISABLED during migration: Gmail and subscription jobs await Go-job enablement, maintenance awaits final cutover, and recurring waits until ECS scheduling stops.',
      'serverless.scheduleColLambda': 'Lambda', 'serverless.scheduleColJob': 'Job', 'serverless.scheduleColExpression': 'Schedule expression', 'serverless.scheduleColTimezone': 'Timezone / state',
      'serverless.rateNoTimezone': 'Rate-based; no timezone', 'serverless.disabled': 'Disabled',
      'serverless.jobGmailAuto': 'Dispatch Gmail auto-sync jobs', 'serverless.jobGmailCleanup': 'Clean expired Gmail OAuth state',
      'serverless.jobIdempotency': 'Delete expired idempotency keys', 'serverless.jobWalletInvite': 'Expire wallet invitations',
      'serverless.jobStoredFiles': 'Delete unreferenced stored files', 'serverless.jobHardDelete': 'Hard-delete eligible accounts',
      'serverless.jobRecurring': 'Execute due recurring transactions', 'serverless.jobFlagOverdue': 'Flag overdue subscriptions',
      'serverless.jobRenewalReminders': 'Send renewal reminders', 'serverless.jobReconcilePolar': 'Reconcile pending Polar checkout',
      'serverless.queueDetails': 'SQS event source mappings', 'serverless.queueColName': 'Queue', 'serverless.queueColConsumer': 'Consumer Lambda', 'serverless.queueColPolicy': 'Delivery and retry',
      'serverless.queueGmailAutoPolicy': 'FIFO; visibility 900 s; DLQ after 5 receives; batch 1; max concurrency 5; retention 14 d.',
      'serverless.queueGmailImportPolicy': 'Standard; visibility 900 s; DLQ after 5 receives; batch 5; max concurrency 5; retention 14 d.',
      'serverless.queueOcrRequestPolicy': 'Visibility 180 s; DLQ after 5 receives; batch 5; batching window 2 s.',
      'serverless.queueOcrResultPolicy': 'Visibility 360 s; DLQ after 5 receives; batch 2; batching window 2 s.',
      'serverless.queueRenewalPolicy': 'FIFO; visibility 180 s; DLQ after 5 receives; batch 1; max concurrency 5; retention 14 d.',
      'serverless.whenGmailAuto': 'Every 10 minutes', 'serverless.whenGmailCleanup': 'Daily at 03:20 (El Salvador)',
      'serverless.whenIdempotency': 'At 00:00, 04:00, 08:00, 12:00, 16:00 and 20:00 UTC',
      'serverless.whenWalletInvite': 'Every 12 minutes (UTC)', 'serverless.whenStoredFiles': 'Daily at 00:00 and 12:00 UTC',
      'serverless.whenHardDelete': 'Daily at 03:00 UTC', 'serverless.whenRecurring': 'Every 5 minutes (UTC)',
      'serverless.whenEvery15Local': 'Every 15 minutes (El Salvador)', 'serverless.whenRenewalReminders': 'Daily at 06:30 (El Salvador)',
      'serverless.polarHistory': 'Polar handles subscriptions and webhooks; it replaced the retired Wompi integration.',
      'inventory.filterStatus': 'Status', 'inventory.filterTrigger': 'Trigger', 'inventory.filterSearch': 'Search',
      'inventory.filterAll': 'All', 'inventory.triggerHttp': 'HTTP API', 'inventory.triggerUrl': 'Function URL',
      'inventory.triggerEventBridge': 'EventBridge', 'inventory.triggerSqs': 'SQS',
      'inventory.searchPlaceholder': 'Entrypoint, Lambda or scope', 'inventory.resultsLabel': '{visible} of {total} entrypoints',
      'inventory.noResults': 'No entrypoints match these filters.',
      'inventory.colEntry': 'Entrypoint', 'inventory.colLambda': 'Lambda', 'inventory.colScope': 'Scope',
      'inventory.colTrigger': 'Trigger', 'inventory.colStatus': 'Status',
      'inventory.rows': [
        ['http','auth','bflow-auth','Sign-in, refresh and session cookies','HTTP API auth routes','api','pending'],
        ['http','authz','bflow-authz','Cognito JWT authorizer','API Gateway authorizer','api','pending'],
        ['http','budgets','bflow-budgets','Budget read and summary routes','API Gateway HTTP API','api','verified'],
        ['http','budgets-write','bflow-budgets-write','Create, update and delete budgets','API Gateway HTTP API','api','verified'],
        ['http','categories','bflow-categories','Category list','API Gateway HTTP API','api','verified'],
        ['http','categories-write','bflow-categories-write','Create and update categories','API Gateway HTTP API','api','verified'],
        ['http','contact','bflow-contact','Contact form and email delivery','API Gateway HTTP API','api','pending'],
        ['http','dashboard','bflow-dashboard','Dashboard summary and activity','API Gateway HTTP API','api','verified'],
        ['http','expenses-write','bflow-expenses-write','Expense CRUD and CSV import','API Gateway HTTP API','api','verified'],
        ['http','files','bflow-files','Receipt file upload, read and deletion','API Gateway HTTP API','api','verified'],
        ['http','gmail','bflow-gmail-write','Gmail connect, sync and import requests','API Gateway HTTP API','api','pending'],
        ['http','incomes-write','bflow-incomes-write','Income create, update and delete','API Gateway HTTP API','api','verified'],
        ['http','legal','bflow-legal','Terms and privacy documents','API Gateway HTTP API','api','pending'],
        ['http','notifications','bflow-notifications','Notification feeds and device routes','API Gateway HTTP API','api','verified'],
        ['http','plans','bflow-plans','Plan catalog and limits','API Gateway HTTP API','api','verified'],
        ['http','receipts','bflow-receipts','Receipt records and OCR requests','API Gateway HTTP API','api','verified'],
        ['http','recurring-crud','bflow-recurring-crud','Recurring transaction CRUD','API Gateway HTTP API','api','verified'],
        ['http','subscriptions-write','bflow-subscriptions-write','Polar API, plans, checkout, portal and cancellation','API Gateway HTTP API','api','verified'],
        ['http','transactions','bflow-transactions','Transaction list and history','API Gateway HTTP API','api','verified'],
        ['http','transfers','bflow-transfers','Transfer history','API Gateway HTTP API','api','verified'],
        ['http','transfers-write','bflow-transfers-write','Create transfers','API Gateway HTTP API','api','verified'],
        ['http','users','bflow-users','Profile, export and account lifecycle','API Gateway HTTP API','api','pending'],
        ['http','wallets','bflow-wallets','Wallets, balances, members and activity','API Gateway HTTP API','api','verified'],
        ['http','wallets-write','bflow-wallets-write','Wallets, invitations and membership','API Gateway HTTP API','api','verified'],
        ['url','subscription-webhooks','bflow-subscription-webhooks','Polar subscription webhook','Lambda Function URL signed request','lambda','verified'],
        ['async','gmail-auto-sync','bflow-gmail-auto-sync','Gmail automatic sync consumer','SQS FIFO event source mapping','sqs','pending'],
        ['async','gmail-import','bflow-gmail-import','Gmail import consumer','SQS batch size 5','sqs','pending'],
        ['async','gmail-jobs','bflow-gmail-jobs','Auto-sync producer and OAuth state cleanup','EventBridge 10 min and daily schedules (disabled)','eventbridge','pending'],
        ['async','maintenance','bflow-maintenance','Idempotency, invitations, file cleanup and hard delete','EventBridge 4 schedules (disabled)','eventbridge','pending'],
        ['async','receipt-ocr-request','bflow-receipt-ocr-request','Start asynchronous Textract analysis','SQS OCR request queue','sqs','pending'],
        ['async','receipt-ocr-result','bflow-receipt-ocr-result','Persist Textract output and notify','SQS OCR result queue','sqs','pending'],
        ['async','recurring','bflow-recurring','Recurring charge processor','EventBridge every 5 min (disabled)','eventbridge','pending'],
        ['async','subscription-reminders','bflow-subscription-reminders','Subscription reminder dispatch','SQS event source mapping','sqs','pending'],
        ['async','subscriptions-jobs','bflow-subscriptions-jobs','Overdue flags, reminders and reconciliation','EventBridge 3 schedules (disabled)','eventbridge','verified']
      ]
    }
  };

  const monolithCopy = {
    en: {
      'mono.legendLabel': 'Architecture flow types', 'mono.legendRuntime': 'HTTP runtime', 'mono.legendIdentity': 'Identity and JWT',
      'mono.legendAsync': 'Queues and async', 'mono.legendRelease': 'Build and release',
      'mono.tabsLabel': 'Monolith architecture sections', 'mono.tabOverview': 'Overview',
      'mono.tabAuth': 'Auth', 'mono.tabNetwork': 'Network', 'mono.tabIntegrations': 'Integrations',
      'mono.tabStorage': 'Storage', 'mono.tabSecurity': 'Security', 'mono.tabObservability': 'Observability',
      'mono.tabDelivery': 'Build & deploy', 'mono.costEstimate': 'Estimated monthly infrastructure: $25–30, depending on monthly traffic',
      'mono.runtimeSection': 'Architecture overview',
      'mono.webFlowTitle': 'Web and mobile to BFlow API', 'mono.frontend': 'BFlow frontend',
      'mono.frontendMeta': 'Web app and mobile clients', 'mono.dnsLookup': 'DNS lookup; proxied A record',
      'mono.cloudflareRole': 'Proxy for api.bflow-studio.com', 'mono.cloudflareMeta': 'Proxied A record targets the task public IP',
      'mono.originRoute': 'Origin traffic through IGW', 'mono.igw': 'Internet Gateway',
      'mono.igwRole': 'VPC edge; public route 0.0.0.0/0', 'mono.apiPort': 'TCP 8080',
      'mono.backendService': 'ECS service bflow-service', 'mono.desired': 'Desired', 'mono.running': 'Running',
      'mono.backendTaskMeta': 'Fargate; awsvpc; 0.25 vCPU; 1 GiB; public IPv4',
      'mono.mcpSetupTitle': 'Frontend MCP setup', 'mono.mcpSetupDescription': 'Settings expose the configured endpoint for supported MCP clients.',
      'mono.frontendSettings': 'BFlow connector settings', 'mono.frontendMcpMeta': 'VITE_MCP_SERVER_URL; copy URL or open Claude connector',
      'mono.copyUrl': 'Configured endpoint URL', 'mono.mcpClients': 'MCP clients',
      'mono.mcpClientsRole': 'External host apps and CLI clients', 'mono.mcpFlowTitle': 'MCP client to bflow-mcp',
      'mono.mcpRequest': 'Streamable HTTP request to /mcp', 'mono.mcpDns': 'DNS for mcp.bflow-studio.com',
      'mono.mcpProxyRole': 'Proxied A record for the MCP host', 'mono.mcpPort': 'TCP 8081',
      'mono.mcpService': 'ECS service bflow-mcp', 'mono.mcpTaskMeta': 'Fargate; awsvpc; 0.25 vCPU; 512 MiB; public IPv4',
      'mono.authSection': 'Identity and authorization', 'mono.authRegion': 'Cognito user pool shared by web API and MCP',
      'mono.webLoginTitle': 'Web sign-in', 'mono.browser': 'Browser', 'mono.loginStart': 'Starts authorization with PKCE',
      'mono.authorize': 'OAuth2 authorize', 'mono.cognitoHosted': 'Cognito Hosted UI',
      'mono.cognitoRole': 'Authorization Code and PKCE', 'mono.authCallback': 'Redirect with code',
      'mono.frontendCallback': 'Frontend callback', 'mono.codeExchange': 'Exchanges code and verifier at Cognito',
      'mono.sessionExchange': 'Bearer JWT and session bootstrap', 'mono.apiSession': 'BFlow API session route',
      'mono.webAuthNote': 'The API validates Cognito JWTs through the issuer and JWKS. The refresh token is held in an HttpOnly cookie.',
      'mono.mcpOauthTitle': 'MCP authorization and tool call', 'mono.discovery': 'Protected-resource discovery and OAuth start',
      'mono.oauthProxy': '/.well-known and /oauth/*', 'mono.oauthEndpoints': 'Public discovery, registration, authorize, callback and token routes',
      'mono.cognitoRedirect': 'Hosted UI redirect', 'mono.mcpScope': 'Access token audience mcp.bflow-studio.com',
      'mono.mcpJwt': 'Scoped access JWT', 'mono.mcpProtected': 'bflow-mcp /mcp',
      'mono.mcpProtectedRole': 'Streamable HTTP; JWT required', 'mono.mcpScopesTitle': 'Cognito resource-server scopes',
      'mono.mcpAuthNote': 'bflow-mcp validates Cognito JWTs; its tools forward the same bearer token to BFlow API. The API authorizes access to user data.',
      'mono.networkSection': 'AWS network topology', 'mono.networkSummary': 'Shared ECS cluster, subnets and security group',
      'mono.vpc': 'VPC 10.0.0.0/16', 'mono.igwPlacement': 'Internet Gateway placement',
      'mono.igwPlacementDetail': 'Attached to the VPC outside subnet boundaries', 'mono.publicRouting': 'Public route table',
      'mono.publicRoutingDetail': '0.0.0.0/0 points to the Internet Gateway; public IPv4 is enabled for ECS tasks',
      'mono.privateRouting': 'Private route tables', 'mono.privateRoutingDetail': 'No Internet Gateway route or NAT Gateway is declared',
      'mono.securityGroup': 'Shared ECS security group',
      'mono.securityGroupDetail': 'Ingress is set by ecs_ingress_rules; the Terraform default is TCP 8080 from 0.0.0.0/0, while applied production rules depend on deployed inputs. Egress allows all IPv4.',
      'mono.publicSubnetA': 'Public subnet A / us-east-1a', 'mono.publicSubnetB': 'Public subnet B / us-east-1b',
      'mono.publicSubnetDetail': 'Listed by ECS services; public IPv4 assignment enabled',
      'mono.privateSubnetA': 'Private subnet A / us-east-1a', 'mono.privateSubnetB': 'Private subnet B / us-east-1b',
      'mono.privateSubnetDetail': 'No ECS tasks are placed here; no NAT route',
      'mono.placementNote': 'Each ECS service receives both public subnet IDs. Live desired and running counts are one task for bflow-service and one for bflow-mcp; this is not one task per AZ.',
      'mono.networkSourceNote': 'Terraform owns the VPC, routing, security group and shared cluster. Each repository deploy workflow registers its ECS service and task definition.',
      'mono.integrationSection': 'Application integrations', 'mono.integrationSummary': 'External dependencies and AWS-managed services',
      'mono.mcpApiTitle': 'MCP tools call BFlow API', 'mono.forwardedToken': 'HTTPS; same bearer JWT forwarded',
      'mono.apiReceivesMcp': 'X-BFlow-Channel=mcp; actor=AGENT; authorization remains the JWT',
      'mono.mcpApiNote': 'bflow-mcp calls BFLOW_API_BASE_URL over HTTPS. It does not connect directly to Supabase or the monolith database.',
      'mono.databaseTitle': 'Database', 'mono.backend': 'BFlow API task', 'mono.apiDatabaseRole': 'Application database client',
      'mono.postgresTls': 'PostgreSQL TLS / 5432', 'mono.supabaseRole': 'External PostgreSQL; db_provider=supabase',
      'mono.polarTitle': 'Polar payments', 'mono.polarOutDesc': 'Creates checkout and subscription requests over HTTPS',
      'mono.polarOutbound': 'Outbound HTTPS API', 'mono.polarMode': 'Active provider; task definition has POLAR_ENV=sandbox',
      'mono.polarWebhook': 'Signed subscription webhook', 'mono.webhookValidation': 'Validates Polar signature and handles event',
      'mono.secretTitle': 'Runtime secret injection', 'mono.executionRole': 'ECS execution role',
      'mono.executionSecretRole': 'Task startup reads secret values', 'mono.secretRead': 'GetSecretValue at task startup',
      'mono.secretSet': 'Database, Polar and Gmail secret containers',
      'mono.secretNote': 'Terraform manages secret containers and IAM access. Secret values stay out of Terraform state and the repository.',
      'mono.storageSection': 'Files and asynchronous processing', 'mono.storageIntro': 'S3, SQS, Textract and SNS paths',
      'mono.filesTitle': 'Private file storage', 'mono.s3Client': 'Reads and writes user objects',
      'mono.s3Access': 'S3 IAM policy; users/*', 'mono.s3': 'Amazon S3 files',
      'mono.s3Security': 'Block Public Access; SSE-S3 AES256', 'mono.s3Lifecycle': 'tmp/ objects expire after 1 day',
      'mono.ocrHeading': 'Receipt OCR request and result', 'mono.ocr1Title': 'Store receipt',
      'mono.ocr1': 'BFlow API stores the receipt image in private S3.', 'mono.ocr2Title': 'Queue request',
      'mono.ocr2': 'The API sends the receipt ID to encrypted SQS.', 'mono.ocr3Title': 'Start analysis',
      'mono.ocr3': 'The ECS worker consumes the request and starts asynchronous expense analysis.',
      'mono.ocr4Title': 'Analyze in Textract', 'mono.ocr4': 'Textract reads the S3 object and publishes completion to the configured SNS topic.',
      'mono.ocr5Title': 'Deliver result', 'mono.ocr5': 'SNS sends the completion notice to the SQS results queue.',
      'mono.ocr6Title': 'Persist result', 'mono.ocr6': 'The API consumes the result and saves extracted receipt fields.',
      'mono.ocrRequestConfig': '120 s visibility; 4 d retention; managed encryption; DLQ after 5 receives.',
      'mono.ocrResultsConfig': '120 s visibility; 4 d retention; managed encryption; DLQ after 5 receives.',
      'mono.gmailQueueTitle': 'Gmail imports queue',
      'mono.gmailQueueConfig': '900 s visibility; 4 d retention; DLQ after 5 receives; encrypted.',
      'mono.dlqHeading': 'Queue redrive paths', 'mono.requestQueue': 'OCR request queue',
      'mono.redriveLabel': 'After 5 receives', 'mono.requestDlq': 'OCR request DLQ',
      'mono.resultsQueue': 'OCR results queue', 'mono.resultsDlq': 'OCR results DLQ',
      'mono.gmailDlq': 'Gmail imports DLQ', 'mono.securitySection': 'IAM boundaries',
      'mono.securitySummary': 'Execution role and application task roles are distinct',
      'mono.executionRoleDetail': 'Pulls ECR images, writes awslogs and injects Secrets Manager values.',
      'mono.backendTaskRole': 'BFlow task role',
      'mono.backendTaskRoleDetail': 'Scoped S3, SQS, Textract, SNS and SES actions; X-Ray permission is opt-in.',
      'mono.mcpTaskRole': 'MCP task role',
      'mono.mcpTaskRoleDetail': 'No AWS permissions by default; bflow-mcp accesses financial data only through BFlow API.',
      'mono.observeSection': 'Logs, traces and alerts', 'mono.logFlowTitle': 'Container logs',
      'mono.backendLogs': 'awslogs to /ecs/bflow', 'mono.logRetention7': '7 day retention',
      'mono.logsService': 'Regional log group', 'mono.mcpLogs': 'awslogs to /ecs/bflow-mcp',
      'mono.logRetention14': '14 day retention', 'mono.cloudwatchAlarms': 'CloudWatch metrics and alarms',
      'mono.alarmMetrics': 'HTTP 5xx, p95 latency, CPU, memory and stopped tasks',
      'mono.alertTopic': 'SNS alerts topic', 'mono.emailSubscription': 'Email subscription from Terraform input alert_email',
      'mono.emailAlert': 'Alarm email', 'mono.emailRecipient': 'Email recipient',
      'mono.emailConditional': 'Subscription exists when alert_email is set',
      'mono.adot': 'ADOT Java agent', 'mono.adotConditional': 'Monolith trace export when OTEL_ENABLED=true',
      'mono.traceExport': 'OTLP HTTP / v1/traces', 'mono.xrayRegion': 'us-east-1 trace endpoint',
      'mono.telemetryNote': 'X-Ray access is gated by the Terraform task-role setting otel_traces_enabled. The deploy workflow defaults OTEL_ENABLED to false.',
      'mono.deliverySection': 'Build and deploy', 'mono.deliverySummary': 'One release process serves both repositories',
      'mono.sharedWorkflow': 'Shared release sequence', 'mono.oidcExchange': 'OIDC token',
      'mono.oidcRoles': 'Repository-scoped production roles',
      'mono.githubTrust': 'Separate trust per repository and production environment', 'mono.pushImage': 'Immutable SHA image',
      'mono.ecrBackendDetail': 'bflow-backend: scan on push; immutable tags',
      'mono.ecrMcpDetail': 'bflow-mcp: AES256 encryption; immutable tags',
      'mono.deployBackendTarget': 'bflow-service: BFlow API', 'mono.deployMcpTarget': 'bflow-mcp: MCP service',
      'mono.registerDeploy': 'Register task definition and update service',
      'mono.workflowTrigger': 'Runs on pushes to main and manual workflow_dispatch in either repository.',
      'mono.deploymentOwnership': 'Terraform manages shared networking, cluster, roles and ECR. Workflows register task definitions and create or update ECS services with desired count 1.',
      'mono.dnsSyncNote': 'The Cloudflare update payload enables proxying. Terraform DNS-sync Lambdas are opt-in and default to disabled, so they are not shown as active runtime components.'
    }
  };
  Object.assign(copy.en, monolithCopy.en);

  function systemTheme() { return media.matches ? 'dark' : 'light'; }
  function readThemeChoice() {
    try {
      const saved = localStorage.getItem(themeKey);
      return saved === 'light' || saved === 'dark' ? saved : 'auto';
    } catch { return 'auto'; }
  }

  let themeChoice = readThemeChoice();
  const language = 'en';

  function text(key) { return copy[language][key] ?? copy.en[key] ?? key; }
  function activeView() {
    return document.querySelector('.view-tab[aria-selected="true"]')?.dataset.view || 'monolith';
  }

  function applyTheme() {
    root.dataset.theme = themeChoice === 'auto' ? systemTheme() : themeChoice;
    root.dataset.themeChoice = themeChoice;
    const select = document.getElementById('theme-select');
    if (select) select.value = themeChoice;
  }

  function iconFor(type) {
    const paths = {
      api: 'assets/icons/api-gateway.svg?v=2',
      lambda: 'pages/monolith/icons/lambda.svg',
      eventbridge: 'pages/monolith/icons/eventbridge.svg',
      sqs: 'pages/monolith/icons/sqs.svg'
    };
    return paths[type] || paths.lambda;
  }

  let sortKey = 'entry';
  let sortDirection = 'asc';

  function triggerCategory(row) {
    if (row[0] === 'http') return 'http';
    if (row[0] === 'url') return 'url';
    return row[5];
  }

  function updateSortState() {
    document.querySelectorAll('.lambda-table thead th').forEach((header) => {
      const button = header.querySelector('[data-sort]');
      if (!button) return;
      const active = button.dataset.sort === sortKey;
      header.setAttribute('aria-sort', active ? (sortDirection === 'asc' ? 'ascending' : 'descending') : 'none');
      const marker = button.querySelector('.sort-indicator');
      marker.textContent = active ? (sortDirection === 'asc' ? '↑' : '↓') : '';
    });
  }

  function renderInventory() {
    const body = document.getElementById('lambda-inventory-body');
    if (!body) return;
    body.replaceChildren();
    const allRows = copy[language]['inventory.rows'];
    const stateFilter = document.getElementById('inventory-status-filter')?.value || 'all';
    const triggerFilter = document.getElementById('inventory-trigger-filter')?.value || 'all';
    const search = (document.getElementById('inventory-search')?.value || '').trim().toLocaleLowerCase(language);
    const sortIndex = { entry: 1, lambda: 2, scope: 3, trigger: 4, state: 6 }[sortKey];
    const rows = allRows.filter((row) => {
      if (stateFilter !== 'all' && row[6] !== stateFilter) return false;
      if (triggerFilter !== 'all' && triggerCategory(row) !== triggerFilter) return false;
      if (!search) return true;
      return row.slice(1, 5).join(' ').toLocaleLowerCase(language).includes(search);
    }).sort((left, right) => {
      const comparison = String(left[sortIndex]).localeCompare(String(right[sortIndex]), language, { sensitivity: 'base', numeric: true });
      return sortDirection === 'asc' ? comparison : -comparison;
    });

    if (rows.length === 0) {
      const tr = document.createElement('tr');
      const emptyCell = document.createElement('td');
      emptyCell.colSpan = 5;
      emptyCell.className = 'inventory-empty';
      emptyCell.textContent = text('inventory.noResults');
      tr.append(emptyCell);
      body.append(tr);
    }

    rows.forEach((row) => {
      const [group, entry, lambdaName, scope, trigger, iconType, state] = row;
      const tr = document.createElement('tr');
      tr.className = 'inventory-entry';
      tr.dataset.entrypoint = entry;
      tr.dataset.trigger = triggerCategory(row);
      tr.dataset.state = state;
      const entryCell = document.createElement('td');
      entryCell.className = 'entry-cell';
      entryCell.dataset.label = text('inventory.colEntry');
      const entryCode = document.createElement('code');
      entryCode.textContent = 'cmd/' + entry;
      entryCell.append(entryCode);

      const lambdaCell = document.createElement('td');
      lambdaCell.className = 'name-cell';
      lambdaCell.dataset.label = text('inventory.colLambda');
      const lambdaLabel = document.createElement('span');
      lambdaLabel.className = 'lambda-name';
      const lambdaIcon = document.createElement('img');
      lambdaIcon.className = 'service-icon';
      lambdaIcon.src = iconFor('lambda');
      lambdaIcon.alt = '';
      lambdaIcon.setAttribute('aria-hidden', 'true');
      const lambdaCode = document.createElement('code');
      lambdaCode.textContent = lambdaName;
      lambdaLabel.append(lambdaIcon, lambdaCode);
      lambdaCell.append(lambdaLabel);

      const scopeCell = document.createElement('td');
      scopeCell.dataset.label = text('inventory.colScope');
      scopeCell.textContent = scope;

      const triggerCell = document.createElement('td');
      triggerCell.className = 'trigger-cell';
      triggerCell.dataset.label = text('inventory.colTrigger');
      const triggerName = document.createElement('span');
      triggerName.className = 'trigger-name';
      const triggerIcon = document.createElement('img');
      triggerIcon.className = 'service-icon' + (iconType === 'api' ? ' service-icon-custom' : '');
      triggerIcon.src = iconFor(iconType);
      triggerIcon.alt = '';
      triggerIcon.setAttribute('aria-hidden', 'true');
      const triggerText = document.createElement('span');
      triggerText.textContent = trigger;
      triggerName.append(triggerIcon, triggerText);
      triggerCell.append(triggerName);

      const statusCell = document.createElement('td');
      statusCell.dataset.label = text('inventory.colStatus');
      const status = document.createElement('span');
      status.className = 'status-chip badge-' + state;
      status.textContent = text('status.' + state);
      statusCell.append(status);

      tr.append(entryCell, lambdaCell, scopeCell, triggerCell, statusCell);
      body.append(tr);
    });

    const resultCount = document.getElementById('inventory-result-count');
    if (resultCount) resultCount.textContent = text('inventory.resultsLabel')
      .replace('{visible}', String(rows.length)).replace('{total}', String(allRows.length));
    updateSortState();
  }

  function applyLanguage() {
    root.lang = language;
    document.querySelectorAll('[data-i18n]').forEach((element) => {
      element.textContent = text(element.dataset.i18n);
    });
    document.querySelectorAll('[data-i18n-aria]').forEach((element) => {
      element.setAttribute('aria-label', text(element.dataset.i18nAria));
    });
    document.querySelectorAll('[data-i18n-title]').forEach((element) => {
      element.setAttribute('title', text(element.dataset.i18nTitle));
    });
    document.querySelectorAll('[data-i18n-content]').forEach((element) => {
      element.setAttribute('content', text(element.dataset.i18nContent));
    });
    document.querySelectorAll('[data-i18n-placeholder]').forEach((element) => {
      element.setAttribute('placeholder', text(element.dataset.i18nPlaceholder));
    });
    document.querySelectorAll('[data-i18n-label]').forEach((element) => {
      element.dataset.label = text(element.dataset.i18nLabel);
    });
    const view = activeView();
    document.getElementById('page-title').dataset.i18n = 'page.title.' + view;
    document.getElementById('page-subtitle').dataset.i18n = 'page.subtitle.' + view;
    document.getElementById('page-title').textContent = text('page.title.' + view);
    document.getElementById('page-subtitle').textContent = text('page.subtitle.' + view);
    renderInventory();
    applyTheme();
    document.title = text('document.title');
  }

  function setView(view, focusTab = false, updateHash = true) {
    document.querySelectorAll('.view-tab').forEach((tab) => {
      const selected = tab.dataset.view === view;
      tab.setAttribute('aria-selected', String(selected));
      tab.tabIndex = selected ? 0 : -1;
      if (selected && focusTab) tab.focus();
    });
    document.querySelectorAll('[data-panel]').forEach((panel) => {
      panel.hidden = panel.dataset.panel !== view;
    });
    if (updateHash && window.location.hash !== '#' + view) history.replaceState(null, '', '#' + view);
    applyLanguage();
  }

  function setMonolithTab(name, focusTab = false) {
    document.querySelectorAll('[data-monolith-tab]').forEach((tab) => {
      const selected = tab.dataset.monolithTab === name;
      tab.setAttribute('aria-selected', String(selected));
      tab.tabIndex = selected ? 0 : -1;
      if (selected && focusTab) tab.focus();
    });
    document.querySelectorAll('[data-monolith-panel]').forEach((panel) => {
      panel.hidden = panel.dataset.monolithPanel !== name;
    });
  }

  function setServerlessMode(mode) {
    const panel = document.getElementById('panel-serverless');
    if (!panel) return;
    panel.dataset.serverlessMode = mode;
    document.querySelectorAll('[data-serverless-view]').forEach((button) => {
      button.setAttribute('aria-pressed', String(button.dataset.serverlessView === mode));
    });
  }

  document.getElementById('theme-select').addEventListener('change', (event) => {
    themeChoice = event.currentTarget.value;
    try {
      if (themeChoice === 'auto') localStorage.removeItem(themeKey);
      else localStorage.setItem(themeKey, themeChoice);
    } catch { /* The current page session still honors the selection. */ }
    applyTheme();
  });

  media.addEventListener('change', () => {
    if (themeChoice === 'auto') applyTheme();
  });

  document.querySelectorAll('.view-tab').forEach((tab) => {
    tab.addEventListener('click', () => setView(tab.dataset.view));
    tab.addEventListener('keydown', (event) => {
      const tabs = [...document.querySelectorAll('.view-tab')];
      const index = tabs.indexOf(tab);
      let next = index;
      if (event.key === 'ArrowRight' || event.key === 'ArrowDown') next = (index + 1) % tabs.length;
      if (event.key === 'ArrowLeft' || event.key === 'ArrowUp') next = (index + tabs.length - 1) % tabs.length;
      if (event.key === 'Home') next = 0;
      if (event.key === 'End') next = tabs.length - 1;
      if (next !== index) {
        event.preventDefault();
        setView(tabs[next].dataset.view, true);
      }
    });
  });

  document.querySelectorAll('[data-monolith-tab]').forEach((tab) => {
    tab.addEventListener('click', () => setMonolithTab(tab.dataset.monolithTab));
    tab.addEventListener('keydown', (event) => {
      const tabs = [...document.querySelectorAll('[data-monolith-tab]')];
      const index = tabs.indexOf(tab);
      let next = index;
      if (event.key === 'ArrowRight' || event.key === 'ArrowDown') next = (index + 1) % tabs.length;
      if (event.key === 'ArrowLeft' || event.key === 'ArrowUp') next = (index + tabs.length - 1) % tabs.length;
      if (event.key === 'Home') next = 0;
      if (event.key === 'End') next = tabs.length - 1;
      if (next !== index) {
        event.preventDefault();
        setMonolithTab(tabs[next].dataset.monolithTab, true);
      }
    });
  });

  document.querySelectorAll('[data-sort]').forEach((button) => {
    button.addEventListener('click', () => {
      if (sortKey === button.dataset.sort) sortDirection = sortDirection === 'asc' ? 'desc' : 'asc';
      else { sortKey = button.dataset.sort; sortDirection = 'asc'; }
      renderInventory();
    });
  });

  ['inventory-status-filter', 'inventory-trigger-filter', 'inventory-search'].forEach((id) => {
    const control = document.getElementById(id);
    control?.addEventListener(id === 'inventory-search' ? 'input' : 'change', renderInventory);
  });

  document.querySelectorAll('[data-serverless-view]').forEach((button) => {
    button.addEventListener('click', () => setServerlessMode(button.dataset.serverlessView));
  });

  const initialView = window.location.hash.slice(1) === 'serverless' ? 'serverless' : 'monolith';
  setMonolithTab('overview');
  setServerlessMode('diagram');
  setView(initialView, false, false);
  applyLanguage();
  applyTheme();

})();
