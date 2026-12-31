(() => {
  const root = document.documentElement;
  const themeKey = 'bflow-architecture-theme';
  const languageKey = 'bflow-architecture-language';
  const media = window.matchMedia('(prefers-color-scheme: dark)');

  const copy = {
    en: {
      'document.title': 'BFlow Infrastructure documentation',
      'document.description': 'BFlow infrastructure architecture: production ECS and Go Lambda entrypoints.',
      'a11y.skip': 'Skip to documentation', 'a11y.viewNavigation': 'Architecture view',
      'a11y.deploymentModel': 'Deployment model', 'a11y.language': 'Language', 'a11y.legend': 'Diagram legend',
      'a11y.diagramControls': 'Diagram controls', 'a11y.serverlessView': 'Serverless view mode',
      'a11y.monolithDiagram': 'Monolith architecture diagram', 'a11y.serverlessDiagram': 'Serverless architecture diagram', 'a11y.serverlessInventory': 'Serverless Lambda inventory',
      'a11y.inventoryStatus': 'Inventory status legend', 'a11y.ocrSteps': 'Receipt OCR steps',
      'a11y.zoomIn': 'Zoom in', 'a11y.zoomOut': 'Zoom out', 'a11y.zoomReset': 'Reset zoom',
      'a11y.theme': 'Color theme', 'language.es': 'Spanish', 'language.en': 'English',
      'tabs.monolith': 'Monolith', 'tabs.serverless': 'Serverless', 'header.openStudio': 'Open Studio', 'header.studioShort': 'Studio',
      'theme.auto': 'Auto', 'theme.light': 'Light', 'theme.dark': 'Dark',
      'page.title.monolith': 'BFlow ECS monolith architecture',
      'page.subtitle.monolith': 'Production ECS topology, network boundaries and release path.',
      'page.title.serverless': 'BFlow Serverless architecture',
      'page.subtitle.serverless': 'Go Lambda entrypoints, triggers and data flow.',
      'status.verified': 'Verified', 'status.pending': 'Pending', 'status.shared': 'Optional',
      'monolith.diagramTitle': 'Monolith ECS production topology',
      'monolith.svgTitle': 'BFlow monolith on AWS ECS',
      'monolith.svgDesc': 'Web and mobile clients resolve the service through proxied Cloudflare DNS and send HTTPS through the internet gateway to ECS. Two Fargate tasks use Cognito, Secrets Manager, CloudWatch, S3, SQS, Textract, SNS and SES. GitHub Actions deploys through OIDC and ECR; EventBridge and Lambda update the Cloudflare task record.',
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
    },
    es: {
      'document.title': 'BFlow Documentación de infraestructura',
      'document.description': 'Arquitectura de infraestructura BFlow: ECS en producción y entrypoints Lambda Go.',
      'a11y.skip': 'Saltar al contenido', 'a11y.viewNavigation': 'Vista de arquitectura',
      'a11y.deploymentModel': 'Modelo de despliegue', 'a11y.language': 'Idioma', 'a11y.legend': 'Leyenda del diagrama',
      'a11y.diagramControls': 'Controles del diagrama', 'a11y.serverlessView': 'Vista Serverless',
      'a11y.monolithDiagram': 'Diagrama de arquitectura monolítica', 'a11y.serverlessDiagram': 'Diagrama de arquitectura Serverless', 'a11y.serverlessInventory': 'Inventario de Lambdas Serverless',
      'a11y.inventoryStatus': 'Leyenda de estado del inventario', 'a11y.ocrSteps': 'Pasos del OCR de recibos',
      'a11y.zoomIn': 'Acercar', 'a11y.zoomOut': 'Alejar', 'a11y.zoomReset': 'Restablecer zoom',
      'a11y.theme': 'Tema de color', 'language.es': 'Español', 'language.en': 'Inglés',
      'tabs.monolith': 'Monolith', 'tabs.serverless': 'Serverless', 'header.openStudio': 'Abrir Studio', 'header.studioShort': 'Studio',
      'theme.auto': 'Auto', 'theme.light': 'Claro', 'theme.dark': 'Oscuro',
      'page.title.monolith': 'BFlow Arquitectura monolítica en ECS',
      'page.subtitle.monolith': 'Topología ECS de producción, red y ruta de despliegue.',
      'page.title.serverless': 'BFlow Arquitectura Serverless',
      'page.subtitle.serverless': 'Lambdas Go, disparadores y flujo de datos.',
      'status.verified': 'Verificado', 'status.pending': 'Pendiente', 'status.shared': 'Opcional',
      'monolith.diagramTitle': 'Monolito, topología ECS de producción',
      'monolith.svgTitle': 'Monolito BFlow en AWS ECS',
      'monolith.svgDesc': 'Web y móvil consultan el DNS proxy de Cloudflare y envían HTTPS por el internet gateway hasta ECS. Dos tareas Fargate usan Cognito, Secrets Manager, CloudWatch, S3, SQS, Textract, SNS y SES. GitHub Actions despliega mediante OIDC y ECR; EventBridge y Lambda actualizan el registro de la tarea en Cloudflare.',
      'monolith.awsCloud': 'Nube de AWS', 'monolith.region': 'Región us-east-1', 'monolith.vpc': 'VPC 10.0.0.0/16',
      'monolith.publicSubnets': 'Subredes públicas 2 AZ', 'monolith.privateSubnets': 'Subredes privadas sin ruta IGW',
      'monolith.clients': 'Web y móvil', 'monolith.clientsRole': 'Cliente HTTPS',
      'monolith.cloudflare': 'Proxy Cloudflare', 'monolith.cloudflareRole': 'HTTPS; A apunta a tarea',
      'monolith.supabase': 'Base de Supabase', 'monolith.supabaseRole': 'PostgreSQL externo',
      'monolith.gateway': 'Internet gateway', 'monolith.gatewayRole': 'Ruta pública',
      'monolith.fargate': 'Tareas Fargate', 'monolith.fargateRole': 'API BFlow 2 AZ',
      'monolith.privateA': 'Privada A, AZ A', 'monolith.privateAAddress': '10.0.10.0/24, sin NAT',
      'monolith.privateB': 'Privada B, AZ B', 'monolith.privateBAddress': '10.0.20.0/24, sin NAT',
      'monolith.rds': 'RDS opcional', 'monolith.rdsRole': 'Supabase es el predeterminado', 'monolith.regionalServices': 'Servicios regionales',
      'monolith.cognito': 'Cognito', 'monolith.secrets': 'Secrets Manager', 'monolith.cloudwatch': 'CloudWatch',
      'monolith.s3': 'Archivos S3', 'monolith.sqs': 'SQS', 'monolith.textract': 'Textract', 'monolith.sns': 'SNS',
      'monolith.ses': 'SES', 'monolith.xray': 'AWS X-Ray', 'monolith.budgets': 'Presupuestos',
      'monolith.releaseTitle': 'CI/CD y sincronización DNS de tareas', 'monolith.github': 'GitHub Actions',
      'monolith.githubRole': 'Push, CI, despliegue', 'monolith.oidc': 'IAM OIDC', 'monolith.oidcRole': 'Rol limitado',
      'monolith.ecr': 'Amazon ECR', 'monolith.ecrRole': 'Imagen, SHA del commit',
      'monolith.ecs': 'Clúster ECS', 'monolith.ecsRole': 'Servicio Fargate',
      'monolith.eventbridge': 'EventBridge', 'monolith.eventbridgeRole': 'Evento RUNNING',
      'monolith.dnsLambda': 'Lambda DNS', 'monolith.dnsLambdaRole': 'Actualiza registro A',
      'monolith.dns': 'Cloudflare', 'monolith.dnsRole': 'DNS',
      'monolith.ocrTitle': 'OCR de recibos con S3 y Textract',
      'monolith.ocr1Title': 'Subir', 'monolith.ocr1': 'ECS guarda la imagen del recibo en S3 privado.',
      'monolith.ocr2Title': 'Encolar solicitud', 'monolith.ocr2': 'La app envía el ID del recibo a SQS cifrado.',
      'monolith.ocr3Title': 'Iniciar análisis', 'monolith.ocr3': 'Un worker inicia el análisis asíncrono del gasto.',
      'monolith.ocr4Title': 'Analizar', 'monolith.ocr4': 'Textract lee el objeto desde S3.',
      'monolith.ocr5Title': 'Notificar', 'monolith.ocr5': 'SNS envía la finalización a la cola de resultados.',
      'monolith.ocr6Title': 'Guardar resultado', 'monolith.ocr6': 'ECS guarda los campos extraídos para revisión.',
      'inventory.heading': 'Arquitectura Serverless con Lambda', 'inventory.count': '34 entrypoints del repositorio',
      'inventory.tableTitle': 'Entrypoints Lambda',
      'serverlessView.diagram': 'Diagrama', 'serverlessView.table': 'Tabla', 'serverlessView.both': 'Ambos',
      'serverless.diagramTitle': 'Ejecución Serverless e integraciones',
      'serverless.legendHttp': 'HTTPS y rutas API', 'serverless.legendAsync': 'Eventos asíncronos, colas y DLQ', 'serverless.legendData': 'PostgreSQL mediante Supavisor', 'serverless.legendExternal': 'Integración externa',
      'serverless.svgTitle': 'Ejecución Serverless de BFlow',
      'serverless.svgDesc': 'Clientes web y móvil llaman a API Gateway. Un authorizer Lambda valida JWT de Cognito y protege las rutas; legal y algunas rutas de sesión son públicas. Las Lambdas de lectura y escritura usan Supavisor para PostgreSQL. Las escrituras de suscripciones llaman a Polar; sus webhooks firmados entran por Lambda Function URL y se deduplican. EventBridge permanece deshabilitado durante el corte y SQS envía los fallos a DLQ explícitas.',
      'serverless.clients': 'Web y móvil', 'serverless.clientsRole': 'Clientes HTTPS',
      'serverless.apiGateway': 'API Gateway', 'serverless.apiGatewayRole': 'HTTP API',
      'serverless.authorizer': 'Authorizer JWT', 'serverless.authorizerRole': 'Authorizer JWT de Cognito', 'serverless.authMechanism': 'Cookie o Bearer JWT',
      'serverless.polar': 'Polar', 'serverless.polarRole': 'Suscripciones',
      'serverless.functionUrl': 'Lambda Function URL', 'serverless.signedWebhook': 'Webhook firmado',
      'serverless.publicGroup': 'Rutas públicas y de sesión', 'serverless.publicScope': 'Sesión, contacto y rutas legales',
      'serverless.apiLegalRoutes': 'GET documentos legales  NONE', 'serverless.apiContactRoutes': 'POST contacto  CUSTOM',
      'serverless.apiAuthSessionRoutes': 'Sesión/password  CUSTOM', 'serverless.apiAuthRestoreRoutes': 'Restore/logout  NONE',
      'serverless.readGroup': 'Funciones API de lectura', 'serverless.writeGroup': 'Funciones API de escritura',
      'serverless.supabase': 'Supabase', 'serverless.postgres': 'Base de datos PostgreSQL',
      'serverless.webhookLambda': 'bflow-subscription-webhooks', 'serverless.webhookRole': 'Eventos de suscripción Polar',
      'serverless.eventBridgeGroup': 'EventBridge Scheduler', 'serverless.scheduleTrigger': 'Cron configurados como DISABLED',
      'serverless.sqsGroup': 'Mapeos de eventos SQS', 'serverless.queueTrigger': 'Visibilidad, batch y DLQ abajo',
      'serverless.apiPlane': 'API HTTP e identidad', 'serverless.domainGroup': 'Dominios Lambda de API',
      'serverless.authRouteLabel': 'Rutas CUSTOM usan JWT de Cognito', 'serverless.cognitoKeys': 'JWKS del emisor',
      'serverless.jwksFlow': 'JWKS', 'serverless.invoke': 'Invocar',
      'serverless.eventBridgeRules2': 'Scheduler / 2 reglas', 'serverless.eventBridgeRules4': 'Scheduler / 4 reglas',
      'serverless.eventBridgeRules1': 'Scheduler / 1 regla', 'serverless.eventBridgeRules3': 'Scheduler / 3 reglas',
      'serverless.publicLegal': 'bflow-legal  GET documentos  NONE',
      'serverless.publicContact': 'bflow-contact  POST contacto  CUSTOM',
      'serverless.publicAuth': 'bflow-auth',
      'serverless.publicAuthSession': 'sesión/password CUSTOM', 'serverless.publicAuthRestore': 'restore/logout NONE',
      'serverless.readScopes': 'Lecturas de cuenta y finanzas', 'serverless.readRoutes': 'CUSTOM por defecto; planes públicos',
      'serverless.writeScopes': 'Finanzas e integraciones', 'serverless.writeRoutes': 'CUSTOM; callback Gmail público',
      'serverless.polarBand': 'Suscripciones y webhooks Polar', 'serverless.polarApi': 'API saliente: checkout, portal, cancelar',
      'serverless.polarCaller': 'Llamada desde bflow-subscriptions-write',
      'serverless.webhookVerify': 'Validar HMAC; timestamp máx. 5 min',
      'serverless.webhookIdempotency': 'Idempotencia por ID de evento / txn DB',
      'serverless.authGranularity': 'Mantener bflow-auth separado para sesiones y bflow-contact por sus permisos SES. Agrupar bflow-legal solo con rutas públicas de lectura; no unirlo a dominios protegidos de lectura/escritura.',
      'serverless.dbPooler': 'Pooler Supavisor', 'serverless.dbPoolRole': 'TLS; pgxpool, máx. 1 por Lambda',
      'serverless.dbConnection': 'Conexión PostgreSQL agrupada',
      'serverless.jobBand': 'Jobs Lambda programados', 'serverless.jobGmail': '2 programaciones; DISABLED',
      'serverless.jobMaintenance': '4 programaciones; DISABLED', 'serverless.jobRecurringState': '1 programación; DISABLED',
      'serverless.jobSubscriptions': '3 programaciones; DISABLED', 'serverless.jobTarget': 'Destino Lambda',
      'serverless.jobGmailDesc': 'Auto-sync y limpieza OAuth', 'serverless.jobMaintenanceDesc': 'Idempotencia y limpieza',
      'serverless.jobRecurringDesc': 'Transacciones pendientes', 'serverless.jobSubscriptionsDesc': 'Vencimientos y recordatorios',
      'serverless.scheduleCutover': 'DISABLED por migración: Gmail y suscripciones esperan habilitar Go o el corte final; recurrentes espera detener la programación ECS.',
      'serverless.queueBand': 'Entrega SQS y colas de mensajes fallidos', 'serverless.gmailQueueGroup': 'Procesamiento de Gmail',
      'serverless.ocrQueueGroup': 'OCR de recibos', 'serverless.subscriptionQueueGroup': 'Recordatorios de suscripción',
      'serverless.queueConsumer': 'Consumidor', 'serverless.queuePolicy': 'Visibilidad {seconds}s  Batch {batch}  Reintentos {retries}',
      'serverless.badgeVis900': 'Vis 900s', 'serverless.badgeVis180': 'Vis 180s', 'serverless.badgeVis360': 'Vis 360s',
      'serverless.badgeBatch1': 'Batch 1', 'serverless.badgeBatch2': 'Batch 2', 'serverless.badgeBatch5': 'Batch 5',
      'serverless.badgeMax5': 'Máx 5', 'serverless.badgeRetry5': 'Reint. 5', 'serverless.badge14d': '14d',
      'serverless.badgeVisibility': 'Tiempo de visibilidad', 'serverless.badgeRetries': 'Recepciones antes de DLQ',
      'serverless.scheduleDetails': 'Programaciones de EventBridge Scheduler', 'serverless.scheduleStateNote': 'Todas están DISABLED durante la migración: Gmail y suscripciones esperan habilitar los jobs Go, mantenimiento espera el corte final y recurrentes espera detener el cron de ECS.',
      'serverless.scheduleColLambda': 'Lambda', 'serverless.scheduleColJob': 'Job', 'serverless.scheduleColExpression': 'Expresión', 'serverless.scheduleColTimezone': 'Zona horaria / estado',
      'serverless.rateNoTimezone': 'Rate; sin zona horaria', 'serverless.disabled': 'Deshabilitado',
      'serverless.jobGmailAuto': 'Despachar sincronización automática de Gmail', 'serverless.jobGmailCleanup': 'Limpiar estados OAuth de Gmail vencidos',
      'serverless.jobIdempotency': 'Eliminar claves de idempotencia vencidas', 'serverless.jobWalletInvite': 'Vencer invitaciones de billetera',
      'serverless.jobStoredFiles': 'Eliminar archivos almacenados sin referencia', 'serverless.jobHardDelete': 'Eliminar cuentas elegibles definitivamente',
      'serverless.jobRecurring': 'Ejecutar transacciones recurrentes pendientes', 'serverless.jobFlagOverdue': 'Marcar suscripciones vencidas',
      'serverless.jobRenewalReminders': 'Enviar recordatorios de renovación', 'serverless.jobReconcilePolar': 'Conciliar checkout Polar pendiente',
      'serverless.queueDetails': 'Mapeos de eventos SQS', 'serverless.queueColName': 'Cola', 'serverless.queueColConsumer': 'Lambda consumidora', 'serverless.queueColPolicy': 'Entrega y reintentos',
      'serverless.queueGmailAutoPolicy': 'FIFO; visibilidad 900 s; DLQ tras 5 recepciones; batch 1; concurrencia máxima 5; retención 14 d.',
      'serverless.queueGmailImportPolicy': 'Estándar; visibilidad 900 s; DLQ tras 5 recepciones; batch 5; concurrencia máxima 5; retención 14 d.',
      'serverless.queueOcrRequestPolicy': 'Visibilidad 180 s; DLQ tras 5 recepciones; batch 5; ventana de batch 2 s.',
      'serverless.queueOcrResultPolicy': 'Visibilidad 360 s; DLQ tras 5 recepciones; batch 2; ventana de batch 2 s.',
      'serverless.queueRenewalPolicy': 'FIFO; visibilidad 180 s; DLQ tras 5 recepciones; batch 1; concurrencia máxima 5; retención 14 d.',
      'serverless.whenGmailAuto': 'Cada 10 minutos', 'serverless.whenGmailCleanup': 'Diario a las 03:20 (El Salvador)',
      'serverless.whenIdempotency': 'A las 00:00, 04:00, 08:00, 12:00, 16:00 y 20:00 UTC',
      'serverless.whenWalletInvite': 'Cada 12 minutos (UTC)', 'serverless.whenStoredFiles': 'Diario a las 00:00 y 12:00 UTC',
      'serverless.whenHardDelete': 'Diario a las 03:00 UTC', 'serverless.whenRecurring': 'Cada 5 minutos (UTC)',
      'serverless.whenEvery15Local': 'Cada 15 minutos (El Salvador)', 'serverless.whenRenewalReminders': 'Diario a las 06:30 (El Salvador)',
      'serverless.polarHistory': 'Polar gestiona suscripciones y webhooks; reemplazó la integración retirada de Wompi.',
      'inventory.filterStatus': 'Estado', 'inventory.filterTrigger': 'Trigger', 'inventory.filterSearch': 'Buscar',
      'inventory.filterAll': 'Todos', 'inventory.triggerHttp': 'HTTP API', 'inventory.triggerUrl': 'Function URL',
      'inventory.triggerEventBridge': 'EventBridge', 'inventory.triggerSqs': 'SQS',
      'inventory.searchPlaceholder': 'Entrypoint, Lambda o alcance', 'inventory.resultsLabel': '{visible} de {total} entrypoints',
      'inventory.noResults': 'Ningún entrypoint coincide con los filtros.',
      'inventory.colEntry': 'Entrypoint', 'inventory.colLambda': 'Lambda', 'inventory.colScope': 'Alcance',
      'inventory.colTrigger': 'Trigger', 'inventory.colStatus': 'Estado',
      'inventory.rows': [
        ['http','auth','bflow-auth','Inicio de sesión, refresh y cookies de sesión','HTTP API rutas de auth','api','pending'],
        ['http','authz','bflow-authz','Authorizer JWT de Cognito','API Gateway authorizer','api','pending'],
        ['http','budgets','bflow-budgets','Lecturas y resúmenes de presupuestos','API Gateway HTTP API','api','verified'],
        ['http','budgets-write','bflow-budgets-write','Crear, actualizar y eliminar presupuestos','API Gateway HTTP API','api','verified'],
        ['http','categories','bflow-categories','Listado de categorías','API Gateway HTTP API','api','verified'],
        ['http','categories-write','bflow-categories-write','Crear y actualizar categorías','API Gateway HTTP API','api','verified'],
        ['http','contact','bflow-contact','Formulario de contacto y envío de correo','API Gateway HTTP API','api','pending'],
        ['http','dashboard','bflow-dashboard','Resumen y actividad del panel','API Gateway HTTP API','api','verified'],
        ['http','expenses-write','bflow-expenses-write','CRUD de gastos e importación CSV','API Gateway HTTP API','api','verified'],
        ['http','files','bflow-files','Subida, lectura y eliminación de archivos de recibos','API Gateway HTTP API','api','verified'],
        ['http','gmail','bflow-gmail-write','Conexión, sincronización e importación Gmail','API Gateway HTTP API','api','pending'],
        ['http','incomes-write','bflow-incomes-write','Crear, actualizar y eliminar ingresos','API Gateway HTTP API','api','verified'],
        ['http','legal','bflow-legal','Documentos de términos y privacidad','API Gateway HTTP API','api','pending'],
        ['http','notifications','bflow-notifications','Notificaciones y rutas de dispositivos','API Gateway HTTP API','api','verified'],
        ['http','plans','bflow-plans','Catálogo de planes y límites','API Gateway HTTP API','api','verified'],
        ['http','receipts','bflow-receipts','Registros de recibos y solicitudes OCR','API Gateway HTTP API','api','verified'],
        ['http','recurring-crud','bflow-recurring-crud','CRUD de transacciones recurrentes','API Gateway HTTP API','api','verified'],
        ['http','subscriptions-write','bflow-subscriptions-write','API de Polar, planes, checkout, portal y cancelación','API Gateway HTTP API','api','verified'],
        ['http','transactions','bflow-transactions','Listado e historial de transacciones','API Gateway HTTP API','api','verified'],
        ['http','transfers','bflow-transfers','Historial de transferencias','API Gateway HTTP API','api','verified'],
        ['http','transfers-write','bflow-transfers-write','Crear transferencias','API Gateway HTTP API','api','verified'],
        ['http','users','bflow-users','Perfil, exportación y ciclo de vida de cuenta','API Gateway HTTP API','api','pending'],
        ['http','wallets','bflow-wallets','Billeteras, balances, miembros y actividad','API Gateway HTTP API','api','verified'],
        ['http','wallets-write','bflow-wallets-write','Billeteras, invitaciones y membresía','API Gateway HTTP API','api','verified'],
        ['url','subscription-webhooks','bflow-subscription-webhooks','Webhook de suscripción Polar','Lambda Function URL solicitud firmada','lambda','verified'],
        ['async','gmail-auto-sync','bflow-gmail-auto-sync','Consumidor de sincronización Gmail','SQS FIFO asignación de origen de eventos','sqs','pending'],
        ['async','gmail-import','bflow-gmail-import','Consumidor de importaciones Gmail','SQS lote de 5','sqs','pending'],
        ['async','gmail-jobs','bflow-gmail-jobs','Productor de auto-sync y limpieza OAuth','EventBridge cada 10 min y diario (desactivados)','eventbridge','pending'],
        ['async','maintenance','bflow-maintenance','Idempotencia, invitaciones, limpieza de archivos y baja','EventBridge 4 schedules (desactivados)','eventbridge','pending'],
        ['async','receipt-ocr-request','bflow-receipt-ocr-request','Iniciar análisis asíncrono Textract','SQS cola de solicitudes OCR','sqs','pending'],
        ['async','receipt-ocr-result','bflow-receipt-ocr-result','Guardar resultados Textract y notificar','SQS cola de resultados OCR','sqs','pending'],
        ['async','recurring','bflow-recurring','Procesador de cargos recurrentes','EventBridge cada 5 min (desactivado)','eventbridge','pending'],
        ['async','subscription-reminders','bflow-subscription-reminders','Envío de recordatorios de suscripción','SQS asignación de origen de eventos','sqs','pending'],
        ['async','subscriptions-jobs','bflow-subscriptions-jobs','Marcar vencidas, recordatorios y reconciliación','EventBridge 3 schedules (desactivados)','eventbridge','verified']
      ]
    }
  };

  function systemTheme() { return media.matches ? 'dark' : 'light'; }
  function readThemeChoice() {
    try {
      const saved = localStorage.getItem(themeKey);
      return saved === 'light' || saved === 'dark' ? saved : 'auto';
    } catch { return 'auto'; }
  }

  let themeChoice = readThemeChoice();
  let language = 'en';
  try {
    const savedLanguage = localStorage.getItem(languageKey);
    language = savedLanguage === 'es' || savedLanguage === 'en'
      ? savedLanguage
      : (navigator.language.toLowerCase().startsWith('es') ? 'es' : 'en');
  } catch {
    language = navigator.language.toLowerCase().startsWith('es') ? 'es' : 'en';
  }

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
    document.querySelectorAll('.language-button').forEach((button) => {
      button.setAttribute('aria-pressed', String(button.dataset.language === language));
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

  function setServerlessMode(mode) {
    const panel = document.getElementById('panel-serverless');
    if (!panel) return;
    panel.dataset.serverlessMode = mode;
    document.querySelectorAll('[data-serverless-view]').forEach((button) => {
      button.setAttribute('aria-pressed', String(button.dataset.serverlessView === mode));
    });
  }

  document.querySelectorAll('.language-button').forEach((button) => {
    button.addEventListener('click', () => {
      language = button.dataset.language;
      try { localStorage.setItem(languageKey, language); } catch { /* Storage can be disabled. */ }
      applyLanguage();
    });
  });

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
  setServerlessMode('diagram');
  setView(initialView, false, false);
  applyLanguage();
  applyTheme();
})();
