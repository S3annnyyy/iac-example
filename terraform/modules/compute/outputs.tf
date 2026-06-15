output "alb_dns_name" {
  value       = aws_lb.this.dns_name
  description = "ALB DNS name."
}

output "alb_zone_id" {
  value       = aws_lb.this.zone_id
  description = "ALB hosted zone ID."
}

output "alb_arn_suffix" {
  value       = aws_lb.this.arn_suffix
  description = "ALB ARN suffix."
}

output "alb_http_listener_arn" {
  value       = aws_lb_listener.http.arn
  description = "ALB HTTP listener ARN."
}

output "alb_https_listener_arn" {
  value       = length(aws_lb_listener.https) > 0 ? aws_lb_listener.https[0].arn : null
  description = "ALB HTTPS listener ARN."
}

output "ecs_cluster_arn" {
  value       = aws_ecs_cluster.this.arn
  description = "ECS cluster ARN."
}

output "ecs_cluster_name" {
  value       = aws_ecs_cluster.this.name
  description = "ECS cluster name."
}

output "ecs_service_names" {
  value       = values({ for name, service in aws_ecs_service.service : name => service.name })
  description = "ECS service names."
}
