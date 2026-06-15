output "route53_zone_id" {
  value       = local.zone_id
  description = "Route53 zone ID."
}

output "cloudfront_domain_name" {
  value       = local.static_distribution_domain_name
  description = "CloudFront distribution domain name."
}

output "cloudfront_arn" {
  value       = var.manage_static_frontend ? aws_cloudfront_distribution.this[0].arn : null
  description = "CloudFront distribution ARN."
}

output "static_bucket_name" {
  value       = local.static_bucket_name
  description = "Static assets bucket name."
}

output "api_endpoint" {
  value       = aws_apigatewayv2_api.this.api_endpoint
  description = "API Gateway endpoint."
}

output "api_custom_domain" {
  value       = length(aws_apigatewayv2_domain_name.api) > 0 ? aws_apigatewayv2_domain_name.api[0].domain_name : null
  description = "API custom domain."
}

output "alb_custom_domain" {
  value       = local.alb_fqdn
  description = "ALB custom domain."
}

output "api_access_log_group_name" {
  value       = aws_cloudwatch_log_group.api.name
  description = "API Gateway access log group name."
}
