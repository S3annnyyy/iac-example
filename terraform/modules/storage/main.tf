locals {
  sftp_bucket_name   = coalesce(var.sftp_bucket_name, "${var.name_prefix}-sftp")
  backup_bucket_name = coalesce(var.backup_bucket_name, "${var.name_prefix}-backups")
  llm_model_mount_target_subnets = {
    for idx, subnet_id in var.private_subnet_ids : tostring(idx) => subnet_id
  }
}

resource "aws_efs_file_system" "llm_model" {
  count = var.enable_model_store_efs ? 1 : 0

  creation_token = "${var.name_prefix}-llm-model"
  encrypted      = true

  tags = merge(var.tags, { Name = "${var.name_prefix}-llm-model-efs" })
}

resource "aws_efs_mount_target" "llm_model" {
  for_each = var.enable_model_store_efs ? local.llm_model_mount_target_subnets : {}

  file_system_id  = aws_efs_file_system.llm_model[0].id
  subnet_id       = each.value
  security_groups = [var.efs_sg_id]
}

resource "aws_efs_access_point" "llm_model" {
  count = var.enable_model_store_efs ? 1 : 0

  file_system_id = aws_efs_file_system.llm_model[0].id

  root_directory {
    path = "/"
    creation_info {
      owner_gid   = 0
      owner_uid   = 0
      permissions = "755"
    }
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-llm-model-ap" })
}

resource "aws_s3_bucket" "sftp" {
  bucket        = local.sftp_bucket_name
  force_destroy = var.force_destroy

  tags = merge(var.tags, { Name = local.sftp_bucket_name })
}

resource "aws_s3_bucket_versioning" "sftp" {
  bucket = aws_s3_bucket.sftp.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "sftp" {
  bucket                  = aws_s3_bucket.sftp.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "sftp" {
  bucket = aws_s3_bucket.sftp.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "sftp" {
  bucket = aws_s3_bucket.sftp.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.s3_kms_key_arn
      sse_algorithm     = "aws:kms"
    }
  }
}

#Lets S3 notify EventBridge when new files come in
resource "aws_s3_bucket_notification" "sftp" {
  count       = var.enable_s3_eventbridge ? 1 : 0
  bucket      = aws_s3_bucket.sftp.id
  eventbridge = true
}

resource "aws_s3_bucket" "backup" {
  bucket        = local.backup_bucket_name
  force_destroy = var.force_destroy

  tags = merge(var.tags, { Name = local.backup_bucket_name })
}

resource "aws_s3_bucket_versioning" "backup" {
  bucket = aws_s3_bucket.backup.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "backup" {
  bucket                  = aws_s3_bucket.backup.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "backup" {
  bucket = aws_s3_bucket.backup.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backup" {
  bucket = aws_s3_bucket.backup.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.s3_kms_key_arn
      sse_algorithm     = "aws:kms"
    }
  }
}


