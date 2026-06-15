locals {
  services = {
    for name, svc in var.ecs_services :
    name => merge(
      svc,
      {
        path_patterns                     = length(try(svc.path_patterns, [])) > 0 ? svc.path_patterns : ["/${name}*"]
        capacity_provider                 = try(svc.capacity_provider, name)
        instance_type                     = coalesce(try(svc.instance_type, null), var.ecs_instance_type)
        instance_desired                  = coalesce(try(svc.instance_desired, null), var.ecs_instance_desired)
        instance_min                      = coalesce(try(svc.instance_min, null), var.ecs_instance_min)
        instance_max                      = coalesce(try(svc.instance_max, null), var.ecs_instance_max)
        capacity_provider_target_capacity = coalesce(try(svc.capacity_provider_target_capacity, null), var.ecs_capacity_provider_target_capacity)
        gpu_count                         = coalesce(try(svc.gpu_count, null), 0)
        ami_ssm_parameter                 = coalesce(try(svc.ami_ssm_parameter, null), coalesce(try(svc.gpu_count, null), 0) > 0 ? var.gpu_ami_ssm_parameter : var.ecs_ami_ssm_parameter)
        health_check_grace_period_seconds = coalesce(try(svc.health_check_grace_period_seconds, null), coalesce(try(svc.gpu_count, null), 0) > 0 ? 300 : 60)
        model_store_enabled               = coalesce(try(svc.model_store_enabled, null), false)
        model_s3_uri                      = try(svc.model_s3_uri, null) != null ? svc.model_s3_uri : var.model_store_s3_uri
        model_dir_name                    = coalesce(try(svc.model_dir_name, null), var.model_store_dir_name)
        model_mount_point                 = coalesce(try(svc.model_mount_point, null), var.model_store_mount_point)
        model_container_mount_path        = coalesce(try(svc.model_container_mount_path, null), var.model_store_container_mount_path)
        root_volume_size                  = try(svc.root_volume_size, null) != null ? svc.root_volume_size : (coalesce(try(svc.gpu_count, null), 0) > 0 ? 150 : null)
        root_volume_type                  = try(svc.root_volume_type, null) != null ? svc.root_volume_type : ((try(svc.root_volume_size, null) != null || coalesce(try(svc.gpu_count, null), 0) > 0) ? "gp3" : null)
        root_volume_iops                  = try(svc.root_volume_iops, null)
        root_volume_throughput            = try(svc.root_volume_throughput, null)
        docker_data_device                = coalesce(try(svc.docker_data_device, null), var.gpu_docker_data_device)
        docker_data_mount_point           = coalesce(try(svc.docker_data_mount_point, null), var.gpu_docker_data_mount_point)
        docker_data_root                  = coalesce(try(svc.docker_data_root, null), var.gpu_docker_data_root, "${trimsuffix(coalesce(try(svc.docker_data_mount_point, null), var.gpu_docker_data_mount_point), "/")}/docker")
        environment = merge(
          coalesce(try(svc.gpu_count, null), 0) > 0 ? {
            LLM_ENFORCE_EAGER = "true"
          } : {},
          try(svc.environment, {}),
          coalesce(try(svc.model_store_enabled, null), false) && var.model_store_efs_file_system_id != null ? {
            LLM_LOCAL_MODEL_DIR = "${trimsuffix(coalesce(try(svc.model_container_mount_path, null), var.model_store_container_mount_path), "/")}/${coalesce(try(svc.model_dir_name, null), var.model_store_dir_name)}"
          } : {}
        )
      }
    )
  }
  service_keys                  = sort(keys(local.services))
  default_capacity_provider_key = length(local.service_keys) > 0 ? local.service_keys[0] : null
  ami_ssm_parameters            = toset([for svc in values(local.services) : svc.ami_ssm_parameter])
  autoscaled_services           = { for name, svc in local.services : name => svc if var.enable_service_autoscaling }
}

data "aws_ssm_parameter" "ecs_ami" {
  for_each = local.ami_ssm_parameters
  name     = each.value
}

resource "aws_ecs_cluster" "this" {
  name = "${var.name_prefix}-ecs"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = var.tags
}

resource "aws_launch_template" "service" {
  for_each      = local.services
  name_prefix   = "${var.name_prefix}-${each.key}-"
  image_id      = data.aws_ssm_parameter.ecs_ami[each.value.ami_ssm_parameter].value
  instance_type = each.value.instance_type
  key_name      = var.ecs_key_name

  iam_instance_profile {
    name = var.ecs_instance_profile_name
  }

  vpc_security_group_ids = [var.ecs_instance_sg_id]

  dynamic "block_device_mappings" {
    for_each = each.value.root_volume_size != null ? [1] : []
    content {
      device_name = "/dev/xvda"

      ebs {
        delete_on_termination = true
        encrypted             = true
        volume_size           = each.value.root_volume_size
        volume_type           = each.value.root_volume_type
        iops                  = each.value.root_volume_iops
        throughput            = each.value.root_volume_throughput
      }
    }
  }

  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -euxo pipefail
    mkdir -p /etc/ecs
    echo "ECS_CLUSTER=${aws_ecs_cluster.this.name}" >> /etc/ecs/ecs.config
    %{if each.value.gpu_count > 0~}
    echo "ECS_ENABLE_GPU_SUPPORT=true" >> /etc/ecs/ecs.config
    %{endif~}
    %{if each.value.gpu_count > 0 || each.value.model_store_enabled~}
    echo "MODEL_STORE_MOUNT_TARGETS=${length(var.model_store_efs_mount_target_ids)}"
    if command -v dnf >/dev/null 2>&1; then
      dnf install -y awscli amazon-efs-utils python3-botocore xfsprogs util-linux rsync docker ecs-init${each.value.gpu_count > 0 ? " nvidia-container-toolkit" : ""}
    elif command -v yum >/dev/null 2>&1; then
      yum install -y awscli amazon-efs-utils python3-botocore xfsprogs util-linux rsync docker ecs-init${each.value.gpu_count > 0 ? " nvidia-container-toolkit" : ""}
    elif command -v apt-get >/dev/null 2>&1; then
      apt-get update
      apt-get install -y awscli amazon-efs-utils python3-botocore nfs-common xfsprogs util-linux rsync docker.io ecs-init${each.value.gpu_count > 0 ? " nvidia-container-toolkit" : ""}
    else
      echo "Unsupported package manager for service bootstrap" >&2
      exit 1
    fi

    %{if each.value.gpu_count > 0~}
    if ! command -v nvidia-container-runtime >/dev/null 2>&1; then
      echo "nvidia-container-runtime is required for GPU-backed ECS tasks" >&2
      exit 1
    fi
    %{endif~}

    systemctl enable docker
    systemctl start docker

    DOCKER_DATA_DEVICE="${each.value.docker_data_device}"
    DOCKER_DATA_MOUNT_POINT="${each.value.docker_data_mount_point}"
    DOCKER_DATA_ROOT="${each.value.docker_data_root}"
    DOCKER_DAEMON_DATA_ROOT_JSON=""

    if [[ -b "$${DOCKER_DATA_DEVICE}" ]]; then
      mkdir -p "$${DOCKER_DATA_MOUNT_POINT}"

      CURRENT_FSTYPE="$(blkid -o value -s TYPE "$${DOCKER_DATA_DEVICE}" || true)"

      if ! mountpoint -q "$${DOCKER_DATA_MOUNT_POINT}"; then
        if [[ -z "$${CURRENT_FSTYPE}" ]]; then
          mkfs -t xfs -f "$${DOCKER_DATA_DEVICE}"
          CURRENT_FSTYPE="xfs"
        fi

        UUID_VALUE="$(blkid -o value -s UUID "$${DOCKER_DATA_DEVICE}")"
        if [[ -z "$${UUID_VALUE}" ]]; then
          echo "Could not determine UUID for $${DOCKER_DATA_DEVICE}" >&2
          exit 1
        fi

        if ! grep -q "$${UUID_VALUE}" /etc/fstab; then
          echo "UUID=$${UUID_VALUE} $${DOCKER_DATA_MOUNT_POINT} $${CURRENT_FSTYPE} defaults,nofail 0 2" >> /etc/fstab
        fi

        mount "$${DOCKER_DATA_MOUNT_POINT}"
      fi

      mkdir -p "$${DOCKER_DATA_ROOT}"

      systemctl stop docker || true

      if [[ -d /var/lib/docker && ! -L /var/lib/docker ]] && [[ -n "$(ls -A /var/lib/docker 2>/dev/null || true)" ]]; then
        rsync -aHAX --delete /var/lib/docker/ "$${DOCKER_DATA_ROOT}/"
      fi

      DOCKER_DAEMON_DATA_ROOT_JSON="  \"data-root\": \"$${DOCKER_DATA_ROOT}\","
    fi

    mkdir -p /etc/docker
    if [[ -n "$${DOCKER_DAEMON_DATA_ROOT_JSON}" ]]; then
      cat >/etc/docker/daemon.json <<JSON
    {
    $${DOCKER_DAEMON_DATA_ROOT_JSON}
    %{if each.value.gpu_count > 0~}
      "runtimes": {
        "nvidia": {
          "path": "nvidia-container-runtime",
          "runtimeArgs": []
        }
      }
    %{else~}
      "log-driver": "json-file"
    %{endif~}
    }
    JSON
    %{if each.value.gpu_count > 0~}
    else
      cat >/etc/docker/daemon.json <<JSON
    {
      "runtimes": {
        "nvidia": {
          "path": "nvidia-container-runtime",
          "runtimeArgs": []
        }
      }
    }
    JSON
    fi
    %{else~}
    fi
    %{endif~}

    systemctl enable docker
    systemctl restart docker

    %{if each.value.model_store_enabled && var.model_store_efs_file_system_id != null~}
    mkdir -p "${each.value.model_mount_point}"
    if ! mountpoint -q "${each.value.model_mount_point}"; then
      EFS_MOUNT_SUCCESS=0
      for attempt in $(seq 1 20); do
        if mount -t efs -o tls,_netdev${var.model_store_efs_access_point_id != null ? ",accesspoint=${var.model_store_efs_access_point_id}" : ""} "${var.model_store_efs_file_system_id}:/" "${each.value.model_mount_point}"; then
          EFS_MOUNT_SUCCESS=1
          break
        fi

        echo "EFS mount attempt $${attempt}/20 failed; waiting for mount targets and DNS to become ready" >&2
        sleep 15
      done

      if [[ "$${EFS_MOUNT_SUCCESS}" -ne 1 ]]; then
        echo "Unable to mount EFS ${var.model_store_efs_file_system_id} after repeated attempts" >&2
        exit 1
      fi
    fi

    if ! grep -q '${each.value.model_mount_point} efs ' /etc/fstab; then
      echo '${var.model_store_efs_file_system_id}:/ ${each.value.model_mount_point} efs _netdev,tls${var.model_store_efs_access_point_id != null ? ",accesspoint=${var.model_store_efs_access_point_id}" : ""} 0 0' >> /etc/fstab
    fi

    mkdir -p "${trimsuffix(each.value.model_mount_point, "/")}/${each.value.model_dir_name}"
    %{if each.value.model_s3_uri != null~}
    if ! [[ -f "${trimsuffix(each.value.model_mount_point, "/")}/${each.value.model_dir_name}/config.json" ]] || ! find "${trimsuffix(each.value.model_mount_point, "/")}/${each.value.model_dir_name}" -maxdepth 1 -type f \( -name '*.safetensors' -o -name 'pytorch_model*.bin' \) | grep -q .; then
      aws s3 sync "${each.value.model_s3_uri}" "${trimsuffix(each.value.model_mount_point, "/")}/${each.value.model_dir_name}/"
    fi

    if ! [[ -f "${trimsuffix(each.value.model_mount_point, "/")}/${each.value.model_dir_name}/config.json" ]] || ! find "${trimsuffix(each.value.model_mount_point, "/")}/${each.value.model_dir_name}" -maxdepth 1 -type f \( -name '*.safetensors' -o -name 'pytorch_model*.bin' \) | grep -q .; then
      echo "Service model snapshot is incomplete in ${trimsuffix(each.value.model_mount_point, "/")}/${each.value.model_dir_name}" >&2
      exit 1
    fi
    %{endif~}
    %{endif~}

    systemctl enable ecs

    # ecs.service is ordered After=cloud-final.service, so starting it
    # synchronously from cloud-init would deadlock first boot.
    if ! docker ps -a --format '{{.Names}}' | grep -qx 'ecs-agent'; then
      /usr/libexec/amazon-ecs-init pre-start
      /usr/libexec/amazon-ecs-init start
    fi
    %{endif~}
    EOF
  )

  metadata_options {
    http_tokens = "required"
  }

  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.tags, { Name = "${var.name_prefix}-${each.key}" })
  }
}

resource "aws_autoscaling_group" "service" {
  for_each                  = local.services
  name                      = "${var.name_prefix}-${each.key}-asg"
  max_size                  = each.value.instance_max
  min_size                  = each.value.instance_min
  desired_capacity          = each.value.instance_desired
  vpc_zone_identifier       = var.private_subnet_ids
  health_check_type         = "EC2"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.service[each.key].id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-${each.key}"
    propagate_at_launch = true
  }

  lifecycle {
    ignore_changes = [desired_capacity]
  }
}

resource "aws_ecs_capacity_provider" "service" {
  for_each = local.services
  name     = "${var.name_prefix}-${each.key}-cp"

  auto_scaling_group_provider {
    auto_scaling_group_arn = aws_autoscaling_group.service[each.key].arn

    managed_scaling {
      status                    = "ENABLED"
      target_capacity           = each.value.capacity_provider_target_capacity
      minimum_scaling_step_size = 1
      maximum_scaling_step_size = 4
    }

    managed_termination_protection = "DISABLED"
  }

  tags = var.tags
}

resource "aws_ecs_cluster_capacity_providers" "this" {
  cluster_name       = aws_ecs_cluster.this.name
  capacity_providers = [for key in local.service_keys : aws_ecs_capacity_provider.service[key].name]

  dynamic "default_capacity_provider_strategy" {
    for_each = local.default_capacity_provider_key != null ? [local.default_capacity_provider_key] : []
    content {
      capacity_provider = aws_ecs_capacity_provider.service[default_capacity_provider_strategy.value].name
      base              = 1
      weight            = 100
    }
  }
}

resource "aws_lb" "this" {
  name               = "${var.name_prefix}-alb"
  load_balancer_type = "application"
  subnets            = var.public_subnet_ids
  security_groups    = [var.alb_sg_id]
  idle_timeout       = var.alb_idle_timeout

  dynamic "access_logs" {
    for_each = var.alb_access_logs_bucket != null ? [1] : []
    content {
      bucket  = var.alb_access_logs_bucket
      enabled = true
    }
  }

  tags = var.tags
}

resource "aws_lb_target_group" "service" {
  for_each = local.services

  name        = substr("${var.name_prefix}-${each.key}", 0, 32)
  port        = each.value.container_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    path                = each.value.health_check_path
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }

  tags = var.tags
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  dynamic "default_action" {
    for_each = var.alb_acm_certificate_arn != null ? [1] : []
    content {
      type = "redirect"
      redirect {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }

  dynamic "default_action" {
    for_each = var.alb_acm_certificate_arn == null ? [1] : []
    content {
      type             = "forward"
      target_group_arn = aws_lb_target_group.service[local.service_keys[0]].arn
    }
  }
}

resource "aws_lb_listener" "https" {
  count             = var.alb_acm_certificate_arn != null ? 1 : 0
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  certificate_arn   = var.alb_acm_certificate_arn
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.service[local.service_keys[0]].arn
  }
}

locals {
  listener_arn = length(aws_lb_listener.https) > 0 ? aws_lb_listener.https[0].arn : aws_lb_listener.http.arn
}

resource "aws_lb_listener_rule" "service" {
  for_each     = local.services
  listener_arn = local.listener_arn
  priority     = 100 + index(local.service_keys, each.key)

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.service[each.key].arn
  }

  condition {
    path_pattern {
      values = each.value.path_patterns
    }
  }
}

resource "aws_cloudwatch_log_group" "service" {
  for_each          = local.services
  name              = "/ecs/${var.name_prefix}/${each.key}"
  retention_in_days = 30
  tags              = var.tags
}

resource "aws_ecs_task_definition" "service" {
  for_each                 = local.services
  family                   = "${var.name_prefix}-${each.key}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = tostring(each.value.cpu)
  memory                   = tostring(each.value.memory)
  execution_role_arn       = var.task_execution_role_arn
  task_role_arn            = var.task_role_arn
  container_definitions = jsonencode([
    {
      name  = each.key
      image = each.value.container_image
      portMappings = [
        {
          containerPort = each.value.container_port
          hostPort      = each.value.container_port
          protocol      = "tcp"
        }
      ]
      environment = [
        for k, v in each.value.environment :
        { name = k, value = v }
      ]
      mountPoints = each.value.model_store_enabled && var.model_store_efs_file_system_id != null ? [
        {
          sourceVolume  = "model-store"
          containerPath = "${trimsuffix(each.value.model_container_mount_path, "/")}/${each.value.model_dir_name}"
          readOnly      = true
        }
      ] : []
      resourceRequirements = each.value.gpu_count > 0 ? [
        {
          type  = "GPU"
          value = tostring(each.value.gpu_count)
        }
      ] : []
      secrets = [
        for k, v in each.value.secrets :
        { name = k, valueFrom = v }
      ]
      logConfiguration = {
        logDriver = "awslogs",
        options = {
          awslogs-group         = aws_cloudwatch_log_group.service[each.key].name,
          awslogs-region        = var.region,
          awslogs-stream-prefix = each.key
        }
      }
    }
  ])

  dynamic "volume" {
    for_each = each.value.model_store_enabled && var.model_store_efs_file_system_id != null ? [1] : []
    content {
      name      = "model-store"
      host_path = "${trimsuffix(each.value.model_mount_point, "/")}/${each.value.model_dir_name}"
    }
  }

  tags = var.tags
}

resource "aws_ecs_service" "service" {
  for_each        = local.services
  name            = "${var.name_prefix}-${each.key}"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.service[each.key].arn
  desired_count   = each.value.desired_count

  ordered_placement_strategy {
    type  = "spread"
    field = "attribute:ecs.availability-zone"
  }

  ordered_placement_strategy {
    type  = "spread"
    field = "instanceId"
  }
  
  capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.service[each.key].name
    weight            = 1
  }

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.ecs_tasks_sg_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.service[each.key].arn
    container_name   = each.key
    container_port   = each.value.container_port
  }

  deployment_minimum_healthy_percent = 50
  deployment_maximum_percent         = 200
  health_check_grace_period_seconds  = each.value.health_check_grace_period_seconds

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  depends_on = [
    aws_ecs_cluster_capacity_providers.this,
    aws_lb_listener_rule.service,
  ]

  tags = var.tags
}

resource "aws_appautoscaling_target" "service" {
  for_each           = local.autoscaled_services
  max_capacity       = each.value.desired_count * 2
  min_capacity       = 1
  resource_id        = "service/${aws_ecs_cluster.this.name}/${aws_ecs_service.service[each.key].name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

resource "aws_appautoscaling_policy" "service_cpu" {
  for_each           = local.autoscaled_services
  name               = "${var.name_prefix}-${each.key}-cpu"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.service[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.service[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.service[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    target_value       = var.service_target_cpu
    scale_in_cooldown  = 60
    scale_out_cooldown = 60
  }
}

resource "aws_appautoscaling_policy" "service_memory" {
  for_each           = local.autoscaled_services
  name               = "${var.name_prefix}-${each.key}-memory"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.service[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.service[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.service[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageMemoryUtilization"
    }
    target_value       = var.service_target_memory
    scale_in_cooldown  = 60
    scale_out_cooldown = 60
  }
}
