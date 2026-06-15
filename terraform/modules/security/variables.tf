variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "allowed_cidrs" {
  type        = list(string)
  description = "CIDRs allowed to access ALB."
  default     = ["0.0.0.0/0"]
}

variable "allowed_ssh_cidrs" {
  type        = list(string)
  description = "CIDRs allowed to SSH to bastion."
  default     = []
}

variable "app_ports" {
  type        = list(number)
  description = "Application ports exposed by ECS services."
}

variable "rds_port" {
  type        = number
  description = "RDS port."
  default     = 5432
}

variable "redis_port" {
  type        = number
  description = "Redis port."
  default     = 6379
}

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

variable "ecs_execution_secretsmanager_secret_arns" {
  type        = list(string)
  description = "Secrets Manager secret ARNs the ECS execution role may read for container secret injection."
  default     = []
}

# ── Transaction service IAM ────────────────────────────────────────────────

variable "enable_ecs_s3_access" {
  type        = bool
  description = "Grant ECS task role S3 access for transaction file ingestion."
  default     = false
}

variable "ecs_s3_bucket_name" {
  type        = string
  description = "S3 bucket name for ECS task role S3 policy."
  default     = ""
}

variable "enable_ecs_sqs_access" {
  type        = bool
  description = "Grant ECS task role SQS access for transaction ingestion."
  default     = false
}

variable "ecs_sqs_queue_arns" {
  type        = list(string)
  description = "SQS queue ARNs for ECS task role SQS policy."
  default     = []
}

variable "logging_db_sqs_queue_arn" {
  type        = string
  description = "SQS queue ARN for logging DB queue (For lambda permissions)."
  default     = ""
}

variable "enable_eventbridge_ssm" {
  type        = bool
  description = "Create IAM role for EventBridge to invoke SSM Run Command on bastion."
  default     = false
}

variable "bastion_s3_bucket" {
  type        = string
  description = "S3 bucket the bastion uploads transaction files to."
  default     = ""
}

variable "bastion_s3_prefix" {
  type        = string
  description = "S3 key prefix for bastion-uploaded transaction files."
  default     = "transactions/"
}