variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}

variable "cloudtrail_enabled" {
  type        = bool
  description = "Enable CloudTrail."
  default     = true
}

variable "cloudtrail_retention_days" {
  type        = number
  description = "CloudTrail log retention days."
  default     = 90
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

variable "alb_arn_suffix" {
  type        = string
  description = "ALB ARN suffix for alarms."
  default     = null
}

variable "s3_kms_key_arn" {
  type        = string
  description = "KMS key ARN for S3 encryption."
}

variable "ecs_cluster_name" {
  type        = string
  description = "ECS cluster name for service alarms."
  default     = null
}

variable "ecs_service_names" {
  type        = list(string)
  description = "ECS service names for service alarms."
  default     = []
}

variable "rds_identifier" {
  type        = string
  description = "RDS instance identifier for alarms."
  default     = null
}

variable "redis_replication_group_id" {
  type        = string
  description = "Redis replication group ID for alarms."
  default     = null
}

variable "sqs_queue_name" {
  type        = string
  description = "Primary SQS queue name for alarm dimensions."
  default     = null
}

variable "sqs_dlq_name" {
  type        = string
  description = "Dead-letter queue name for alarm dimensions."
  default     = null
}
