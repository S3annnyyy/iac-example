output "instance_id" {
  value       = length(aws_instance.bastion) > 0 ? aws_instance.bastion[0].id : null
  description = "Bastion instance ID."
}

output "public_ip" {
  value       = length(aws_instance.bastion) > 0 ? aws_instance.bastion[0].public_ip : null
  description = "Bastion public IP."
}

output "sftp_bastion_private_ip" {
  value       = length(aws_instance.bastion) > 0 ? aws_instance.bastion[0].private_ip : null
  description = "Bastion private IP (used by ECS for SFTP fetch)."
}

output "sftp_bastion_key_secret_arn" {
  value       = length(aws_secretsmanager_secret.sftp_bastion_key) > 0 ? aws_secretsmanager_secret.sftp_bastion_key[0].arn : null
  description = "Secrets Manager ARN for the SFTP-fetch bastion private key."
}
