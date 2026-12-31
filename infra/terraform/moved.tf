# Bootstrap
moved {
  from = aws_iam_role.runtime_provisioner
  to   = module.bootstrap.aws_iam_role.provisioner
}

moved {
  from = aws_iam_role_policy.runtime_provisioner
  to   = module.bootstrap.aws_iam_role_policy.provisioner
}

moved {
  from = aws_iam_role_policy.auth_assume_runtime_provisioner
  to   = module.bootstrap.aws_iam_role_policy.auth_assume_provisioner
}

# Application IAM
moved {
  from = aws_iam_role.backend_runtime
  to   = module.app_iam.aws_iam_role.backend_runtime
}

moved {
  from = aws_iam_role.frontend_runtime
  to   = module.app_iam.aws_iam_role.frontend_runtime
}

moved {
  from = aws_iam_role.signin_lambda
  to   = module.app_iam.aws_iam_role.signin_lambda
}

moved {
  from = aws_iam_policy.backend_runtime
  to   = module.app_iam.aws_iam_policy.backend_runtime
}

moved {
  from = aws_iam_role_policy_attachment.backend_runtime
  to   = module.app_iam.aws_iam_role_policy_attachment.backend_runtime
}

moved {
  from = aws_iam_policy.frontend_runtime
  to   = module.app_iam.aws_iam_policy.frontend_runtime
}

moved {
  from = aws_iam_role_policy_attachment.frontend_runtime
  to   = module.app_iam.aws_iam_role_policy_attachment.frontend_runtime
}

moved {
  from = aws_iam_role_policy.signin_lambda_execution
  to   = module.app_iam.aws_iam_role_policy.signin_lambda_execution
}

moved {
  from = aws_iam_role_policy.auth_ecr_repositories
  to   = module.app_iam.aws_iam_role_policy.auth_ecr_repositories
}

moved {
  from = aws_iam_role_policy.auth_ecs_cluster
  to   = module.app_iam.aws_iam_role_policy.auth_ecs_cluster
}

moved {
  from = aws_iam_user_policy.github_eice
  to   = module.app_iam.aws_iam_user_policy.github_eice
}

moved {
  from = aws_iam_user_policy.signin_lambda_deployer
  to   = module.app_iam.aws_iam_user_policy.signin_lambda_deployer
}

# Auth
moved {
  from = aws_lambda_function.signin
  to   = module.auth.aws_lambda_function.signin
}

moved {
  from = aws_lambda_function_url.signin
  to   = module.auth.aws_lambda_function_url.signin
}

moved {
  from = aws_lambda_permission.signin_function_url
  to   = module.auth.aws_lambda_permission.signin_function_url
}

# Network
moved {
  from = data.aws_availability_zones.available
  to   = module.network.data.aws_availability_zones.available
}

moved {
  from = data.aws_ec2_managed_prefix_list.cloudfront_origin
  to   = module.network.data.aws_ec2_managed_prefix_list.cloudfront_origin
}

moved {
  from = aws_vpc.fargate
  to   = module.network.aws_vpc.fargate
}

moved {
  from = aws_internet_gateway.fargate
  to   = module.network.aws_internet_gateway.fargate
}

moved {
  from = aws_subnet.public
  to   = module.network.aws_subnet.public
}

moved {
  from = aws_subnet.private
  to   = module.network.aws_subnet.private
}

moved {
  from = aws_route_table.public
  to   = module.network.aws_route_table.public
}

moved {
  from = aws_route_table_association.public
  to   = module.network.aws_route_table_association.public
}

moved {
  from = aws_eip.nat
  to   = module.network.aws_eip.nat
}

moved {
  from = aws_nat_gateway.fargate
  to   = module.network.aws_nat_gateway.fargate
}

moved {
  from = aws_route_table.private
  to   = module.network.aws_route_table.private
}

moved {
  from = aws_route_table_association.private
  to   = module.network.aws_route_table_association.private
}

moved {
  from = aws_security_group.alb
  to   = module.network.aws_security_group.alb
}

moved {
  from = aws_security_group.frontend
  to   = module.network.aws_security_group.frontend
}

moved {
  from = aws_security_group.backend
  to   = module.network.aws_security_group.backend
}

moved {
  from = aws_security_group.cache
  to   = module.network.aws_security_group.cache
}

# Data plane
moved {
  from = aws_s3_bucket.terraform_s3_bucket
  to   = module.data.aws_s3_bucket.terraform_s3_bucket
}

moved {
  from = aws_sqs_queue.analysis_dead_letter
  to   = module.data.aws_sqs_queue.analysis_dead_letter
}

moved {
  from = aws_sqs_queue.analysis
  to   = module.data.aws_sqs_queue.analysis
}

moved {
  from = aws_sns_topic.analysis_complete
  to   = module.data.aws_sns_topic.analysis_complete
}

moved {
  from = aws_dynamodb_table.users
  to   = module.data.aws_dynamodb_table.users
}

moved {
  from = aws_dynamodb_table.login_history
  to   = module.data.aws_dynamodb_table.login_history
}

moved {
  from = aws_dynamodb_table.password_reset
  to   = module.data.aws_dynamodb_table.password_reset
}

moved {
  from = aws_dynamodb_table.otps
  to   = module.data.aws_dynamodb_table.otps
}

moved {
  from = aws_dynamodb_table.analyses
  to   = module.data.aws_dynamodb_table.analyses
}

moved {
  from = aws_iam_role.analysis_completion_lambda
  to   = module.data.aws_iam_role.analysis_completion_lambda
}

moved {
  from = aws_iam_role_policy.analysis_completion_lambda
  to   = module.data.aws_iam_role_policy.analysis_completion_lambda
}

moved {
  from = data.archive_file.analysis_completion_lambda
  to   = module.data.data.archive_file.analysis_completion_lambda
}

moved {
  from = aws_lambda_function.analysis_completion
  to   = module.data.aws_lambda_function.analysis_completion
}

moved {
  from = aws_lambda_permission.analysis_completion_s3
  to   = module.data.aws_lambda_permission.analysis_completion_s3
}

moved {
  from = aws_sqs_queue_policy.analysis
  to   = module.data.aws_sqs_queue_policy.analysis
}

moved {
  from = aws_s3_bucket_public_access_block.application
  to   = module.data.aws_s3_bucket_public_access_block.application
}

moved {
  from = aws_s3_bucket_notification.application
  to   = module.data.aws_s3_bucket_notification.application
}

moved {
  from = aws_cloudwatch_event_rule.analysis_upload
  to   = module.data.aws_cloudwatch_event_rule.analysis_upload
}

moved {
  from = aws_cloudwatch_event_target.analysis_upload
  to   = module.data.aws_cloudwatch_event_target.analysis_upload
}

# Compute
moved {
  from = aws_elasticache_subnet_group.redis
  to   = module.compute.aws_elasticache_subnet_group.redis
}

moved {
  from = aws_elasticache_replication_group.redis
  to   = module.compute.aws_elasticache_replication_group.redis
}

moved {
  from = aws_service_discovery_private_dns_namespace.fargate
  to   = module.compute.aws_service_discovery_private_dns_namespace.fargate
}

moved {
  from = aws_service_discovery_service.backend
  to   = module.compute.aws_service_discovery_service.backend
}

moved {
  from = aws_ecr_repository.backend
  to   = module.compute.aws_ecr_repository.backend
}

moved {
  from = aws_ecr_repository.frontend
  to   = module.compute.aws_ecr_repository.frontend
}

moved {
  from = aws_cloudwatch_log_group.ecs
  to   = module.compute.aws_cloudwatch_log_group.ecs
}

moved {
  from = aws_ecs_cluster.fargate
  to   = module.compute.aws_ecs_cluster.fargate
}

moved {
  from = aws_iam_service_linked_role.ecs
  to   = module.compute.aws_iam_service_linked_role.ecs
}

moved {
  from = aws_iam_role.ecs_execution
  to   = module.compute.aws_iam_role.ecs_execution
}

moved {
  from = aws_iam_role_policy_attachment.ecs_execution
  to   = module.compute.aws_iam_role_policy_attachment.ecs_execution
}

moved {
  from = aws_iam_role.ecs_frontend_task
  to   = module.compute.aws_iam_role.ecs_frontend_task
}

moved {
  from = aws_iam_role_policy_attachment.ecs_frontend_task
  to   = module.compute.aws_iam_role_policy_attachment.ecs_frontend_task
}

moved {
  from = aws_iam_role.ecs_backend_task
  to   = module.compute.aws_iam_role.ecs_backend_task
}

moved {
  from = aws_iam_role_policy_attachment.ecs_backend_task
  to   = module.compute.aws_iam_role_policy_attachment.ecs_backend_task
}

moved {
  from = aws_lb.frontend
  to   = module.compute.aws_lb.frontend
}

moved {
  from = aws_lb_target_group.frontend
  to   = module.compute.aws_lb_target_group.frontend
}

moved {
  from = aws_lb_listener.frontend
  to   = module.compute.aws_lb_listener.frontend
}

moved {
  from = aws_cloudfront_distribution.frontend
  to   = module.compute.aws_cloudfront_distribution.frontend
}

moved {
  from = aws_ecs_task_definition.frontend
  to   = module.compute.aws_ecs_task_definition.frontend
}

moved {
  from = aws_ecs_task_definition.backend
  to   = module.compute.aws_ecs_task_definition.backend
}

moved {
  from = aws_ecs_task_definition.worker
  to   = module.compute.aws_ecs_task_definition.worker
}

moved {
  from = aws_ecs_service.frontend
  to   = module.compute.aws_ecs_service.frontend
}

moved {
  from = aws_ecs_service.backend
  to   = module.compute.aws_ecs_service.backend
}

moved {
  from = aws_ecs_service.worker
  to   = module.compute.aws_ecs_service.worker
}

# Observability
moved {
  from = aws_iam_role.firehose_log_archive
  to   = module.observability.aws_iam_role.firehose_log_archive
}

moved {
  from = aws_kms_key.log_archive
  to   = module.observability.aws_kms_key.log_archive
}

moved {
  from = aws_kms_alias.log_archive
  to   = module.observability.aws_kms_alias.log_archive
}

moved {
  from = aws_s3_bucket.log_archive
  to   = module.observability.aws_s3_bucket.log_archive
}

moved {
  from = aws_s3_bucket_public_access_block.log_archive
  to   = module.observability.aws_s3_bucket_public_access_block.log_archive
}

moved {
  from = aws_s3_bucket_server_side_encryption_configuration.log_archive
  to   = module.observability.aws_s3_bucket_server_side_encryption_configuration.log_archive
}

moved {
  from = aws_s3_bucket_lifecycle_configuration.log_archive
  to   = module.observability.aws_s3_bucket_lifecycle_configuration.log_archive
}

moved {
  from = aws_cloudwatch_log_group.lambda
  to   = module.observability.aws_cloudwatch_log_group.lambda
}

moved {
  from = aws_cloudwatch_log_group.firehose
  to   = module.observability.aws_cloudwatch_log_group.firehose
}

moved {
  from = aws_cloudwatch_log_stream.firehose
  to   = module.observability.aws_cloudwatch_log_stream.firehose
}

moved {
  from = aws_iam_role_policy.firehose_log_archive
  to   = module.observability.aws_iam_role_policy.firehose_log_archive
}

moved {
  from = aws_kinesis_firehose_delivery_stream.log_archive
  to   = module.observability.aws_kinesis_firehose_delivery_stream.log_archive
}

moved {
  from = aws_iam_role.cloudwatch_logs_to_firehose
  to   = module.observability.aws_iam_role.cloudwatch_logs_to_firehose
}

moved {
  from = aws_iam_role_policy.cloudwatch_logs_to_firehose
  to   = module.observability.aws_iam_role_policy.cloudwatch_logs_to_firehose
}

moved {
  from = aws_cloudwatch_log_subscription_filter.archive
  to   = module.observability.aws_cloudwatch_log_subscription_filter.archive
}
