variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}


variable "private_subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs."
}

variable "efs_sg_id" {
  type        = string
  description = "Security group ID for EFS."
}

variable "s3_kms_key_arn" {
  type        = string
  description = "KMS key ARN for S3 encryption."
}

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

variable "force_destroy" {
  type        = bool
  description = "Force destroy buckets when deleting."
  default     = false
}


variable "enable_model_store_efs" {
  type        = bool
  description = "Create an EFS file system for service model weights."
  default     = false
}

variable "enable_s3_eventbridge" {
  type        = bool
  description = "Enable EventBridge notifications on the SFTP S3 bucket."
  default     = false
}