# ----------------------------------------------------------------------------------------------------------------------------- #
#   static_bucket_name                 -> Use a generated bucket name only when this module manages the frontend bucket         #
#   zone_id                            -> Prefer the zone created by this module; otherwise use the hosted zone passed in       #
#   static_fqdn                        -> Build the frontend hostname, allowing the root domain when static_subdomain is empty  #
#   api_fqdn                           -> Build the API hostname under the same parent domain.                                  #
#   static_distribution_domain_name    -> Resolve the CloudFront domain from either the managed distribution or an existing one #
#   static_distribution_hosted_zone_id -> Resolve the matching hosted zone ID for the CloudFront alias target                   #
# ----------------------------------------------------------------------------------------------------------------------------- #

locals {
  static_bucket_name                 = var.manage_static_frontend ? coalesce(var.static_bucket_name, "${var.name_prefix}-static") : var.existing_static_bucket_name
  zone_id                            = var.create_hosted_zone && var.domain_name != null ? aws_route53_zone.this[0].zone_id : var.hosted_zone_id
  has_zone                           = var.domain_name != null && (var.create_hosted_zone || var.hosted_zone_id != null)
  static_fqdn                        = var.domain_name == null ? null : (trimspace(var.static_subdomain) == "" ? var.domain_name : "${var.static_subdomain}.${var.domain_name}")
  api_fqdn                           = var.domain_name != null ? "${var.api_subdomain}.${var.domain_name}" : null
  alb_fqdn                           = var.domain_name == null || var.alb_subdomain == null || trimspace(var.alb_subdomain) == "" ? null : "${var.alb_subdomain}.${var.domain_name}"
  static_distribution_domain_name    = var.manage_static_frontend ? aws_cloudfront_distribution.this[0].domain_name : var.existing_cloudfront_domain_name
  static_distribution_hosted_zone_id = var.manage_static_frontend ? aws_cloudfront_distribution.this[0].hosted_zone_id : var.existing_cloudfront_hosted_zone_id
  api_use_vpc_link                   = var.api_use_vpc_link && var.alb_listener_arn != null
  api_integration_uri                = local.api_use_vpc_link ? var.alb_listener_arn : var.alb_integration_url
}

resource "aws_route53_zone" "this" {
  count = var.create_hosted_zone && var.domain_name != null ? 1 : 0
  name  = var.domain_name

  tags = var.tags
}

resource "aws_s3_bucket" "static" {
  count         = var.manage_static_frontend ? 1 : 0
  bucket        = local.static_bucket_name
  force_destroy = var.static_bucket_force_destroy

  tags = merge(var.tags, { Name = local.static_bucket_name })
}

resource "aws_s3_bucket_public_access_block" "static" {
  count                   = var.manage_static_frontend ? 1 : 0
  bucket                  = aws_s3_bucket.static[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "static" {
  count  = var.manage_static_frontend ? 1 : 0
  bucket = aws_s3_bucket.static[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "static" {
  count  = var.manage_static_frontend ? 1 : 0
  bucket = aws_s3_bucket.static[0].id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.s3_kms_key_arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_cloudfront_origin_access_control" "this" {
  count                             = var.manage_static_frontend ? 1 : 0
  name                              = "${var.name_prefix}-oac"
  description                       = "OAC for ${var.name_prefix} static assets"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "this" {
  count               = var.manage_static_frontend ? 1 : 0
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${var.name_prefix} static distribution"
  default_root_object = "index.html"
  price_class         = var.cloudfront_price_class
  aliases             = local.static_fqdn != null && var.cloudfront_acm_certificate_arn != null ? [local.static_fqdn] : []

  origin {
    domain_name              = aws_s3_bucket.static[0].bucket_regional_domain_name
    origin_id                = "static-s3"
    origin_access_control_id = aws_cloudfront_origin_access_control.this[0].id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "static-s3"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }
  }

  dynamic "viewer_certificate" {
    for_each = var.cloudfront_acm_certificate_arn != null ? [1] : []
    content {
      acm_certificate_arn      = var.cloudfront_acm_certificate_arn
      ssl_support_method       = "sni-only"
      minimum_protocol_version = "TLSv1.2_2021"
    }
  }

  dynamic "viewer_certificate" {
    for_each = var.cloudfront_acm_certificate_arn == null ? [1] : []
    content {
      cloudfront_default_certificate = true
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  dynamic "logging_config" {
    for_each = var.cloudfront_logging_bucket != null ? [1] : []
    content {
      bucket          = var.cloudfront_logging_bucket
      include_cookies = false
      prefix          = "cloudfront/"
    }
  }

  web_acl_id = var.waf_enabled && var.cloudfront_waf_acl_arn != null ? var.cloudfront_waf_acl_arn : null

  tags = var.tags
}

resource "aws_s3_bucket_policy" "static" {
  count  = var.manage_static_frontend ? 1 : 0
  bucket = aws_s3_bucket.static[0].id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Sid       = "AllowCloudFrontRead",
      Effect    = "Allow",
      Principal = { Service = "cloudfront.amazonaws.com" },
      Action    = ["s3:GetObject"],
      Resource  = "${aws_s3_bucket.static[0].arn}/*",
      Condition = {
        StringEquals = {
          "AWS:SourceArn" = aws_cloudfront_distribution.this[0].arn
        }
      }
    }]
  })
}

resource "aws_route53_record" "static_alias" {
  count   = var.create_static_dns_record && local.static_fqdn != null && local.zone_id != null && local.static_distribution_domain_name != null && local.static_distribution_hosted_zone_id != null ? 1 : 0
  zone_id = local.zone_id
  name    = local.static_fqdn
  type    = "A"

  alias {
    name                   = local.static_distribution_domain_name
    zone_id                = local.static_distribution_hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_apigatewayv2_api" "this" {
  name          = "${var.name_prefix}-api"
  protocol_type = "HTTP"

  cors_configuration {
    allow_origins = var.api_cors_allow_origins
    allow_methods = ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"]
    allow_headers = ["*"]
  }

  tags = var.tags
}

resource "aws_apigatewayv2_vpc_link" "this" {
  count = local.api_use_vpc_link ? 1 : 0

  name               = "${var.name_prefix}-api-vpc-link"
  subnet_ids         = var.private_subnet_ids
  security_group_ids = [var.api_gw_sg_id]

  tags = var.tags
}

resource "aws_apigatewayv2_integration" "this" {
  api_id                 = aws_apigatewayv2_api.this.id
  integration_type       = "HTTP_PROXY"
  integration_method     = "ANY"
  integration_uri        = local.api_integration_uri
  connection_type        = local.api_use_vpc_link ? "VPC_LINK" : "INTERNET"
  connection_id          = local.api_use_vpc_link ? aws_apigatewayv2_vpc_link.this[0].id : null
  payload_format_version = "1.0"
  request_parameters = {
    "overwrite:path" = "$request.path"
  }
}

resource "aws_route53_record" "alb_alias" {
  count   = var.create_alb_dns_record && local.alb_fqdn != null && local.has_zone ? 1 : 0
  zone_id = local.zone_id
  name    = local.alb_fqdn
  type    = "A"

  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = true
  }
}

resource "aws_apigatewayv2_route" "root" {
  api_id    = aws_apigatewayv2_api.this.id
  route_key = "ANY /"
  target    = "integrations/${aws_apigatewayv2_integration.this.id}"
}

resource "aws_apigatewayv2_route" "proxy" {
  api_id    = aws_apigatewayv2_api.this.id
  route_key = "ANY /{proxy+}"
  target    = "integrations/${aws_apigatewayv2_integration.this.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.this.id
  name        = "$default"
  auto_deploy = true

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api.arn
    format = jsonencode({
      requestId        = "$context.requestId"
      ip               = "$context.identity.sourceIp"
      requestTime      = "$context.requestTime"
      httpMethod       = "$context.httpMethod"
      routeKey         = "$context.routeKey"
      status           = "$context.status"
      protocol         = "$context.protocol"
      responseLength   = "$context.responseLength"
      integrationError = "$context.integrationErrorMessage"
    })
  }

  tags = var.tags
}

resource "aws_cloudwatch_log_group" "api" {
  name              = "/aws/apigateway/${var.name_prefix}-http-api"
  retention_in_days = var.api_access_log_retention_days
  tags              = var.tags
}

resource "aws_apigatewayv2_domain_name" "api" {
  count = var.api_enable_custom_domain && local.api_fqdn != null && var.api_certificate_arn != null ? 1 : 0

  domain_name = local.api_fqdn

  domain_name_configuration {
    certificate_arn = var.api_certificate_arn
    endpoint_type   = "REGIONAL"
    security_policy = "TLS_1_2"
  }

  tags = var.tags
}

resource "aws_apigatewayv2_api_mapping" "api" {
  count       = length(aws_apigatewayv2_domain_name.api) > 0 ? 1 : 0
  api_id      = aws_apigatewayv2_api.this.id
  domain_name = aws_apigatewayv2_domain_name.api[0].id
  stage       = aws_apigatewayv2_stage.default.name
}

resource "aws_route53_record" "api_alias" {
  count   = length(aws_apigatewayv2_domain_name.api) > 0 && local.zone_id != null ? 1 : 0
  zone_id = local.zone_id
  name    = local.api_fqdn
  type    = "A"

  alias {
    name                   = aws_apigatewayv2_domain_name.api[0].domain_name_configuration[0].target_domain_name
    zone_id                = aws_apigatewayv2_domain_name.api[0].domain_name_configuration[0].hosted_zone_id
    evaluate_target_health = false
  }
}
