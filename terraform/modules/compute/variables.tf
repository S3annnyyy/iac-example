variable "name_prefix" {
  type        = string
  description = "Name prefix for resources."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources."
  default     = {}
}

variable "region" {
  type        = string
  description = "AWS region."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "public_subnet_ids" {
  type        = list(string)
  description = "Public subnet IDs."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs."
}

variable "alb_sg_id" {
  type        = string
  description = "ALB security group ID."
}

variable "ecs_tasks_sg_id" {
  type        = string
  description = "ECS tasks security group ID."
}

variable "ecs_instance_sg_id" {
  type        = string
  description = "ECS instances security group ID."
}

variable "ecs_instance_profile_name" {
  type        = string
  description = "IAM instance profile name for ECS instances."
}

variable "task_execution_role_arn" {
  type        = string
  description = "ECS task execution role ARN."
}

variable "task_role_arn" {
  type        = string
  description = "ECS task role ARN."
}

variable "ecs_instance_type" {
  type        = string
  description = "Default EC2 instance type for dedicated non-LLM service capacity."
}

variable "ecs_ami_ssm_parameter" {
  type        = string
  description = "SSM parameter for ECS optimized AMI."
}

variable "gpu_ami_ssm_parameter" {
  type        = string
  description = "Default SSM parameter for GPU-capable service AMIs."
  default     = "/aws/service/deeplearning/ami/x86_64/base-with-single-cuda-amazon-linux-2023/latest/ami-id"
}

variable "ecs_instance_desired" {
  type        = number
  description = "Default desired instance count for each dedicated non-LLM service pool."
}

variable "ecs_instance_min" {
  type        = number
  description = "Default minimum instance count for each dedicated non-LLM service pool."
}

variable "ecs_instance_max" {
  type        = number
  description = "Default maximum instance count for each dedicated non-LLM service pool."
}

variable "ecs_key_name" {
  type        = string
  description = "Optional SSH key name for ECS instances."
  default     = null
}

variable "ecs_services" {
  type = map(object({
    container_image                   = string
    container_port                    = number
    cpu                               = number
    memory                            = number
    desired_count                     = number
    health_check_path                 = string
    environment                       = optional(map(string), {})
    secrets                           = optional(map(string), {})
    path_patterns                     = optional(list(string), [])
    instance_type                     = optional(string)
    instance_desired                  = optional(number)
    instance_min                      = optional(number)
    instance_max                      = optional(number)
    gpu_count                         = optional(number)
    ami_ssm_parameter                 = optional(string)
    health_check_grace_period_seconds = optional(number)
    model_store_enabled               = optional(bool)
    model_s3_uri                      = optional(string)
    model_dir_name                    = optional(string)
    model_mount_point                 = optional(string)
    model_container_mount_path        = optional(string)
    root_volume_size                  = optional(number)
    root_volume_type                  = optional(string)
    root_volume_iops                  = optional(number)
    root_volume_throughput            = optional(number)
    docker_data_device                = optional(string)
    docker_data_mount_point           = optional(string)
    docker_data_root                  = optional(string)
  }))
  description = "ECS service definitions."
}

variable "model_store_efs_file_system_id" {
  type        = string
  description = "EFS file system ID for service model weights."
  default     = null
}

variable "model_store_efs_access_point_id" {
  type        = string
  description = "Optional EFS access point ID for service model weights."
  default     = null
}

variable "model_store_efs_mount_target_ids" {
  type        = list(string)
  description = "EFS mount target IDs for service model weights."
  default     = []
}

variable "model_store_s3_uri" {
  type        = string
  description = "Default S3 URI prefix to sync service model weights into EFS."
  default     = null
}

variable "model_store_dir_name" {
  type        = string
  description = "Default directory name inside the EFS mount that contains model weights."
  default     = "Qwen2.5-1.5B-Instruct"
}

variable "model_store_mount_point" {
  type        = string
  description = "Default host mount point for the service EFS model store."
  default     = "/mnt/llm-models"
}

variable "model_store_container_mount_path" {
  type        = string
  description = "Default container mount path for service model weights."
  default     = "/models"
}

variable "gpu_docker_data_device" {
  type        = string
  description = "Default block device to use for GPU-service Docker data-root relocation."
  default     = "/dev/nvme1n1"
}

variable "gpu_docker_data_mount_point" {
  type        = string
  description = "Default host mount point for GPU-service Docker data relocation."
  default     = "/data"
}

variable "gpu_docker_data_root" {
  type        = string
  description = "Optional default Docker data-root for GPU services. Defaults to <mount_point>/docker when unset."
  default     = null
}

variable "alb_acm_certificate_arn" {
  type        = string
  description = "ACM certificate ARN for ALB HTTPS."
  default     = null
}

variable "alb_access_logs_bucket" {
  type        = string
  description = "S3 bucket for ALB access logs."
  default     = null
}

variable "alb_idle_timeout" {
  type        = number
  description = "ALB idle timeout in seconds."
  default     = 60
}

variable "enable_service_autoscaling" {
  type        = bool
  description = "Enable ECS service autoscaling."
  default     = true
}

variable "ecs_capacity_provider_target_capacity" {
  type        = number
  description = "Target percentage of cluster capacity to keep available for ECS managed scaling."
  default     = 100
}

variable "service_target_cpu" {
  type        = number
  description = "Target CPU utilization for ECS service autoscaling."
  default     = 60
}

variable "service_target_memory" {
  type        = number
  description = "Target memory utilization for ECS service autoscaling."
  default     = 75
}