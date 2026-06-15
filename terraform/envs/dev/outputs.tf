locals {
  frontend_host = var.domain_name == null ? null : (
    trimspace(var.static_subdomain) == "" ? var.domain_name : "${var.static_subdomain}.${var.domain_name}"
  )
  transaction_service_key = contains(keys(var.ecs_services), "transaction-service") ? "transaction-service" : (
    contains(keys(var.ecs_services), "transaction") ? "transaction" : null
  )
  frontend_url               = local.frontend_host != null ? "https://${local.frontend_host}" : (module.edge.cloudfront_domain_name != null ? "https://${module.edge.cloudfront_domain_name}" : null)
  alb_http_url               = "http://${module.compute.alb_dns_name}"
  alb_custom_domain_url      = module.edge.alb_custom_domain != null && var.alb_acm_certificate_arn != null ? "https://${module.edge.alb_custom_domain}" : null
  alb_https_url              = local.alb_custom_domain_url
  alb_base_url               = local.alb_https_url != null ? local.alb_https_url : local.alb_http_url
  api_base_url               = module.edge.api_custom_domain != null ? "https://${module.edge.api_custom_domain}" : module.edge.api_endpoint
  cognito_issuer_url         = "https://cognito-idp.${var.region}.amazonaws.com/${module.cognito.user_pool_id}"
  cognito_jwks_url           = "${local.cognito_issuer_url}/.well-known/jwks.json"
  cognito_hosted_ui_base_url = "https://${module.cognito.user_pool_client_domain}.auth.${var.region}.amazoncognito.com"
}

# -------------- #
# Cognito module #
# -------------- #
output "cognito_user_pool_id" {
  value       = module.cognito.user_pool_id
  description = "Cognito User Pool ID."
}

output "cognito_user_pool_client_id" {
  value       = module.cognito.user_pool_client_id
  description = "Cognito User Pool app client ID."
}

output "cognito_user_pool_domain_name" {
  value       = module.cognito.user_pool_client_domain
  description = "Cognito hosted UI domain prefix."
}

output "cognito_admin_group_name" {
  #  value       = module.cognito.admin_group_name.name
  value       = module.cognito.admin_group_name
  description = "Cognito admin group name."
}

output "cognito_users_group_name" {
  value       = module.cognito.users_group_name
  description = "Cognito agent/users group name."
}

output "cognito_post_confirmation_lambda_arn" {
  value       = module.cognito.post_confirmation_lambda_arn
  description = "Post-confirmation Lambda ARN."
}

output "cognito_region" {
  value       = var.region
  description = "AWS region used by Cognito and the frontend app."
}

output "cognito_issuer_url" {
  value       = local.cognito_issuer_url
  description = "JWT issuer URL for backend token validation."
}

output "cognito_jwks_url" {
  value       = local.cognito_jwks_url
  description = "JWKS URL for backend token validation."
}

output "cognito_hosted_ui_base_url" {
  value       = local.cognito_hosted_ui_base_url
  description = "Base URL for the Cognito hosted UI."
}

output "cognito_callback_urls" {
  value       = var.callback_urls
  description = "Configured Cognito callback URLs."
}

output "cognito_logout_urls" {
  value       = var.logout_urls
  description = "Configured Cognito logout URLs."
}

output "backend_auth_config" {
  value = {
    region       = var.region
    user_pool_id = module.cognito.user_pool_id
    client_id    = module.cognito.user_pool_client_id
    issuer_url   = local.cognito_issuer_url
    jwks_url     = local.cognito_jwks_url
    admin_group  = module.cognito.admin_group_name
    agent_group  = module.cognito.users_group_name
  }
  description = "Post-deploy auth config values for backend services."
}

# -------------- #
# App access     #
# -------------- #
output "vpc_id" {
  value       = module.network.vpc_id
  description = "VPC ID."
}

output "frontend_url" {
  value       = local.frontend_url
  description = "Frontend URL, preferring the configured DNS name and falling back to CloudFront."
}

output "alb_dns_name" {
  value       = module.compute.alb_dns_name
  description = "ALB DNS name."
}

output "alb_custom_domain" {
  value       = module.edge.alb_custom_domain
  description = "ALB custom domain."
}

output "alb_http_url" {
  value       = local.alb_http_url
  description = "Direct public HTTP URL for the ALB."
}

output "alb_https_url" {
  value       = local.alb_https_url
  description = "Preferred public HTTPS URL for the ALB when an ALB custom domain and certificate are configured."
}

output "alb_base_url" {
  value       = local.alb_base_url
  description = "Direct public ALB base URL, preferring HTTPS when available."
}

output "cloudfront_domain_name" {
  value       = module.edge.cloudfront_domain_name
  description = "CloudFront domain name."
}

output "api_endpoint" {
  value       = module.edge.api_endpoint
  description = "API Gateway endpoint."
}

output "api_custom_domain" {
  value       = module.edge.api_custom_domain
  description = "API custom domain."
}

output "api_base_url" {
  value       = local.api_base_url
  description = "Base URL to use for API clients, preferring the custom domain when enabled."
}

output "user_service_url" {
  value       = "${local.api_base_url}/api/admin/users"
  description = "Direct user-service endpoint for admin user operations through API Gateway/custom domain."
}

output "llm_service_url" {
  value       = "${local.api_base_url}/v1/chat/intent"
  description = "Direct llm-service endpoint for chat intent classification through API Gateway/custom domain."
}

output "user_service_base_url" {
  value       = local.api_base_url
  description = "Base URL for frontend user-service config."
}

output "llm_service_base_url" {
  value       = local.api_base_url
  description = "Base URL for frontend llm-service config."
}

output "client_service_url" {
  value       = local.api_base_url
  description = "Base URL for frontend client-service config."
}

output "transaction_service_url" {
  value       = "${local.alb_base_url}/transaction"
  description = "Direct ALB URL for the transaction service path."
}

output "logging_service_url" {
  value       = "${local.alb_base_url}/logging"
  description = "Direct ALB URL for the logging service path."
}

output "llm_chat_intent_url" {
  value       = "${local.alb_base_url}/v1/chat/intent"
  description = "Direct ALB URL for the llm-service chat intent endpoint."
}

output "static_bucket_name" {
  value       = module.edge.static_bucket_name
  description = "Static assets bucket name."
}

output "frontend_runtime_config" {
  value = {
    userServiceUrl          = local.api_base_url
    llmServiceUrl           = local.api_base_url
    clientServiceUrl      = local.api_base_url
    awsRegion               = var.region
    cognitoUserPoolId       = module.cognito.user_pool_id
    cognitoUserPoolClientId = module.cognito.user_pool_client_id
  }
  description = "Values to place in frontend/public/config.json after deployment."
}

output "frontend_runtime_config_json" {
  value = jsonencode({
    userServiceUrl          = local.api_base_url
    llmServiceUrl           = local.api_base_url
    clientServiceUrl      = local.api_base_url
    awsRegion               = var.region
    cognitoUserPoolId       = module.cognito.user_pool_id
    cognitoUserPoolClientId = module.cognito.user_pool_client_id
  })
  description = "JSON string version of the frontend runtime config."
}

output "rds_client_service_secret_arn" {
  value       = aws_secretsmanager_secret.rds_credentials.arn
  description = "Secrets Manager ARN containing the client-service RDS credentials."
}

# --------------- #
# Compute module  #
# --------------- #
output "ecs_cluster_name" {
  value       = module.compute.ecs_cluster_name
  description = "ECS cluster name."
}

output "ecs_service_names" {
  value       = module.compute.ecs_service_names
  description = "Deployed ECS service names."
}

output "transaction_service_name" {
  value       = local.transaction_service_key != null ? "${local.name_prefix}-${local.transaction_service_key}" : null
  description = "ECS service name for the transaction service when configured."
}

output "transaction_service_log_group" {
  value       = local.transaction_service_key != null ? "/ecs/${local.name_prefix}/${local.transaction_service_key}" : null
  description = "CloudWatch log group for the transaction service when configured."
}

# --------------- #
# Storage module  #
# --------------- #
output "sftp_bucket_name" {
  value       = module.storage.sftp_bucket_name
  description = "SFTP bucket name."
}

output "backup_bucket_name" {
  value       = module.storage.backup_bucket_name
  description = "Backup bucket name."
}

output "transaction_s3_prefix" {
  value       = var.transaction_s3_prefix
  description = "S3 key prefix used for transaction ingestion files."
}

# --------------- #
# Database module #
# --------------- #
output "rds_endpoint" {
  value       = module.database.rds_endpoint
  description = "RDS endpoint."
}

output "transaction_db_name" {
  value       = var.rds_db_name
  description = "Database name used by the transaction service."
}

output "transaction_db_username" {
  value       = var.rds_username
  description = "Database username used by the transaction service."
}

output "redis_endpoint" {
  value       = module.database.redis_primary_endpoint
  description = "Redis primary endpoint."
}

output "redis_reader_endpoint" {
  value       = module.database.redis_reader_endpoint
  description = "Redis reader endpoint."
}

# ---------------- #
# Messaging module #
# ---------------- #
output "sqs_queue_name" {
  value       = module.messaging.sqs_queue_name
  description = "Primary SQS queue name."
}

output "sqs_queue_url" {
  value       = module.messaging.sqs_queue_url
  description = "Primary SQS queue URL."
}

output "sqs_queue_arn" {
  value       = module.messaging.sqs_queue_arn
  description = "Primary SQS queue ARN."
}

output "sftp_fetch_schedule_rule_name" {
  value       = var.enable_sftp_bastion && var.transaction_sqs_enabled ? "${local.name_prefix}-sftp-fetch-schedule" : null
  description = "EventBridge rule that schedules bastion SFTP fetches when enabled."
}

output "s3_object_created_rule_name" {
  value       = var.transaction_s3_enabled && var.transaction_sqs_enabled ? "${local.name_prefix}-s3-object-created" : null
  description = "EventBridge rule that routes S3 object-created events to SQS when enabled."
}

output "sqs_dlq_name" {
  value       = module.messaging.sqs_dlq_name
  description = "SQS dead-letter queue name."
}

# -------------- #
# Ops / access   #
# -------------- #
output "cloudtrail_bucket_name" {
  value       = module.ops.cloudtrail_bucket_name
  description = "CloudTrail bucket name when enabled."
}

# --- Logging Service ---
# Paste these values into backend/logging-service/.env after terraform apply

# output "logging_sqs_queue_url" {
#   description = "Queue 1 URL — set as SQS_QUEUE_URL in the logging service .env"
#   value       = module.audit_queue.queue_url
# }

# output "logging_db_queue_url" {
#   description = "Queue 2 URL — set as SQS_DB_QUEUE_URL in the logging service .env"
#   value       = module.logging_db_queue.queue_url
# }

output "bastion_public_ip" {
  value       = module.bastion.public_ip
  description = "Bastion public IP when bastion is enabled."
}

output "bastion_instance_id" {
  value       = module.bastion.instance_id
  description = "Bastion EC2 instance ID when bastion is enabled."
}

output "sftp_bastion_private_ip" {
  value       = module.bastion.sftp_bastion_private_ip
  description = "SFTP-fetch bastion private IP when enabled."
}

output "sftp_bastion_key_secret_arn" {
  value       = module.bastion.sftp_bastion_key_secret_arn
  description = "Secrets Manager ARN for the SFTP-fetch bastion private key."
}