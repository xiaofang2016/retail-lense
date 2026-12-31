output "codeconnections_connection_arn" {
  value = module.pipeline.codeconnections_connection_arn
}

output "codepipeline_name" {
  value = module.pipeline.codepipeline_name
}

output "pipeline_provisioner_role_arn" {
  value = module.bootstrap.role_arn
}
