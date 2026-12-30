terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

resource "aws_s3_bucket" "terraform_s3_bucket" {
  bucket = "${local.project_name}-${local.environment}"
}

locals {
  project_name = "retaillen"
  environment  = var.environment

  common_tags = {
    Project     = local.project_name
    Environment = local.environment
    ManagedBy   = "Terraform"
    Owner       = "DevOps"
  }
}
variable "environment" {
  type    = string
  default = "dev"
}
