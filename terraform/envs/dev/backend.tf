terraform {
  # For local deployment
  backend "local" {
    path = "terraform.tfstate"
  }

  # For when storing tfstate in AWS S3
  # backend "s3" {
  #   bucket         = "my-terraform-state-bucket"
  #   key            = "envs/dev/terraform.tfstate"
  #   region         = "ap-southeast-1"
  #   encrypt        = true
  # }
}
