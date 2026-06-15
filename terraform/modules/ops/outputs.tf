output "cloudtrail_bucket_name" {
  value       = length(aws_s3_bucket.cloudtrail) > 0 ? aws_s3_bucket.cloudtrail[0].bucket : null
  description = "CloudTrail bucket name."
}
