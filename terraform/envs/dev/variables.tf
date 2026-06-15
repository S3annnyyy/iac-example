# ----------------- #
# Default variables #
# ----------------- #
variable "project_name" {
  type        = string
  description = "Project name prefix for resources."
}

variable "environment" {
  type        = string
  description = "Environment name (e.g., dev, prod)."
}

variable "region" {
  type        = string
  description = "Primary AWS region."
}

variable "tags" {
  type        = map(string)
  description = "Additional tags to apply to all resources."
  default     = {}
}

#------------------#
# ECR              #
#------------------#

variable "ecr_repository_url" {
  type        = string
  description = "ECR repository URL"
  default     = "026091617737.dkr.ecr.ap-southeast-1.amazonaws.com"
}

variable "ecr_repository_arn" {
  type        = string
  description = "ECR repository ARN"
  default     = "arn:aws:ecr:ap-southeast-1:026091617737:repository"
}

# ----------------- #
# Cognito variables #
# ----------------- #
variable "user_pool_name" {
  type        = string
  description = "Optional override for the Cognito User Pool name."
  default     = null
}

variable "user_pool_name_suffix" {
  type        = string
  description = "Suffix used to derive the Cognito User Pool name from the environment."
  default     = "user-pool"
}

variable "user_pool_domain" {
  type        = string
  description = "Optional override for the Cognito hosted UI domain prefix."
  default     = null
}

variable "user_pool_domain_prefix" {
  type        = string
  description = "Base Cognito hosted UI domain prefix; the environment is prepended when no override is set."
  default     = "scrooge-bank"
}

variable "cognito_groups" {
  description = "Cognito user groups to create"
  type = map(object({
    name        = string
    description = string
    precedence  = number
  }))
}

variable "sign_in_with_email_enabled" {
  type        = bool
  description = "Configure Cognito to use email as username and auto-verify it"
}

variable "mfa_enabled" {
  type = bool
}

variable "callback_urls" {
  type = list(string)
}

variable "logout_urls" {
  type = list(string)
}

# ----------------- #
# Network variables #
# ----------------- #
variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC."
}

variable "azs" {
  type        = list(string)
  description = "List of availability zones."
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "List of public subnet CIDR blocks."
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "List of private subnet CIDR blocks."
}

variable "db_subnet_cidrs" {
  type        = list(string)
  description = "List of database subnet CIDR blocks."
}

variable "allowed_cidrs" {
  type        = list(string)
  description = "CIDR blocks allowed to access public endpoints (ALB)."
}

variable "allowed_ssh_cidrs" {
  type        = list(string)
  description = "CIDR blocks allowed to SSH to bastion (if enabled)."
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Whether to deploy NAT gateways."
}

variable "single_nat_gateway" {
  type        = bool
  description = "Whether to use a single NAT gateway."
}

variable "flow_logs_retention_in_days" {
  type        = number
  description = "Retention period for VPC flow logs."
}

variable "interface_endpoints" {
  type        = list(string)
  description = "Interface VPC endpoints to create."
}

variable "gateway_endpoints" {
  type        = list(string)
  description = "Gateway VPC endpoints to create."
}

# ------------------ #
# Security variables #
# ------------------ #
variable "kms_key_admin_arns" {
  type        = list(string)
  description = "ARNs allowed to administer KMS keys."
  default     = []
}

variable "kms_key_user_arns" {
  type        = list(string)
  description = "ARNs allowed to use KMS keys."
  default     = []
}


# ----------------- #
# Compute variables #
# ----------------- #
variable "ecs_instance_type" {
  type        = string
  description = "Default EC2 instance type for dedicated non-LLM service capacity."
  default     = "t3.medium"
}

variable "ecs_ami_ssm_parameter" {
  type        = string
  description = "SSM parameter for ECS-optimized AMI."
  default     = "/aws/service/ecs/optimized-ami/amazon-linux-2/recommended/image_id"
}

variable "gpu_ami_ssm_parameter" {
  type        = string
  description = "Default SSM parameter for GPU-capable service AMIs."
  default     = "/aws/service/deeplearning/ami/x86_64/base-with-single-cuda-amazon-linux-2023/latest/ami-id"
}

variable "ecs_instance_desired" {
  type        = number
  description = "Default desired instance count for each dedicated non-LLM service pool."
  default     = 1
}

variable "ecs_instance_min" {
  type        = number
  description = "Default minimum instance count for each dedicated non-LLM service pool."
  default     = 1
}

variable "ecs_instance_max" {
  type        = number
  description = "Default maximum instance count for each dedicated non-LLM service pool."
  default     = 2
}

variable "ecs_key_name" {
  type        = string
  description = "Optional SSH key name for ECS instances."
  default     = null
}

variable "ecs_services" {
  type = map(object({
    container_image                   = string
    container_port                    = number
    cpu                               = number
    memory                            = number
    desired_count                     = number
    health_check_path                 = string
    environment                       = optional(map(string), {})
    secrets                           = optional(map(string), {})
    path_patterns                     = optional(list(string), [])
    instance_type                     = optional(string)
    instance_desired                  = optional(number)
    instance_min                      = optional(number)
    instance_max                      = optional(number)
    gpu_count                         = optional(number)
    ami_ssm_parameter                 = optional(string)
    health_check_grace_period_seconds = optional(number)
    model_store_enabled               = optional(bool)
    model_s3_uri                      = optional(string)
    model_dir_name                    = optional(string)
    model_mount_point                 = optional(string)
    model_container_mount_path        = optional(string)
    root_volume_size                  = optional(number)
    root_volume_type                  = optional(string)
    root_volume_iops                  = optional(number)
    root_volume_throughput            = optional(number)
    docker_data_device                = optional(string)
    docker_data_mount_point           = optional(string)
    docker_data_root                  = optional(string)
  }))
  description = "ECS service definitions."
}

variable "model_store_s3_uri" {
  type        = string
  description = "Default S3 URI prefix containing service model weights to sync into EFS."
  default     = null
}

variable "model_store_dir_name" {
  type        = string
  description = "Default directory name inside EFS that stores service model weights."
  default     = "Qwen2.5-1.5B-Instruct"
}

variable "model_store_mount_point" {
  type        = string
  description = "Default host mount point used on service EC2 instances for the EFS model file system."
  default     = "/mnt/llm-models"
}

variable "model_store_container_mount_path" {
  type        = string
  description = "Default container path where the service task sees the mounted model directory."
  default     = "/models"
}

variable "gpu_docker_data_device" {
  type        = string
  description = "Optional default block device to use for GPU-service Docker data-root relocation."
  default     = "/dev/nvme1n1"
}

variable "gpu_docker_data_mount_point" {
  type        = string
  description = "Default host mount point for GPU-service Docker data relocation."
  default     = "/data"
}

variable "gpu_docker_data_root" {
  type        = string
  description = "Optional default Docker data-root for GPU services. Defaults to <mount_point>/docker when unset."
  default     = null
}

variable "alb_acm_certificate_arn" {
  type        = string
  description = "ACM certificate ARN for ALB HTTPS listener."
  default     = null
}

variable "alb_access_logs_bucket" {
  type        = string
  description = "S3 bucket for ALB access logs."
  default     = null
}

variable "alb_idle_timeout" {
  type        = number
  description = "Idle timeout in seconds for the ALB."
  default     = 60
}

variable "enable_bastion" {
  type        = bool
  description = "Enable bastion host."
  default     = true
}

# ----------------- #
# Bastion variables #
# ----------------- #
variable "bastion_instance_type" {
  type        = string
  description = "EC2 instance type for bastion."
  default     = "t3.micro"
}

variable "bastion_key_name" {
  type        = string
  description = "Optional SSH key name for bastion."
  default     = null
}

# -------------- #
# Data variables #
# -------------- #
variable "rds_engine" {
  type        = string
  description = "RDS engine."
  default     = "postgres"
}

variable "rds_engine_version" {
  type        = string
  description = "RDS engine version."
  default     = "16.13"
}

variable "rds_instance_class" {
  type        = string
  description = "RDS instance class."
  default     = "db.t3.medium"
}

variable "rds_allocated_storage" {
  type        = number
  description = "RDS allocated storage (GB)."
  default     = 50
}

variable "rds_db_name" {
  type        = string
  description = "Database name."
  default     = "crm"
}

variable "rds_username" {
  type        = string
  description = "Database admin username."
  default     = "crm_admin"
}

variable "rds_password" {
  type        = string
  description = "Database admin password."
  sensitive   = true
}

variable "rds_port" {
  type        = number
  description = "RDS port."
  default     = 5432
}

variable "rds_backup_retention" {
  type        = number
  description = "RDS backup retention days."
  default     = 7
}

variable "rds_multi_az" {
  type        = bool
  description = "Enable Multi-AZ for RDS."
  default     = true
}

variable "rds_deletion_protection" {
  type        = bool
  description = "Enable deletion protection for RDS."
  default     = true
}

variable "rds_skip_final_snapshot" {
  type        = bool
  description = "Skip final snapshot on RDS deletion."
  default     = false
}

variable "redis_node_type" {
  type        = string
  description = "ElastiCache node type."
  default     = "cache.t3.small"
}

variable "redis_engine_version" {
  type        = string
  description = "ElastiCache engine version."
  default     = "7.1"
}

variable "redis_num_cache_clusters" {
  type        = number
  description = "Number of cache clusters."
  default     = 2
}

variable "redis_port" {
  type        = number
  description = "ElastiCache port."
  default     = 6379
}

variable "redis_auth_token" {
  type        = string
  description = "Redis AUTH token (optional)."
  sensitive   = true
  default     = null
}

variable "redis_multi_az" {
  type        = bool
  description = "Enable Multi-AZ for Redis."
  default     = true
}

# ----------------- #
# Storage variables #
# ----------------- #
variable "sftp_bucket_name" {
  type        = string
  description = "S3 bucket name for SFTP files."
  default     = null
}

variable "backup_bucket_name" {
  type        = string
  description = "Primary backup bucket name."
  default     = null
}

# --------------------------------- #
# Transaction / SFTP ingestion vars #
# --------------------------------- #
variable "enable_sftp_bastion" {
  type        = bool
  description = "Provision an SFTP-fetch bastion EC2 for bank file ingestion."
  default     = false
}

variable "transaction_s3_enabled" {
  type        = bool
  description = "Enable S3-based CSV ingestion in transaction service."
  default     = false
}

variable "transaction_s3_prefix" {
  type        = string
  description = "S3 key prefix for transaction CSV files."
  default     = "transactions/"
}

variable "transaction_sqs_enabled" {
  type        = bool
  description = "Enable SQS consumer mode in transaction service."
  default     = false
}

variable "sftp_host" {
  type        = string
  description = "Bank SFTP hostname or IP."
  default     = ""
}

variable "sftp_port" {
  type        = string
  description = "Bank SFTP port."
  default     = "2222"
}

variable "sftp_username" {
  type        = string
  description = "Bank SFTP username."
  default     = ""
}

variable "sftp_password" {
  type        = string
  description = "Bank SFTP password."
  sensitive   = true
  default     = ""
}

variable "sftp_remote_dir" {
  type        = string
  description = "Remote directory on bank SFTP server."
  default     = "transactions"
}

variable "sftp_schedule" {
  type        = string
  description = "EventBridge schedule expression for periodic SFTP fetch."
  default     = "rate(6 hours)"
}

# ------------- #
# SES variables #
# ------------- #
variable "ses_sender_email" {
  type        = string
  description = "Verified SES sender email for error notifications."
  default     = ""
}

variable "ses_recipient_email" {
  type        = string
  description = "Operations team email for ingestion failure notifications."
  default     = ""
}

# ------------- #
# Ops variables #
# ------------- #
variable "cloudtrail_enabled" {
  type        = bool
  description = "Enable CloudTrail."
}

variable "cloudtrail_retention_days" {
  type        = number
  description = "CloudTrail log retention days."
}

# -------------- #
# Edge variables #
# -------------- #
variable "domain_name" {
  type        = string
  description = "Root domain name (e.g., example.com)."
}

variable "create_hosted_zone" {
  type        = bool
  description = "Whether to create a Route53 hosted zone."
}

variable "hosted_zone_id" {
  type        = string
  description = "Existing Route53 zone ID."
}

variable "static_subdomain" {
  type        = string
  description = "Subdomain for static site."
}

variable "api_subdomain" {
  type        = string
  description = "Subdomain for API."
}

variable "alb_subdomain" {
  type        = string
  description = "Subdomain for the ALB custom DNS name."
  default     = null
}

variable "cloudfront_price_class" {
  type        = string
  description = "CloudFront price class."
  default     = "PriceClass_100"
}

variable "cloudfront_logging_bucket" {
  type        = string
  description = "Optional S3 bucket for CloudFront logs."
  default     = null
}

variable "waf_enabled" {
  type        = bool
  description = "Enable WAF on CloudFront."
}

variable "cloudfront_acm_certificate_arn" {
  type        = string
  description = "Existing ACM cert ARN for CloudFront (must be in ap-southeast-1)."
}

variable "cloudfront_waf_acl_arn" {
  type        = string
  description = "Existing WAFv2 ACL ARN for CloudFront (must be in ap-southeast-1)."
}

variable "api_enable_custom_domain" {
  type        = bool
  description = "Enable custom domain for API Gateway."
  default     = false
}

variable "api_certificate_arn" {
  type        = string
  description = "ACM certificate ARN for API Gateway custom domain."
  default     = null
}

variable "api_cors_allow_origins" {
  type        = list(string)
  description = "CORS allowed origins for API Gateway."
  default     = ["*"]
}

variable "api_use_vpc_link" {
  type        = bool
  description = "Whether API Gateway should reach the ALB through a VPC Link instead of its public DNS name."
  default     = true
}

variable "manage_static_frontend" {
  type        = bool
  description = "Whether this stack should manage the frontend S3 bucket and CloudFront distribution."
  default     = false
}

variable "existing_static_bucket_name" {
  type        = string
  description = "Existing S3 bucket name for frontend assets."
  default     = null
}

variable "existing_cloudfront_domain_name" {
  type        = string
  description = "Existing CloudFront distribution domain name for the frontend."
  default     = null
}

variable "existing_cloudfront_hosted_zone_id" {
  type        = string
  description = "Hosted zone ID for the existing CloudFront distribution."
  default     = "Z2FDTNDATAQYW2"
}

variable "create_static_dns_record" {
  type        = bool
  description = "Whether Terraform should manage the Route53 alias for the frontend distribution."
}

variable "create_alb_dns_record" {
  type        = bool
  description = "Whether Terraform should manage the Route53 alias for the ALB custom domain."
  default     = false
}

variable "api_access_log_retention_days" {
  type        = number
  description = "Retention period for API Gateway access logs."
  default     = 30
}

# ------------------- #
# Messaging variables #
# ------------------- #
variable "sqs_queue_name" {
  type        = string
  description = "SQS queue name."
  default     = "crm-events"
}

variable "event_rule_enabled" {
  type        = bool
  description = "Enable EventBridge rule to SQS."
  default     = true
}

variable "event_rule_pattern" {
  type        = string
  description = "EventBridge event pattern JSON."
  default     = "{\"source\":[\"crm.app\"]}"
}

variable "ses_domain" {
  type        = string
  description = "SES domain identity."
  default     = null
}

variable "ses_email_identities" {
  type        = list(string)
  description = "SES email identities."
  default     = []
}

variable "access_analyzer_enabled" {
  type        = bool
  description = "Enable IAM Access Analyzer."
  default     = true
}

variable "enable_ops_alarms" {
  type        = bool
  description = "Enable basic CloudWatch alarms."
  default     = false
}

variable "verification_email_from" {
  type        = string
  description = "Sender email address used for client verification emails."
}

variable "verification_email_enabled" {
  type        = bool
  description = "Enable real verification email delivery from client-service."
  default     = true
}

variable "verification_base_url" {
  type        = string
  description = "Base URL used in verification emails, for example https://alb.itsag2t4.com."
}