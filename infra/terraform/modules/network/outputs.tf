output "vpc_id" {
  description = "Application VPC ID"
  value       = aws_vpc.fargate.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = values(aws_subnet.public)[*].id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = values(aws_subnet.private)[*].id
}

output "alb_security_group_id" {
  description = "ALB security group ID"
  value       = aws_security_group.alb.id
}

output "frontend_security_group_id" {
  description = "Frontend task security group ID"
  value       = aws_security_group.frontend.id
}

output "backend_security_group_id" {
  description = "Backend and worker task security group ID"
  value       = aws_security_group.backend.id
}

output "cache_security_group_id" {
  description = "ElastiCache security group ID"
  value       = aws_security_group.cache.id
}
