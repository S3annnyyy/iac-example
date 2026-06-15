resource "aws_db_subnet_group" "this" {
  name       = "${var.name_prefix}-db-subnets"
  subnet_ids = var.db_subnet_ids

  tags = merge(var.tags, { Name = "${var.name_prefix}-db-subnets" })
}

resource "aws_db_instance" "this" {
  identifier                 = "${var.name_prefix}-db"
  engine                     = var.rds_engine
  engine_version             = var.rds_engine_version
  instance_class             = var.rds_instance_class
  allocated_storage          = var.rds_allocated_storage
  db_name                    = var.rds_db_name
  username                   = var.rds_username
  password                   = var.rds_password
  port                       = var.rds_port
  multi_az                   = var.rds_multi_az
  storage_encrypted          = true
  kms_key_id                 = var.rds_kms_key_arn
  vpc_security_group_ids     = [var.rds_sg_id]
  db_subnet_group_name       = aws_db_subnet_group.this.name
  backup_retention_period    = var.rds_backup_retention
  deletion_protection        = var.rds_deletion_protection
  skip_final_snapshot        = var.rds_skip_final_snapshot
  final_snapshot_identifier  = var.rds_skip_final_snapshot ? null : "${var.name_prefix}-final"
  publicly_accessible        = false
  auto_minor_version_upgrade = true

  tags = merge(var.tags, { Name = "${var.name_prefix}-db" })
}

resource "aws_elasticache_subnet_group" "this" {
  name       = "${var.name_prefix}-redis-subnets"
  subnet_ids = var.db_subnet_ids

  tags = merge(var.tags, { Name = "${var.name_prefix}-redis-subnets" })
}

resource "aws_elasticache_replication_group" "this" {
  replication_group_id       = "${var.name_prefix}-redis"
  description                = "${var.name_prefix} redis replication group"
  engine                     = "redis"
  engine_version             = var.redis_engine_version
  node_type                  = var.redis_node_type
  port                       = var.redis_port
  num_cache_clusters         = var.redis_num_cache_clusters
  automatic_failover_enabled = var.redis_multi_az
  multi_az_enabled           = var.redis_multi_az
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  auth_token                 = var.redis_auth_token
  security_group_ids         = [var.redis_sg_id]
  subnet_group_name          = aws_elasticache_subnet_group.this.name
  kms_key_id                 = var.redis_kms_key_arn

  tags = merge(var.tags, { Name = "${var.name_prefix}-redis" })
}
