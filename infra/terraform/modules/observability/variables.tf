variable "name" {
  description = "Name prefix for observability resources"
  type        = string
}

variable "account_id" {
  description = "AWS account ID used in KMS and bucket names"
  type        = string
}

variable "region" {
  description = "AWS region used in the CloudWatch Logs service principal"
  type        = string
}

variable "ecs_log_group_names" {
  description = "ECS CloudWatch log group names keyed by service"
  type        = map(string)
}
