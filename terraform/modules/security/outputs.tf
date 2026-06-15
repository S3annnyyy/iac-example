output "alb_sg_id" {
  value       = aws_security_group.alb.id
  description = "ALB security group ID."
}

output "ecs_tasks_sg_id" {
  value       = aws_security_group.ecs_tasks.id
  description = "ECS tasks security group ID."
}

output "ecs_instance_sg_id" {
  value       = aws_security_group.ecs_instances.id
  description = "ECS instances security group ID."
}

output "efs_sg_id" {
  value       = aws_security_group.efs.id
  description = "EFS security group ID."
}

output "bastion_sg_id" {
  value       = aws_security_group.bastion.id
  description = "Bastion security group ID."
}

output "rds_sg_id" {
  value       = aws_security_group.rds.id
  description = "RDS security group ID."
}

output "redis_sg_id" {
  value       = aws_security_group.redis.id
  description = "Redis security group ID."
}

output "api_gw_sg_id" {
  value       = aws_security_group.api_gw.id
  description = "API Gateway VPC Link security group ID."
}


output "kms_s3_key_arn" {
  value       = aws_kms_key.this["s3"].arn
  description = "S3 KMS key ARN."
}

output "kms_rds_key_arn" {
  value       = aws_kms_key.this["rds"].arn
  description = "RDS KMS key ARN."
}

output "kms_ebs_key_arn" {
  value       = aws_kms_key.this["ebs"].arn
  description = "EBS KMS key ARN."
}

output "kms_sqs_key_arn" {
  value       = aws_kms_key.this["sqs"].arn
  description = "SQS KMS key ARN."
}

output "ecs_task_execution_role_arn" {
  value       = aws_iam_role.ecs_task_execution.arn
  description = "ECS task execution role ARN."
}

output "ecs_task_role_arn" {
  value       = aws_iam_role.ecs_task.arn
  description = "ECS task role ARN."
}

output "ecs_instance_profile_name" {
  value       = aws_iam_instance_profile.ecs_instance.name
  description = "ECS instance profile name."
}

output "bastion_instance_profile_name" {
  value       = aws_iam_instance_profile.bastion.name
  description = "Bastion instance profile name."
}

output "lambda_sg_id" {
  value = aws_security_group.lambda.id
}

output "eventbridge_ssm_role_arn" {
  value       = length(aws_iam_role.eventbridge_ssm) > 0 ? aws_iam_role.eventbridge_ssm[0].arn : null
  description = "IAM role ARN for EventBridge to invoke SSM Run Command."
}

output "lambda_db_writer_role_arn" {
  value = aws_iam_role.lambda_db_writer.arn
  description = "IAM role ARN for Lambda function that writes to the logging database."
}