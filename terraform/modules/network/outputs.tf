output "vpc_id" {
  value       = aws_vpc.this.id
  description = "VPC ID."
}

output "vpc_cidr" {
  value       = aws_vpc.this.cidr_block
  description = "VPC CIDR block."
}

output "public_subnet_ids" {
  value       = [for s in aws_subnet.public : s.id]
  description = "Public subnet IDs."
}

output "private_subnet_ids" {
  value       = [for s in aws_subnet.private : s.id]
  description = "Private subnet IDs."
}

output "db_subnet_ids" {
  value       = [for s in aws_subnet.db : s.id]
  description = "Database subnet IDs."
}

output "igw_id" {
  value       = aws_internet_gateway.this.id
  description = "Internet gateway ID."
}

output "nat_gateway_ids" {
  value       = [for ngw in aws_nat_gateway.this : ngw.id]
  description = "NAT gateway IDs."
}

output "vpc_endpoint_sg_id" {
  value       = length(aws_security_group.vpc_endpoints) > 0 ? aws_security_group.vpc_endpoints[0].id : null
  description = "VPC endpoint security group ID."
}

output "flow_logs_log_group_name" {
  value       = length(aws_cloudwatch_log_group.flow_logs) > 0 ? aws_cloudwatch_log_group.flow_logs[0].name : null
  description = "VPC flow logs log group name."
}
