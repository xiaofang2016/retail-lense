variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "aws_profile" {
  type    = string
  default = "mike-assume-auth"
}

variable "account_id" {
  type    = string
  default = "817817875692"
}

variable "project_name" {
  type    = string
  default = "retaillen"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "github_repository" {
  description = "GitHub owner/repository connected through CodeConnections"
  type        = string
  default     = "xiaofang2016/retail-lense"
}

variable "github_branch" {
  type    = string
  default = "dev"
}

variable "backend_repository_name" {
  type    = string
  default = "retaillen-dev-backend"
}

variable "frontend_repository_name" {
  type    = string
  default = "retaillen-dev-frontend"
}

variable "ecs_cluster_name" {
  type    = string
  default = "retaillen-dev-cluster"
}

variable "backend_service_name" {
  type    = string
  default = "backend"
}

variable "frontend_service_name" {
  type    = string
  default = "frontend"
}

variable "ecs_task_role_arns" {
  description = "Task and execution role ARNs that CodePipeline may pass to ECS"
  type        = set(string)
  default = [
    "arn:aws:iam::817817875692:role/retaillen-dev-ecs-execution",
    "arn:aws:iam::817817875692:role/retaillen-dev-frontend-task",
    "arn:aws:iam::817817875692:role/retaillen-dev-backend-task",
  ]
}
