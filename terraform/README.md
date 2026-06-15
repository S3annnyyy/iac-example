# CRM IaC (Terraform)

## Layout
- `envs/dev` and `envs/prod` are the root modules.
- `modules/` contains reusable building blocks:
  - `network`: VPC, subnets, routing, NAT, endpoints, flow logs
  - `security`: security groups, IAM roles, KMS keys
  - `compute`: ECS cluster, EC2 capacity, ALB, ECS services, autoscaling
  - `edge`: Route 53, CloudFront references, API Gateway, VPC link
  - `storage`: S3 buckets and Transfer Family
  - `database`: RDS and ElastiCache
  - `messaging`: SQS, EventBridge, SES
  - `ops`: CloudTrail, alarms, Access Analyzer
  - `bastion`: optional bastion host
  - `cognito`: user pool and related auth resources

## Quick start
1. Copy the example vars:
   - `envs/dev/terraform.tfvars.example` -> `envs/dev/terraform.tfvars`
   - `envs/prod/terraform.tfvars.example` -> `envs/prod/terraform.tfvars`
2. Edit `terraform.tfvars` values for your environment:
  - VPC CIDRs and AZs
  - domain and hosted zone details
  - existing frontend bucket / CloudFront values
  - database and Redis secrets
  - full container image URIs for ECS services
  - `ecs_services` definitions for each service you want deployed
3. Run Terraform from the environment directory:
   - `cd envs/dev`
   - `terraform init`
   - `terraform plan`
   - `terraform apply`

## Deployment flow
This stack assumes your container images already exist in ECR before `terraform apply`.

1. Create the required ECR repositories manually.
2. Build and push container images to ECR.
3. Set the full image URIs in `terraform.tfvars`.
4. Run `terraform apply` to create the infrastructure and deploy ECS services.

## Frontend hosting
Frontend hosting resources can be treated as long-lived shared infrastructure instead of being recreated on every apply.

- Set `manage_static_frontend = false` to reference an existing frontend bucket and CloudFront distribution.
- Set `existing_static_bucket_name` to the existing frontend assets bucket.
- Set `existing_cloudfront_domain_name` to the existing CloudFront distribution domain.
- Set `create_static_dns_record = true` only if Terraform should manage the Route 53 alias record.

## ECS Services
Each ECS service runs on its own dedicated EC2-backed capacity provider.

- Services default to one dedicated `t3.medium` instance each.
- You can override `instance_type`, `instance_desired`, `instance_min`, and `instance_max` per service in `ecs_services`.
- `desired_count` controls ECS task count, while the `instance_*` settings control the dedicated EC2 pool for that service.
- All services share one ECS cluster, but each service gets its own ECS service, ASG, and capacity provider.

## LLM service
`llm-service` is now configured through the same `ecs_services` map as every other service.

- Typical GPU-backed overrides inside the `llm-service` entry are:
  - `instance_type = "g4dn.xlarge"`
  - `gpu_count = 1`
  - `health_check_grace_period_seconds = 300`
  - `model_store_enabled = true`
  - optional `ami_ssm_parameter`, `model_s3_uri`, `model_dir_name`, `docker_data_device`, `docker_data_mount_point`, and `docker_data_root`
- GPU services default to the AWS Deep Learning Base AMI with Single CUDA (Amazon Linux 2023) unless you override `ami_ssm_parameter`.
- When `model_store_enabled = true`, Terraform provisions the shared EFS model store, mounts it on the service host, and injects `LLM_LOCAL_MODEL_DIR` automatically.
- The current `llm-service` contract expects:
  - container port `8001`
  - task sizing of `2048` CPU and `16384` MiB memory
  - model id `Qwen/Qwen2.5-1.5B-Instruct`
  - device `cuda`

Typical `llm-service` env values include:
- `ENV=dev`
- `LLM_ALLOWED_ORIGINS=https://example.com`
- `LLM_MODEL_ID=Qwen/Qwen2.5-1.5B-Instruct`
- `LLM_TOKENIZER_ID=Qwen/Qwen2.5-1.5B-Instruct`
- `LLM_DEVICE=cuda`
- `LLM_DTYPE=float16`

Typical extra service-level inputs for the shared model store are:
- `model_store_enabled = true`
- `model_s3_uri = "s3://your-model-bucket/Qwen2.5-1.5B-Instruct"`
- `model_dir_name = "Qwen2.5-1.5B-Instruct"`
- `model_mount_point = "/mnt/llm-models"`
- `model_container_mount_path = "/models"`

Optional Docker disk relocation inputs for the GPU host:
- `docker_data_device = "/dev/nvme1n1"`
- `docker_data_mount_point = "/data"`
- `docker_data_root = "/data/docker"`

## Notes
- ALB routing defaults to `/<service-name>*` if `path_patterns` is not provided for a service.
- CloudFront custom domain requires `cloudfront_acm_certificate_arn`, and the certificate must be in `us-east-1`.
- CloudFront WAF is attached only when `cloudfront_waf_acl_arn` is provided.
- API Gateway custom domain is optional and controlled by `api_enable_custom_domain` plus `api_certificate_arn`.
- Ops alarms can be enabled with `enable_ops_alarms`.
- ECR repositories are assumed to already exist; ECS services use the full image URIs provided in `terraform.tfvars`.
