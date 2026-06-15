output "rds_endpoint" {
  value       = aws_db_instance.this.address
  description = "RDS endpoint address."
}

output "rds_arn" {
  value       = aws_db_instance.this.arn
  description = "RDS ARN."
}

output "rds_identifier" {
  value       = aws_db_instance.this.identifier
  description = "RDS instance identifier."
}

output "redis_primary_endpoint" {
  value       = aws_elasticache_replication_group.this.primary_endpoint_address
  description = "Redis primary endpoint."
}

output "redis_reader_endpoint" {
  value       = aws_elasticache_replication_group.this.reader_endpoint_address
  description = "Redis reader endpoint."
}

output "redis_replication_group_id" {
  value       = aws_elasticache_replication_group.this.replication_group_id
  description = "Redis replication group ID."
}
