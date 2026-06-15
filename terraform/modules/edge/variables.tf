variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}

variable "domain_name" {
  type        = string
  description = "Root domain name."
}

variable "create_hosted_zone" {
  type        = bool
  description = "Create Route53 hosted zone."
  default     = false
}

variable "hosted_zone_id" {
  type        = string
  description = "Existing Route53 hosted zone ID."
  default     = null
}

variable "static_subdomain" {
  type        = string
  description = "Subdomain for static site."
  default     = "app"
}

variable "api_subdomain" {
  type        = string
  description = "Subdomain for API."
  default     = "api"
}

variable "alb_subdomain" {
  type        = string
  description = "Subdomain for the ALB custom DNS name."
  default     = null
}

variable "cloudfront_price_class" {
  type        = string
  description = "CloudFront price class."
  default     = "PriceClass_100"
}

variable "cloudfront_logging_bucket" {
  type        = string
  description = "Optional S3 bucket for CloudFront logs."
  default     = null
}

variable "waf_enabled" {
  type        = bool
  description = "Attach WAF to CloudFront when ARN is provided."
  default     = false
}

variable "cloudfront_acm_certificate_arn" {
  type        = string
  description = "Existing ACM cert ARN for CloudFront (must be in us-east-1)."
  default     = null
}

variable "cloudfront_waf_acl_arn" {
  type        = string
  description = "Existing WAFv2 ACL ARN for CloudFront (must be in us-east-1)."
  default     = null
}

variable "s3_kms_key_arn" {
  type        = string
  description = "KMS key ARN for S3 encryption."
}

variable "api_enable_custom_domain" {
  type        = bool
  description = "Enable custom domain for API."
  default     = false
}

variable "api_certificate_arn" {
  type        = string
  description = "ACM certificate ARN for API Gateway (regional)."
  default     = null
}

variable "api_cors_allow_origins" {
  type        = list(string)
  description = "CORS allowed origins for API."
  default     = ["*"]
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs for VPC Link."
  default     = null
}

variable "api_gw_sg_id" {
  type        = string
  description = "Security group ID for API Gateway VPC Link."
  default     = null
}

variable "alb_listener_arn" {
  type        = string
  description = "ALB listener ARN for API Gateway integration."
  default     = null
}

variable "alb_integration_url" {
  type        = string
  description = "Public ALB base URL for API Gateway internet integrations."
  default     = null
}

variable "alb_dns_name" {
  type        = string
  description = "ALB DNS name for Route53 alias creation."
  default     = null
}

variable "alb_zone_id" {
  type        = string
  description = "ALB hosted zone ID for Route53 alias creation."
  default     = null
}

variable "api_use_vpc_link" {
  type        = bool
  description = "Whether API Gateway should use a VPC Link private integration to reach the ALB."
  default     = true
}

variable "static_bucket_name" {
  type        = string
  description = "Optional name for static assets bucket."
  default     = null
}

variable "static_bucket_force_destroy" {
  type        = bool
  description = "Force destroy static assets bucket."
  default     = false
}

variable "manage_static_frontend" {
  type        = bool
  description = "Whether Terraform should manage the static frontend bucket and CloudFront distribution."
  default     = true
}

variable "existing_static_bucket_name" {
  type        = string
  description = "Existing static frontend bucket name when Terraform is not managing it."
  default     = null
}

variable "existing_cloudfront_domain_name" {
  type        = string
  description = "Existing CloudFront distribution domain name when Terraform is not managing it."
  default     = null
}

variable "existing_cloudfront_hosted_zone_id" {
  type        = string
  description = "CloudFront hosted zone ID for an existing distribution when Terraform is not managing it."
  default     = "Z2FDTNDATAQYW2"
}

variable "create_static_dns_record" {
  type        = bool
  description = "Whether Terraform should create the Route53 alias record for the static frontend."
  default     = false
}

variable "create_alb_dns_record" {
  type        = bool
  description = "Whether Terraform should create the Route53 alias record for the ALB custom domain."
  default     = false
}

variable "api_access_log_retention_days" {
  type        = number
  description = "Retention for API Gateway access logs."
  default     = 30
}
