variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}

variable "sqs_queue_name" {
  type        = string
  description = "SQS queue name."
}

variable "event_rule_enabled" {
  type        = bool
  description = "Enable EventBridge rule."
  default     = true
}

variable "event_rule_pattern" {
  type        = string
  description = "EventBridge event pattern JSON."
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

variable "route53_zone_id" {
  type        = string
  description = "Route53 zone ID."
}

variable "sqs_kms_key_arn" {
  type        = string
  description = "KMS key ARN for SQS."
}

# ── SFTP schedule trigger ──────────────────────────────────────────────────

variable "sftp_schedule_enabled" {
  type        = bool
  description = "Enable scheduled EventBridge rule for SFTP fetch trigger."
  default     = false
}

variable "sftp_schedule_expression" {
  type        = string
  description = "EventBridge schedule expression for the SFTP fetch trigger."
  default     = "rate(6 hours)"
}

variable "sftp_ssm_target_instance_id" {
  type        = string
  description = "Bastion EC2 instance ID for SSM RunCommand target."
  default     = ""
}

variable "sftp_ssm_role_arn" {
  type        = string
  description = "IAM role ARN for EventBridge to assume when calling SSM SendCommand."
  default     = ""
}

# ── S3 ingestion trigger ──────────────────────────────────────────────────

variable "s3_event_rule_enabled" {
  type        = bool
  description = "Enable EventBridge rule for S3 object-created events."
  default     = false
}

variable "s3_event_bucket_name" {
  type        = string
  description = "S3 bucket name to watch for PutObject events."
  default     = ""
}

variable "s3_event_key_prefix" {
  type        = string
  description = "S3 key prefix filter for object-created events."
  default     = "transactions/"
}

variable "visibility_timeout_seconds" {
  description = "How long a message is hidden after being received. Set to at least 6x the Lambda timeout for Lambda-triggered queues."
  type        = number
  default     = 30
}

variable "message_retention_seconds" {
  description = "How long SQS retains a message if not deleted (seconds). Default: 4 days."
  type        = number
  default     = 345600
}
