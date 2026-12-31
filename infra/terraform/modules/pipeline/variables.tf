variable "name_prefix" {
  description = "Name prefix for delivery resources"
  type        = string
}

variable "account_id" {
  description = "AWS account ID used in artifact bucket names and KMS policies"
  type        = string
}

variable "github_repository" {
  description = "GitHub owner/repository connected through CodeConnections"
  type        = string
}

variable "github_branch" {
  type = string
}

variable "backend_repository_name" {
  type = string
}

variable "frontend_repository_name" {
  type = string
}

variable "ecs_cluster_name" {
  type = string
}

variable "backend_service_name" {
  type = string
}

variable "frontend_service_name" {
  type = string
}

variable "ecs_task_role_arns" {
  description = "Task and execution role ARNs that CodePipeline may pass to ECS"
  type        = set(string)
}

variable "aws_region" {
  type = string
}
