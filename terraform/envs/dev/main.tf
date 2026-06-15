# Resolve AZs dynamically from whichever region is configured in terraform.tfvars
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name_prefix                = "${var.project_name}-${var.environment}"
  effective_user_pool_name   = coalesce(var.user_pool_name, "${var.environment}-${var.user_pool_name_suffix}")
  effective_user_pool_domain = coalesce(var.user_pool_domain, "${var.environment}-${var.user_pool_domain_prefix}")
  effective_alb_host         = var.domain_name != null && var.alb_subdomain != null && trimspace(var.alb_subdomain) != "" ? "${var.alb_subdomain}.${var.domain_name}" : null
  effective_alb_base_url = (
    var.alb_acm_certificate_arn != null && local.effective_alb_host != null
    ? "https://${local.effective_alb_host}"
    : (
      module.compute.alb_https_listener_arn != null
      ? "https://${module.compute.alb_dns_name}"
      : "http://${module.compute.alb_dns_name}"
    )
  )
  default_service_environment = {
    ENV = var.environment
  }
  app_ports = distinct([for svc in values(var.ecs_services) : svc.container_port])
  tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
    }
  )
}

resource "aws_secretsmanager_secret" "rds_credentials" {
  name        = "${local.name_prefix}/rds/client-service"
  description = "RDS credentials for client-service"

  tags = local.tags
}

resource "aws_secretsmanager_secret_version" "rds_credentials" {
  secret_id = aws_secretsmanager_secret.rds_credentials.id
  secret_string = jsonencode({
    username = var.rds_username
    password = var.rds_password
  })
}

module "cognito" {
  source = "../../modules/cognito"

  user_pool_name             = local.effective_user_pool_name
  user_pool_domain           = local.effective_user_pool_domain
  cognito_groups             = var.cognito_groups
  sign_in_with_email_enabled = var.sign_in_with_email_enabled
  mfa_enabled                = var.mfa_enabled
  callback_urls              = var.callback_urls
  logout_urls                = var.logout_urls
  tags                       = local.tags
}

locals {
  ecs_services_with_runtime_env = {
    for name, svc in var.ecs_services :
    name => merge(
      svc,
      {
        environment = merge(
          local.default_service_environment,
          try(svc.environment, {}),
          contains(["client", "client-service"], name) ? {
            SPRING_DATASOURCE_URL      = "jdbc:postgresql://${module.database.rds_endpoint}:${var.rds_port}/${var.rds_db_name}"
            APP_CORS_ALLOWED_ORIGINS   = join(",", var.api_cors_allow_origins)
            VERIFICATION_EMAIL_ENABLED = tostring(var.verification_email_enabled)
            VERIFICATION_EMAIL_FROM    = var.verification_email_from
            VERIFICATION_BASE_URL      = var.verification_base_url
            VERIFICATION_EMAIL_REGION  = var.region
            SQS_QUEUE_URL              = module.logging_service_queue.sqs_queue_url
            APP_CORS_ALLOWED_ORIGINS   = "https://itsag2t4.com,https://www.itsag2t4.com,https://api.itsag2t4.com"
          } : {},
          contains(["user", "user-service"], name) ? {
            COGNITO_REGION              = var.region
            COGNITO_USER_POOL_ID        = module.cognito.user_pool_id
            COGNITO_USER_POOL_CLIENT_ID = module.cognito.user_pool_client_id
            SQS_QUEUE_URL               = module.logging_service_queue.sqs_queue_url
          } : {},
          contains(["transaction", "transaction-service"], name) ? {
            AUTH_MODE      = "jwt"
            DATABASE_URL   = "postgres://${var.rds_username}:${urlencode(var.rds_password)}@${module.database.rds_endpoint}:${var.rds_port}/${var.rds_db_name}?sslmode=require"
            OAUTH_JWKS_URL = local.cognito_jwks_url
            OAUTH_ISSUER   = local.cognito_issuer_url
            OAUTH_AUDIENCE = module.cognito.user_pool_client_id
            S3_ENABLED     = tostring(var.transaction_s3_enabled)
            S3_BUCKET      = module.storage.sftp_bucket_name
            S3_PREFIX      = var.transaction_s3_prefix
            SQS_ENABLED    = tostring(var.transaction_sqs_enabled)
            SQS_QUEUE_URL  = module.messaging.sqs_queue_url
            AWS_REGION     = var.region
            SSM_ENABLED    = tostring(var.enable_sftp_bastion)
            #Bastion instance id, so that SSM knows which instance to run script
            SSM_INSTANCE_ID = var.enable_sftp_bastion ? module.bastion.instance_id : ""
            #Enables SSM only when enable_sftp_bastion is true
            SSM_ENABLED    = tostring(var.enable_sftp_bastion)
            #Bastion instance id, so that SSM knows which instance to run script
            SSM_INSTANCE_ID = var.enable_sftp_bastion ? module.bastion.instance_id : ""
            # Logging service integration
            LOGGING_SQS_ENABLED   = "true"
            LOGGING_SQS_QUEUE_URL = module.logging_service_queue.sqs_queue_url
          } : {},
          contains(["logging", "logging-service"], name) ? {
            AWS_REGION       = var.region
            SQS_QUEUE_URL    = module.logging_service_queue.sqs_queue_url
            SQS_DB_QUEUE_URL = module.logging_db_queue.sqs_queue_url
          } : {}
        )
        secrets = merge(
          try(svc.secrets, {}),
          contains(["client", "client-service"], name) ? {
            SPRING_DATASOURCE_USERNAME = "${aws_secretsmanager_secret.rds_credentials.arn}:username::"
            SPRING_DATASOURCE_PASSWORD = "${aws_secretsmanager_secret.rds_credentials.arn}:password::"
          } : {}
        )
      }
    )
  }
}

module "network" {
  source = "../../modules/network"

  name_prefix                 = local.name_prefix
  tags                        = local.tags
  vpc_cidr                    = var.vpc_cidr
  azs                         = var.azs
  public_subnet_cidrs         = var.public_subnet_cidrs
  private_subnet_cidrs        = var.private_subnet_cidrs
  db_subnet_cidrs             = var.db_subnet_cidrs
  enable_nat_gateway          = var.enable_nat_gateway
  single_nat_gateway          = var.single_nat_gateway
  flow_logs_retention_in_days = var.flow_logs_retention_in_days
  interface_endpoints         = var.interface_endpoints
  gateway_endpoints           = var.gateway_endpoints
}

module "security" {
  source = "../../modules/security"

  name_prefix           = local.name_prefix
  tags                  = local.tags
  vpc_id                = module.network.vpc_id
  allowed_cidrs         = var.allowed_cidrs
  allowed_ssh_cidrs     = var.allowed_ssh_cidrs
  app_ports             = local.app_ports
  rds_port              = var.rds_port
  redis_port            = var.redis_port
  kms_key_admin_arns    = var.kms_key_admin_arns
  kms_key_user_arns     = var.kms_key_user_arns
  enable_ecs_s3_access  = var.transaction_s3_enabled
  ecs_s3_bucket_name    = module.storage.sftp_bucket_name
  enable_ecs_sqs_access = true
  ecs_execution_secretsmanager_secret_arns = [
    aws_secretsmanager_secret.rds_credentials.arn
  ]
  ecs_sqs_queue_arns = [
    module.messaging.sqs_queue_arn,
    module.logging_service_queue.sqs_queue_arn,
    module.logging_db_queue.sqs_queue_arn
  ]
  logging_db_sqs_queue_arn = module.logging_db_queue.sqs_queue_arn
  bastion_s3_bucket      = module.storage.sftp_bucket_name
  bastion_s3_prefix      = var.transaction_s3_prefix
  enable_eventbridge_ssm = var.enable_sftp_bastion
}

# Queue 1: receives raw log events from other services (Client, Agent, Transaction)
module "logging_service_queue" {
  source = "../../modules/messaging"

  name_prefix        = "${local.name_prefix}-logging-service"
  tags               = local.tags
  sqs_queue_name     = "crm-logging-service-queue"
  event_rule_enabled = var.event_rule_enabled
  event_rule_pattern = var.event_rule_pattern
  route53_zone_id    = module.edge.route53_zone_id
  sqs_kms_key_arn    = module.security.kms_sqs_key_arn
}

# Queue 2: receives formatted AuditLog entries from the logging service.
# Lambda is triggered by this queue to write to RDS.
# visibility_timeout_seconds must be >= 6x the Lambda timeout (see logging_lambda below).
module "logging_db_queue" {
  source = "../../modules/messaging"

  name_prefix                = "${local.name_prefix}-logging-db"
  tags                       = local.tags
  sqs_queue_name             = "crm-logging-db-queue"
  event_rule_enabled         = var.event_rule_enabled
  event_rule_pattern         = var.event_rule_pattern
  route53_zone_id            = module.edge.route53_zone_id
  sqs_kms_key_arn            = module.security.kms_sqs_key_arn
  visibility_timeout_seconds = 180
}

module "logging_database" {
  source = "../../modules/database"

  name_prefix              = "${local.name_prefix}-logging"
  tags                     = local.tags
  db_subnet_ids            = module.network.db_subnet_ids
  rds_sg_id                = module.security.rds_sg_id
  redis_sg_id              = module.security.redis_sg_id
  rds_engine               = var.rds_engine
  rds_engine_version       = var.rds_engine_version
  rds_instance_class       = var.rds_instance_class
  rds_allocated_storage    = var.rds_allocated_storage
  rds_db_name              = "loggingdb"
  rds_username             = var.rds_username
  rds_password             = var.rds_password
  rds_port                 = var.rds_port
  rds_backup_retention     = var.rds_backup_retention
  rds_multi_az             = var.rds_multi_az
  rds_deletion_protection  = var.rds_deletion_protection
  rds_skip_final_snapshot  = var.rds_skip_final_snapshot
  rds_kms_key_arn          = module.security.kms_rds_key_arn
  redis_node_type          = var.redis_node_type
  redis_engine_version     = var.redis_engine_version
  redis_num_cache_clusters = var.redis_num_cache_clusters
  redis_port               = var.redis_port
  redis_auth_token         = var.redis_auth_token
  redis_multi_az           = var.redis_multi_az
  redis_kms_key_arn        = module.security.kms_rds_key_arn
}

# S3 bucket that holds Lambda deployment artifacts.
# force_destroy lets Terraform delete the bucket (and its contents) on terraform destroy.
resource "aws_s3_bucket" "lambda_artifacts" {
  bucket        = "${local.name_prefix}-lambda-artifacts"
  force_destroy = true
  tags          = local.tags
}

# Upload the pre-built DB-writer zip from lambda/lambda-build/.
# etag triggers a re-upload whenever the zip changes.
resource "aws_s3_object" "logging_db_writer" {
  bucket = aws_s3_bucket.lambda_artifacts.bucket
  key    = "logging/db-writer.zip"
  source = "${path.module}/../../../../lambda/lambda-build/db-writer.zip"
  etag   = filemd5("${path.module}/../../../../lambda/lambda-build/db-writer.zip")
}

# Lambda DB writer — triggered by Queue 2, writes AuditLog entries to RDS.
module "logging_lambda" {
  source = "../../modules/lambda"
  name   = "crm-audit-log-db-writer"

  sqs_trigger_arn = module.logging_db_queue.sqs_queue_arn
  lambda_role_arn = module.security.lambda_db_writer_role_arn

  # Resolved from the S3 resources above — no manual upload needed.
  lambda_s3_bucket = aws_s3_bucket.lambda_artifacts.bucket
  lambda_s3_key    = aws_s3_object.logging_db_writer.key

  db_secret_arn = "*"

  subnet_ids         = module.network.private_subnet_ids
  security_group_ids = [module.security.lambda_sg_id]

  db_host         = module.logging_database.rds_endpoint
  db_username     = var.rds_username
  db_password     = var.rds_password
  logging_db_name = "loggingdb"
}

module "storage" {
  source = "../../modules/storage"

  name_prefix            = local.name_prefix
  tags                   = local.tags
  private_subnet_ids     = module.network.private_subnet_ids
  efs_sg_id              = module.security.efs_sg_id
  s3_kms_key_arn         = module.security.kms_s3_key_arn
  sftp_bucket_name       = var.sftp_bucket_name
  backup_bucket_name     = var.backup_bucket_name
  enable_s3_eventbridge  = var.transaction_s3_enabled
  enable_model_store_efs = anytrue([for svc in values(var.ecs_services) : coalesce(try(svc.model_store_enabled, null), false)])
}

module "database" {
  source = "../../modules/database"

  name_prefix              = local.name_prefix
  tags                     = local.tags
  db_subnet_ids            = module.network.db_subnet_ids
  rds_sg_id                = module.security.rds_sg_id
  redis_sg_id              = module.security.redis_sg_id
  rds_engine               = var.rds_engine
  rds_engine_version       = var.rds_engine_version
  rds_instance_class       = var.rds_instance_class
  rds_allocated_storage    = var.rds_allocated_storage
  rds_db_name              = var.rds_db_name
  rds_username             = var.rds_username
  rds_password             = var.rds_password
  rds_port                 = var.rds_port
  rds_backup_retention     = var.rds_backup_retention
  rds_multi_az             = var.rds_multi_az
  rds_deletion_protection  = var.rds_deletion_protection
  rds_skip_final_snapshot  = var.rds_skip_final_snapshot
  rds_kms_key_arn          = module.security.kms_rds_key_arn
  redis_node_type          = var.redis_node_type
  redis_engine_version     = var.redis_engine_version
  redis_num_cache_clusters = var.redis_num_cache_clusters
  redis_port               = var.redis_port
  redis_auth_token         = var.redis_auth_token
  redis_multi_az           = var.redis_multi_az
  redis_kms_key_arn        = module.security.kms_rds_key_arn
}

module "compute" {
  source = "../../modules/compute"

  name_prefix                      = local.name_prefix
  tags                             = local.tags
  region                           = var.region
  vpc_id                           = module.network.vpc_id
  public_subnet_ids                = module.network.public_subnet_ids
  private_subnet_ids               = module.network.private_subnet_ids
  alb_sg_id                        = module.security.alb_sg_id
  ecs_tasks_sg_id                  = module.security.ecs_tasks_sg_id
  ecs_instance_sg_id               = module.security.ecs_instance_sg_id
  ecs_instance_profile_name        = module.security.ecs_instance_profile_name
  task_execution_role_arn          = module.security.ecs_task_execution_role_arn
  task_role_arn                    = module.security.ecs_task_role_arn
  ecs_instance_type                = var.ecs_instance_type
  ecs_ami_ssm_parameter            = var.ecs_ami_ssm_parameter
  gpu_ami_ssm_parameter            = var.gpu_ami_ssm_parameter
  ecs_instance_desired             = var.ecs_instance_desired
  ecs_instance_min                 = var.ecs_instance_min
  ecs_instance_max                 = var.ecs_instance_max
  ecs_key_name                     = var.ecs_key_name
  ecs_services                     = local.ecs_services_with_runtime_env
  model_store_efs_file_system_id   = module.storage.model_store_efs_file_system_id
  model_store_efs_access_point_id  = module.storage.model_store_efs_access_point_id
  model_store_efs_mount_target_ids = module.storage.model_store_efs_mount_target_ids
  model_store_s3_uri               = var.model_store_s3_uri
  model_store_dir_name             = var.model_store_dir_name
  model_store_mount_point          = var.model_store_mount_point
  model_store_container_mount_path = var.model_store_container_mount_path
  gpu_docker_data_device           = var.gpu_docker_data_device
  gpu_docker_data_mount_point      = var.gpu_docker_data_mount_point
  gpu_docker_data_root             = var.gpu_docker_data_root
  alb_acm_certificate_arn          = var.alb_acm_certificate_arn
  alb_access_logs_bucket           = var.alb_access_logs_bucket
  alb_idle_timeout                 = var.alb_idle_timeout
}

module "bastion" {
  source = "../../modules/bastion"

  enabled                       = var.enable_bastion
  name_prefix                   = local.name_prefix
  tags                          = local.tags
  public_subnet_ids             = module.network.public_subnet_ids
  bastion_sg_id                 = module.security.bastion_sg_id
  bastion_instance_profile_name = module.security.bastion_instance_profile_name
  instance_type                 = var.bastion_instance_type
  key_name                      = var.bastion_key_name
  enable_sftp_fetch             = var.enable_sftp_bastion
  region                        = var.region
  s3_bucket                     = module.storage.sftp_bucket_name
  s3_prefix                     = var.transaction_s3_prefix
  sftp_host                     = var.sftp_host
  sftp_port                     = var.sftp_port
  sftp_username                 = var.sftp_username
  sftp_password                 = var.sftp_password
  sftp_remote_dir               = var.sftp_remote_dir
}

module "edge" {
  source = "../../modules/edge"

  name_prefix                        = local.name_prefix
  tags                               = local.tags
  domain_name                        = var.domain_name
  create_hosted_zone                 = var.create_hosted_zone
  hosted_zone_id                     = var.hosted_zone_id
  static_subdomain                   = var.static_subdomain
  api_subdomain                      = var.api_subdomain
  alb_subdomain                      = var.alb_subdomain
  manage_static_frontend             = var.manage_static_frontend
  existing_static_bucket_name        = var.existing_static_bucket_name
  existing_cloudfront_domain_name    = var.existing_cloudfront_domain_name
  existing_cloudfront_hosted_zone_id = var.existing_cloudfront_hosted_zone_id
  create_static_dns_record           = var.create_static_dns_record
  create_alb_dns_record              = var.create_alb_dns_record
  cloudfront_acm_certificate_arn     = var.cloudfront_acm_certificate_arn
  cloudfront_waf_acl_arn             = var.cloudfront_waf_acl_arn
  cloudfront_price_class             = var.cloudfront_price_class
  cloudfront_logging_bucket          = var.cloudfront_logging_bucket
  waf_enabled                        = var.waf_enabled
  s3_kms_key_arn                     = module.security.kms_s3_key_arn
  api_enable_custom_domain           = var.api_enable_custom_domain
  api_certificate_arn                = var.api_certificate_arn
  api_cors_allow_origins             = var.api_cors_allow_origins
  api_use_vpc_link                   = var.api_use_vpc_link
  api_access_log_retention_days      = var.api_access_log_retention_days
  private_subnet_ids                 = module.network.private_subnet_ids
  api_gw_sg_id                       = module.security.api_gw_sg_id
  alb_listener_arn                   = module.compute.alb_https_listener_arn != null ? module.compute.alb_https_listener_arn : module.compute.alb_http_listener_arn
  alb_integration_url                = local.effective_alb_base_url
  alb_dns_name                       = module.compute.alb_dns_name
  alb_zone_id                        = module.compute.alb_zone_id
}

module "messaging" {
  source = "../../modules/messaging"

  name_prefix                 = local.name_prefix
  tags                        = local.tags
  sqs_queue_name              = var.sqs_queue_name
  event_rule_enabled          = var.event_rule_enabled
  event_rule_pattern          = var.event_rule_pattern
  ses_domain                  = var.ses_domain
  ses_email_identities        = var.ses_email_identities
  route53_zone_id             = module.edge.route53_zone_id
  sqs_kms_key_arn             = module.security.kms_sqs_key_arn
  sftp_schedule_enabled       = var.enable_sftp_bastion && var.transaction_sqs_enabled
  sftp_schedule_expression    = var.sftp_schedule
  sftp_ssm_target_instance_id = var.enable_sftp_bastion ? module.bastion.instance_id : ""
  sftp_ssm_role_arn           = var.enable_sftp_bastion ? module.security.eventbridge_ssm_role_arn : ""
  s3_event_rule_enabled       = var.transaction_s3_enabled && var.transaction_sqs_enabled
  s3_event_bucket_name        = module.storage.sftp_bucket_name
  s3_event_key_prefix         = var.transaction_s3_prefix
}

module "ops" {
  source = "../../modules/ops"

  name_prefix                = local.name_prefix
  tags                       = local.tags
  cloudtrail_enabled         = var.cloudtrail_enabled
  cloudtrail_retention_days  = var.cloudtrail_retention_days
  access_analyzer_enabled    = var.access_analyzer_enabled
  enable_ops_alarms          = var.enable_ops_alarms
  alb_arn_suffix             = module.compute.alb_arn_suffix
  ecs_cluster_name           = "${local.name_prefix}-ecs"
  ecs_service_names          = [for name in keys(var.ecs_services) : "${local.name_prefix}-${name}"]
  rds_identifier             = "${local.name_prefix}-db"
  redis_replication_group_id = "${local.name_prefix}-redis"
  sqs_queue_name             = var.sqs_queue_name
  sqs_dlq_name               = "${var.sqs_queue_name}-dlq"
  s3_kms_key_arn             = module.security.kms_s3_key_arn
}