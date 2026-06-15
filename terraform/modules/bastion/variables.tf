variable "enabled" {
  type        = bool
  description = "Enable bastion host."
  default     = true
}

variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}

variable "public_subnet_ids" {
  type        = list(string)
  description = "Public subnet IDs."
}

variable "bastion_sg_id" {
  type        = string
  description = "Security group ID for bastion."
}

variable "bastion_instance_profile_name" {
  type        = string
  description = "Instance profile name for bastion."
}

variable "instance_type" {
  type        = string
  description = "Bastion instance type."
  default     = "t3.micro"
}

variable "key_name" {
  type        = string
  description = "Optional SSH key name."
  default     = null
}

variable "ami_ssm_parameter" {
  type        = string
  description = "SSM parameter for AMI ID."
  default     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# ── SFTP-fetch configuration ────────────────────────────────────────────────

variable "enable_sftp_fetch" {
  type        = bool
  description = "Enable SFTP fetch script on the bastion for bank file ingestion."
  default     = false
}

variable "region" {
  type        = string
  description = "AWS region (required when enable_sftp_fetch is true)."
  default     = ""
}

variable "s3_bucket" {
  type        = string
  description = "S3 bucket for uploaded transaction files."
  default     = ""
}

variable "s3_prefix" {
  type        = string
  description = "S3 key prefix for uploaded transaction files."
  default     = "transactions/"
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
  description = "Remote directory on the bank SFTP server."
  default     = "transactions"
}
