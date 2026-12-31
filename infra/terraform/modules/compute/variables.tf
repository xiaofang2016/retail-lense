variable "name" {
  description = "Name prefix for compute resources"
  type        = string
}

variable "region" {
  description = "AWS region used in task environment and log configuration"
  type        = string
}

variable "container_image_tag" {
  description = "Immutable ECR image tag deployed to all ECS services"
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "alb_security_group_id" {
  type = string
}

variable "frontend_security_group_id" {
  type = string
}

variable "backend_security_group_id" {
  type = string
}

variable "cache_security_group_id" {
  type = string
}

variable "frontend_runtime_policy_arn" {
  type = string
}

variable "backend_runtime_policy_arn" {
  type = string
}

variable "signin_function_url" {
  type = string
}

variable "s3_bucket_name" {
  type = string
}

variable "analysis_queue_url" {
  type = string
}

variable "analysis_complete_topic_arn" {
  type = string
}

variable "users_table_name" {
  type = string
}

variable "login_history_table_name" {
  type = string
}

variable "password_reset_table_name" {
  type = string
}

variable "otps_table_name" {
  type = string
}

variable "analyses_table_name" {
  type = string
}
