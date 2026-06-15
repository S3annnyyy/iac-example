data "aws_ssm_parameter" "ami" {
  name = var.ami_ssm_parameter
}

resource "aws_instance" "bastion" {
  count = var.enabled ? 1 : 0

  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.instance_type
  subnet_id                   = var.public_subnet_ids[0]
  vpc_security_group_ids      = [var.bastion_sg_id]
  iam_instance_profile        = var.bastion_instance_profile_name
  key_name                    = var.enable_sftp_fetch ? aws_key_pair.sftp_bastion[0].key_name : var.key_name
  associate_public_ip_address = true

  user_data = var.enable_sftp_fetch ? base64encode(<<-EOT
    #!/bin/bash
    set -euo pipefail

    # Install sshpass (requires EPEL on Amazon Linux 2)
    dnf install -y sshpass

    # Capture bank SFTP + S3 values from Terraform at provisioning time
    BANK_HOST='${var.sftp_host}'
    BANK_PORT='${var.sftp_port}'
    BANK_USER='${var.sftp_username}'
    BANK_PASS='${var.sftp_password}'
    BANK_DIR='${var.sftp_remote_dir}'
    S3_BUCKET='${var.s3_bucket}'
    S3_PREFIX='${var.s3_prefix}'
    AWS_REGION='${var.region}'

    # Write the fetch script — bash expands $BANK_* / $S3_* at write time
    cat > /opt/fetch-transactions.sh << FETCHSCRIPT
    #!/bin/bash
    set -euo pipefail

    BANK_HOST="$BANK_HOST"
    BANK_PORT="$BANK_PORT"
    BANK_USER="$BANK_USER"
    BANK_PASS="$BANK_PASS"
    BANK_DIR="$BANK_DIR"
    S3_BUCKET="$S3_BUCKET"
    S3_PREFIX="$S3_PREFIX"
    AWS_REGION="$AWS_REGION"

    TMPDIR=\$(mktemp -d)
    trap 'rm -rf "\$TMPDIR"' EXIT

    BATCHFILE=\$(mktemp)
    printf "lcd \$TMPDIR\ncd \$BANK_DIR\nmget *.csv\nquit\n" > "\$BATCHFILE"

    sshpass -p "\$BANK_PASS" sftp \\
      -o StrictHostKeyChecking=no \\
      -o BatchMode=no \\
      -P "\$BANK_PORT" \\
      -b "\$BATCHFILE" \\
      "\$BANK_USER@\$BANK_HOST"

    rm -f "\$BATCHFILE"

    count=0
    for f in "\$TMPDIR"/*.csv; do
      [ -f "\$f" ] || { echo "No CSV files found on bank SFTP"; exit 0; }
      filename=\$(basename "\$f")
      aws s3 cp "\$f" "s3://\$S3_BUCKET/\$S3_PREFIX\$filename" --region "\$AWS_REGION"
      echo "Uploaded: \$filename"
      count=\$((count + 1))
    done

    echo "Fetch complete: \$count file(s)"
    FETCHSCRIPT

    chmod +x /opt/fetch-transactions.sh
  EOT
  ) : null

  metadata_options {
    http_tokens = "required"
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-bastion" })
}

# ── SFTP-fetch SSH key + Secrets Manager ────────────────────────────────────
# The ECS transaction service uses this key to SSH into the bastion and
# trigger the fetch script.

resource "tls_private_key" "sftp_bastion" {
  count     = var.enable_sftp_fetch ? 1 : 0
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "sftp_bastion" {
  count      = var.enable_sftp_fetch ? 1 : 0
  key_name   = "${var.name_prefix}-sftp-bastion-key"
  public_key = tls_private_key.sftp_bastion[0].public_key_openssh
}

resource "aws_secretsmanager_secret" "sftp_bastion_key" {
  count                   = var.enable_sftp_fetch ? 1 : 0
  name                    = "${var.name_prefix}-sftp-bastion-private-key"
  recovery_window_in_days = 0

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "sftp_bastion_key" {
  count         = var.enable_sftp_fetch ? 1 : 0
  secret_id     = aws_secretsmanager_secret.sftp_bastion_key[0].id
  secret_string = tls_private_key.sftp_bastion[0].private_key_pem
}
