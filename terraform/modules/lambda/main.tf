# Role ARN is provided by the parent module (no IAM role creation in this module).

# The Lambda function itself
# TODO: after writing your Lambda handler code, package it into a zip and upload
# to an S3 bucket, then fill in s3_bucket and s3_key below.
resource "aws_lambda_function" "db_writer" {
  function_name = var.name

  # TODO: set s3_bucket and s3_key to point at your deployed Lambda zip
  s3_bucket = var.lambda_s3_bucket
  s3_key    = var.lambda_s3_key

  handler = var.lambda_handler # e.g. "handler.lambda_handler" for Python
  runtime = var.lambda_runtime # e.g. "python3.12"

  role        = var.lambda_role_arn
  timeout     = var.lambda_timeout_seconds
  memory_size = var.lambda_memory_mb

  environment {
    variables = {
      DB_HOST       = var.db_host
      DB_NAME       = var.logging_db_name
      DB_USER       = var.db_username
      DB_PASSWORD   = var.db_password
      DB_SECRET_ARN = var.db_secret_arn
    }
  }

  # TODO: if your RDS is inside a VPC, uncomment and configure vpc_config
  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = var.security_group_ids
  }
}

# Wire Queue 2 as the event source that triggers the Lambda
resource "aws_lambda_event_source_mapping" "sqs_trigger" {
  event_source_arn = var.sqs_trigger_arn
  function_name    = aws_lambda_function.db_writer.arn
  batch_size       = var.batch_size
  enabled          = true
}
