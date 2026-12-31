module "bootstrap" {
  source = "./modules/bootstrap"

  providers = {
    aws = aws.bootstrap
  }

  role_name               = "${local.name}-runtime-provisioner"
  trusted_role_arn        = "arn:aws:iam::${var.account_id}:role/retaillen-auth-role"
  auth_role_name          = "retaillen-auth-role"
  assume_policy_name      = "assume-runtime-provisioner"
  provisioner_policy_name = "provision-runtime-infrastructure"
  provisioner_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "cloudfront:*",
        "dynamodb:*",
        "ec2:*",
        "ecr:*",
        "ecs:*",
        "elasticache:*",
        "elasticloadbalancing:*",
        "events:*",
        "firehose:*",
        "iam:*",
        "kms:*",
        "lambda:*",
        "logs:*",
        "route53:*",
        "s3:*",
        "secretsmanager:DescribeSecret",
        "servicediscovery:*",
        "sns:*",
        "sqs:*",
      ]
      Resource = "*"
    }]
  })
}

module "app_iam" {
  source = "./modules/app_iam"

  account_id               = var.account_id
  region                   = var.aws_region
  github_eice_endpoint_id  = var.github_eice_endpoint_id
  github_eice_instance_ids = var.github_eice_instance_ids
}

module "auth" {
  source = "./modules/auth"

  role_arn        = module.app_iam.signin_lambda_role_arn
  lambda_zip_path = "${path.root}/../dist/signin-lambda.zip"
  memory_size     = var.signin_lambda_memory_size

  depends_on = [module.app_iam]
}

module "network" {
  source = "./modules/network"

  name     = local.name
  vpc_cidr = var.vpc_cidr
  tags     = local.common_tags
}

module "data" {
  source = "./modules/data"

  name                          = local.name
  bucket_name                   = local.name
  account_id                    = var.account_id
  region                        = var.aws_region
  completion_lambda_source_file = "${path.root}/../../backend/lambda/analysis_processor/handler.py"
  completion_lambda_zip_path    = "${path.root}/.terraform/analysis-completion.zip"
}

module "compute" {
  source = "./modules/compute"

  name                        = local.name
  region                      = var.aws_region
  container_image_tag         = var.container_image_tag
  vpc_id                      = module.network.vpc_id
  public_subnet_ids           = module.network.public_subnet_ids
  private_subnet_ids          = module.network.private_subnet_ids
  alb_security_group_id       = module.network.alb_security_group_id
  frontend_security_group_id  = module.network.frontend_security_group_id
  backend_security_group_id   = module.network.backend_security_group_id
  cache_security_group_id     = module.network.cache_security_group_id
  frontend_runtime_policy_arn = module.app_iam.frontend_runtime_policy_arn
  backend_runtime_policy_arn  = module.app_iam.backend_runtime_policy_arn
  signin_function_url         = module.auth.function_url
  s3_bucket_name              = module.data.bucket_name
  analysis_queue_url          = module.data.analysis_queue_url
  analysis_complete_topic_arn = module.data.analysis_complete_topic_arn
  users_table_name            = module.data.users_table_name
  login_history_table_name    = module.data.login_history_table_name
  password_reset_table_name   = module.data.password_reset_table_name
  otps_table_name             = module.data.otps_table_name
  analyses_table_name         = module.data.analyses_table_name
}

module "observability" {
  source = "./modules/observability"

  name                = local.name
  account_id          = var.account_id
  region              = var.aws_region
  ecs_log_group_names = module.compute.ecs_log_group_names
}
