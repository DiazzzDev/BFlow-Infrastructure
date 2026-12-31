# Declarative one-time migration of the resources discovered with AWS CLI on
# 2026-10-13. `terraform plan` only proposes these imports; no AWS change occurs
# until an explicitly reviewed `terraform apply` is run.

import {
  to = aws_vpc.main
  id = "vpc-0c3e7f7b0f0cde963"
}
import {
  to = aws_internet_gateway.main
  id = "igw-0052a99e5fc467e7e"
}
import {
  to = aws_subnet.public[0]
  id = "subnet-0aefb190025e52ca5"
}
import {
  to = aws_subnet.public[1]
  id = "subnet-0ee5ca623cb6e2dfd"
}
import {
  to = aws_subnet.private[0]
  id = "subnet-0992ce98bf4a0f5b5"
}
import {
  to = aws_subnet.private[1]
  id = "subnet-0a1c8ef1daf6b0262"
}
import {
  to = aws_route_table.public
  id = "rtb-084d1e38cf85f9fab"
}
import {
  to = aws_route_table.private[0]
  id = "rtb-0f1f1a80924f141be"
}
import {
  to = aws_route_table.private[1]
  id = "rtb-0e5aad8e6b49ce049"
}
import {
  to = aws_route_table_association.public[0]
  id = "subnet-0aefb190025e52ca5/rtb-084d1e38cf85f9fab"
}
import {
  to = aws_route_table_association.public[1]
  id = "subnet-0ee5ca623cb6e2dfd/rtb-084d1e38cf85f9fab"
}
import {
  to = aws_route_table_association.private[0]
  id = "subnet-0992ce98bf4a0f5b5/rtb-0f1f1a80924f141be"
}
import {
  to = aws_route_table_association.private[1]
  id = "subnet-0a1c8ef1daf6b0262/rtb-0e5aad8e6b49ce049"
}
import {
  to = aws_security_group.ecs
  id = "sg-0dece90a78603bec5"
}

import {
  to = aws_ecr_repository.backend
  id = "bflow-backend"
}
import {
  to = aws_cloudwatch_log_group.application
  id = "/ecs/bflow"
}
import {
  to = aws_cloudwatch_log_group.dns_sync
  id = "/aws/lambda/bflow-dns-sync"
}
import {
  to = aws_ecs_cluster.main
  id = "bflow-cluster"
}

import {
  to = aws_s3_bucket.files
  id = "bflow-files-dev"
}
import {
  to = aws_s3_bucket_public_access_block.files
  id = "bflow-files-dev"
}
import {
  to = aws_s3_bucket_ownership_controls.files
  id = "bflow-files-dev"
}
import {
  to = aws_s3_bucket_server_side_encryption_configuration.files
  id = "bflow-files-dev"
}
import {
  to = aws_s3_bucket_versioning.files
  id = "bflow-files-dev"
}
import {
  to = aws_s3_bucket_lifecycle_configuration.files
  id = "bflow-files-dev"
}
import {
  to = aws_s3_bucket_cors_configuration.files[0]
  id = "bflow-files-dev"
}

import {
  to = aws_secretsmanager_secret.database
  id = "arn:aws:secretsmanager:us-east-1:865614240420:secret:bflow/database-fGbrRD"
}
import {
  to = aws_secretsmanager_secret.wompi
  id = "arn:aws:secretsmanager:us-east-1:865614240420:secret:bflow/wompi-BNx49c"
}
import {
  to = aws_secretsmanager_secret.firebase
  id = "arn:aws:secretsmanager:us-east-1:865614240420:secret:bflow/firebase-P54NuB"
}
import {
  to = aws_budgets_budget.monthly
  id = "865614240420:bflow-monthly-budget"
}

import {
  to = aws_sqs_queue.ocr_requests
  id = "https://sqs.us-east-1.amazonaws.com/865614240420/bflow-receipt-ocr-requests"
}
import {
  to = aws_sqs_queue.ocr_requests_dlq
  id = "https://sqs.us-east-1.amazonaws.com/865614240420/bflow-receipt-ocr-requests-dlq"
}
import {
  to = aws_sqs_queue.ocr_results
  id = "https://sqs.us-east-1.amazonaws.com/865614240420/bflow-receipt-ocr-results"
}
import {
  to = aws_sqs_queue.ocr_results_dlq
  id = "https://sqs.us-east-1.amazonaws.com/865614240420/bflow-receipt-ocr-results-dlq"
}
import {
  to = aws_sns_topic.ocr_results
  id = "arn:aws:sns:us-east-1:865614240420:bflow-receipt-ocr-results"
}
import {
  to = aws_sns_topic_subscription.ocr_results
  id = "arn:aws:sns:us-east-1:865614240420:bflow-receipt-ocr-results:7b36abeb-2eda-4bd8-be6e-a9e90f447bb1"
}
import {
  to = aws_sqs_queue_policy.ocr_results
  id = "https://sqs.us-east-1.amazonaws.com/865614240420/bflow-receipt-ocr-results"
}

import {
  to = aws_iam_role.ecs_execution
  id = "bflow-ecs-task-execution-role"
}
import {
  to = aws_iam_role.ecs_task
  id = "bflow-ecs-task-role"
}
import {
  to = aws_iam_role.textract_sns
  id = "bflow-textract-sns-publisher"
}
import {
  to = aws_iam_role.github_actions
  id = "bflow-github-actions-role"
}
import {
  to = aws_iam_openid_connect_provider.github
  id = "arn:aws:iam::865614240420:oidc-provider/token.actions.githubusercontent.com"
}
import {
  to = aws_iam_role_policy.ecs_execution_secrets
  id = "bflow-ecs-task-execution-role:bflow-secrets-access"
}
import {
  to = aws_iam_role_policy.ecs_task_ocr
  id = "bflow-ecs-task-role:receipt-ocr-messaging-policy"
}
import {
  to = aws_iam_role_policy.ecs_task_s3
  id = "bflow-ecs-task-role:s3-access-policy"
}
import {
  to = aws_iam_role_policy.textract_publish
  id = "bflow-textract-sns-publisher:publish-to-ocr-results-topic"
}
import {
  to = aws_iam_role_policy.github_actions_deploy
  id = "bflow-github-actions-role:bflow-github-deploy-policy"
}
import {
  to = aws_iam_role_policy_attachment.ecs_execution_managed
  id = "bflow-ecs-task-execution-role/arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}
