output "analysis_queue_url" {
  value = module.data.analysis_queue_url
}

output "analysis_dead_letter_queue_url" {
  value = module.data.analysis_dead_letter_queue_url
}

output "signin_lambda_function_url" {
  value = module.auth.function_url
}

output "frontend_alb_dns_name" {
  value = module.compute.frontend_alb_dns_name
}

output "frontend_cloudfront_domain_name" {
  value = module.compute.frontend_cloudfront_domain_name
}

output "redis_endpoint" {
  value = module.compute.redis_endpoint
}

output "log_archive_bucket" {
  value = module.observability.log_archive_bucket
}

output "runtime_provisioner_role_arn" {
  value = module.bootstrap.role_arn
}
