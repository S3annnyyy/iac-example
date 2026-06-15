variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}

variable "db_subnet_ids" {
  type        = list(string)
  description = "Database subnet IDs."
}

variable "rds_sg_id" {
  type        = string
  description = "RDS security group ID."
}

variable "rds_engine" {
  type        = string
  description = "RDS engine."
  default     = "postgres"
}

variable "rds_engine_version" {
  type        = string
  description = "RDS engine version."
}

variable "rds_instance_class" {
  type        = string
  description = "RDS instance class."
}

variable "rds_allocated_storage" {
  type        = number
  description = "Allocated storage in GB."
}

variable "rds_db_name" {
  type        = string
  description = "Database name."
}

variable "rds_username" {
  type        = string
  description = "Database username."
}

variable "rds_password" {
  type        = string
  description = "Database password."
  sensitive   = true
}

variable "rds_port" {
  type        = number
  description = "Database port."
  default     = 5432
}

variable "rds_backup_retention" {
  type        = number
  description = "Backup retention days."
  default     = 7
}

variable "rds_multi_az" {
  type        = bool
  description = "Enable Multi-AZ."
  default     = true
}

variable "rds_deletion_protection" {
  type        = bool
  description = "Enable deletion protection."
  default     = true
}

variable "rds_skip_final_snapshot" {
  type        = bool
  description = "Skip final snapshot."
  default     = false
}

variable "rds_kms_key_arn" {
  type        = string
  description = "KMS key ARN for RDS."
}

variable "redis_sg_id" {
  type        = string
  description = "Redis security group ID."
}

variable "redis_node_type" {
  type        = string
  description = "Redis node type."
}

variable "redis_engine_version" {
  type        = string
  description = "Redis engine version."
}

variable "redis_num_cache_clusters" {
  type        = number
  description = "Number of cache clusters."
  default     = 2
}

variable "redis_port" {
  type        = number
  description = "Redis port."
  default     = 6379
}

variable "redis_auth_token" {
  type        = string
  description = "Redis AUTH token."
  default     = null
  sensitive   = true
}

variable "redis_multi_az" {
  type        = bool
  description = "Enable Multi-AZ for Redis."
  default     = true
}

variable "redis_kms_key_arn" {
  type        = string
  description = "KMS key ARN for Redis."
}
