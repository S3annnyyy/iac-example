variable "name" {
  type        = string
  description = "Name for the Lambda function and associated resources."
}

variable "lambda_role_arn" {
  type        = string
  description = "ARN of the IAM role assumed by this Lambda function."
}

variable "sqs_trigger_arn" {
  type        = string
  description = "ARN of Queue 2 (SQS_DB_QUEUE_URL) that triggers this Lambda."
}

# -------------------------------------------------------------------
# TODO: Fill these in once your Lambda code and RDS are ready
# -------------------------------------------------------------------

variable "lambda_s3_bucket" {
  type        = string
  description = "TODO: S3 bucket containing the Lambda deployment zip."
}

variable "lambda_s3_key" {
  type        = string
  description = "TODO: S3 key (path) of the Lambda deployment zip."
}

variable "lambda_handler" {
  type        = string
  description = "TODO: Lambda handler entrypoint (e.g. 'handler.lambda_handler' for Python)."
  default = "handler.lambda_handler"
}

variable "lambda_runtime" {
  type        = string
  description = "TODO: Lambda runtime (e.g. 'python3.12', 'provided.al2' for Go)."
  default = "python3.12"
}

variable "lambda_timeout_seconds" {
  type        = number
  description = "TODO: Max Lambda execution time in seconds. Queue 2 visibility_timeout should be at least 6x this value."
  default = 30
}

variable "lambda_memory_mb" {
  type        = number
  description = "TODO: Lambda memory allocation in MB."
  default = 128
}

variable "db_secret_arn" {
  type        = string
  description = "TODO: ARN of the Secrets Manager secret containing RDS credentials."
}

variable "batch_size" {
  type        = number
  description = "Number of SQS messages Lambda receives per invocation."
  default     = 10
}

# TODO: uncomment if RDS is inside a VPC
variable "subnet_ids" {
  type        = list(string)
  description = "Subnet IDs for the Lambda VPC config."
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security group IDs for the Lambda VPC config."
}

variable "db_host" {
  description = "RDS endpoint"
  type        = string
}

variable "logging_db_name" {
  description = "Database name for the logging database (must match the db_name set in modules/rds/main.tf)"
  type        = string
}

variable "db_username" {
  description = "Database username for the logging database (must match the rds_username set in modules/rds/main.tf)"
  type        = string
}

variable "db_password" {
    description = "Database password for the logging database (must match the rds_password set in modules/rds/main.tf)"
    type        = string
}
