output "sftp_bucket_name" {
  value       = aws_s3_bucket.sftp.bucket
  description = "SFTP bucket name."
}

output "backup_bucket_name" {
  value       = aws_s3_bucket.backup.bucket
  description = "Backup bucket name."
}

output "model_store_efs_file_system_id" {
  value       = length(aws_efs_file_system.llm_model) > 0 ? aws_efs_file_system.llm_model[0].id : null
  description = "EFS file system ID for service model weights."
}

output "model_store_efs_access_point_id" {
  value       = length(aws_efs_access_point.llm_model) > 0 ? aws_efs_access_point.llm_model[0].id : null
  description = "EFS access point ID for service model weights."
}

output "model_store_efs_mount_target_ids" {
  value       = values(aws_efs_mount_target.llm_model)[*].id
  description = "EFS mount target IDs for service model weights."
}

