data "aws_region" "current" {}

resource "aws_sqs_queue" "main" {
  name                              = var.sqs_queue_name
  message_retention_seconds         = var.message_retention_seconds
  visibility_timeout_seconds        = var.visibility_timeout_seconds
  kms_master_key_id                 = var.sqs_kms_key_arn
  kms_data_key_reuse_period_seconds = 300

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq.arn
    maxReceiveCount     = 5
  })

  tags = var.tags
}

resource "aws_sqs_queue" "dlq" {
  name                              = "${var.sqs_queue_name}-dlq"
  message_retention_seconds         = 1209600
  kms_master_key_id                 = var.sqs_kms_key_arn
  kms_data_key_reuse_period_seconds = 300

  tags = var.tags
}

resource "aws_cloudwatch_event_rule" "sqs" {
  count         = var.event_rule_enabled ? 1 : 0
  name          = "${var.name_prefix}-events"
  description   = "Route events to SQS"
  event_pattern = var.event_rule_pattern

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "sqs" {
  count = var.event_rule_enabled ? 1 : 0
  rule  = aws_cloudwatch_event_rule.sqs[0].name
  arn   = aws_sqs_queue.main.arn
}

# ── Scheduled SFTP fetch trigger ──────────────────────────────────────────

resource "aws_cloudwatch_event_rule" "sftp_fetch_schedule" {
  count               = var.sftp_schedule_enabled ? 1 : 0
  name                = "${var.name_prefix}-sftp-fetch-schedule"
  description         = "Periodic trigger for bastion SFTP fetch"
  schedule_expression = var.sftp_schedule_expression

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "sftp_fetch_ssm" {
  count    = var.sftp_schedule_enabled ? 1 : 0
  rule     = aws_cloudwatch_event_rule.sftp_fetch_schedule[0].name
  arn = "arn:aws:ssm:${data.aws_region.current.region}::document/AWS-RunShellScript"
  role_arn = var.sftp_ssm_role_arn

  run_command_targets {
    key    = "InstanceIds"
    values = [var.sftp_ssm_target_instance_id]
  }

  input = jsonencode({
    commands = ["/opt/fetch-transactions.sh"]
  })
}

# ── S3 object-created trigger ────────────────────────────────────────────

resource "aws_cloudwatch_event_rule" "s3_object_created" {
  count       = var.s3_event_rule_enabled ? 1 : 0
  name        = "${var.name_prefix}-s3-object-created"
  description = "Route S3 PutObject events to SQS for transaction ingestion"

  event_pattern = jsonencode({
    source        = ["aws.s3"]
    "detail-type" = ["Object Created"]
    detail = {
      bucket = { name = [var.s3_event_bucket_name] }
      object = { key = [{ prefix = var.s3_event_key_prefix }] }
    }
  })

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "s3_ingestion_sqs" {
  count = var.s3_event_rule_enabled ? 1 : 0
  rule  = aws_cloudwatch_event_rule.s3_object_created[0].name
  arn   = aws_sqs_queue.main.arn
}

# ── SQS queue policy for all EventBridge rules ───────────────────────────

locals {
  any_eventbridge_rule = var.event_rule_enabled || var.s3_event_rule_enabled
  eventbridge_rule_arns = compact([
    var.event_rule_enabled ? aws_cloudwatch_event_rule.sqs[0].arn : "",
    var.s3_event_rule_enabled ? aws_cloudwatch_event_rule.s3_object_created[0].arn : "",
  ])
}

resource "aws_sqs_queue_policy" "allow_eventbridge" {
  count     = local.any_eventbridge_rule ? 1 : 0
  queue_url = aws_sqs_queue.main.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "events.amazonaws.com" },
      Action    = "sqs:SendMessage",
      Resource  = aws_sqs_queue.main.arn,
      Condition = {
        ArnEquals = {
          "aws:SourceArn" = local.eventbridge_rule_arns #Allow SFTP schedule and S3 object created rule to send message
        }
      }
    }]
  })
}

resource "aws_ses_domain_identity" "this" {
  count  = var.ses_domain != null ? 1 : 0
  domain = var.ses_domain
}

resource "aws_route53_record" "ses_verification" {
  count   = var.ses_domain != null && var.route53_zone_id != null ? 1 : 0
  zone_id = var.route53_zone_id
  name    = "_amazonses.${var.ses_domain}"
  type    = "TXT"
  ttl     = 600
  records = [aws_ses_domain_identity.this[0].verification_token]
}

resource "aws_ses_domain_dkim" "this" {
  count  = var.ses_domain != null ? 1 : 0
  domain = var.ses_domain
}

resource "aws_route53_record" "ses_dkim" {
  count   = var.ses_domain != null && var.route53_zone_id != null ? 3 : 0
  zone_id = var.route53_zone_id
  name    = "${aws_ses_domain_dkim.this[0].dkim_tokens[count.index]}._domainkey.${var.ses_domain}"
  type    = "CNAME"
  ttl     = 600
  records = ["${aws_ses_domain_dkim.this[0].dkim_tokens[count.index]}.dkim.amazonses.com"]
}

resource "aws_ses_email_identity" "this" {
  for_each = toset(var.ses_email_identities)
  email    = each.value
}
