variable "project_name" {
  description = "Project name used in resource names and tags"
  type        = string
  default     = "retaillen"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile used to bootstrap and assume the provisioner role"
  type        = string
  default     = "mike-assume-auth"
}

variable "account_id" {
  description = "AWS account ID"
  type        = string
  default     = "817817875692"
}

variable "vpc_cidr" {
  description = "CIDR block for the application VPC"
  type        = string
  default     = "10.40.0.0/16"
}

variable "container_image_tag" {
  description = "Immutable ECR image tag deployed to all ECS services"
  type        = string
  default     = "latest"
}

variable "github_eice_endpoint_id" {
  description = "EC2 Instance Connect Endpoint that the GitHub deployment user may access"
  type        = string
  default     = "eice-05b0600db42072e83"
}

variable "github_eice_instance_ids" {
  description = "EC2 instances that the GitHub deployment user may access through EICE"
  type        = set(string)
  default = [
    "i-0b4fbf3f4de952cc3",
    "i-0d74afb4ece339164",
    "i-0664e55923cd0f5c2",
  ]
}

variable "signin_lambda_memory_size" {
  description = "Memory allocated to the sign-in and sign-up Lambda function in MB"
  type        = number
  default     = 512

  validation {
    condition     = var.signin_lambda_memory_size >= 128 && var.signin_lambda_memory_size <= 10240
    error_message = "signin_lambda_memory_size must be between 128 and 10240 MB."
  }
}
