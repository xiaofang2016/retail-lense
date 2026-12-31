output "frontend_alb_dns_name" {
  value = aws_lb.frontend.dns_name
}

output "frontend_cloudfront_domain_name" {
  value = aws_cloudfront_distribution.frontend.domain_name
}

output "redis_endpoint" {
  value = aws_elasticache_replication_group.redis.primary_endpoint_address
}

output "ecs_log_group_names" {
  description = "ECS CloudWatch log group names keyed by service"
  value       = { for name, group in aws_cloudwatch_log_group.ecs : name => group.name }
}

output "cluster_name" {
  value = aws_ecs_cluster.fargate.name
}

output "backend_repository_name" {
  value = aws_ecr_repository.backend.name
}

output "frontend_repository_name" {
  value = aws_ecr_repository.frontend.name
}

output "ecs_execution_role_arn" {
  value = aws_iam_role.ecs_execution.arn
}

output "ecs_frontend_task_role_arn" {
  value = aws_iam_role.ecs_frontend_task.arn
}

output "ecs_backend_task_role_arn" {
  value = aws_iam_role.ecs_backend_task.arn
}
