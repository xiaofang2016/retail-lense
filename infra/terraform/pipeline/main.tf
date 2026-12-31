data "aws_caller_identity" "current" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

module "bootstrap" {
  source = "../modules/bootstrap"

  providers = {
    aws = aws.bootstrap
  }

  role_name               = "${local.name_prefix}-pipeline-provisioner"
  trusted_role_arn        = "arn:aws:iam::${var.account_id}:role/retaillen-auth-role"
  auth_role_name          = "retaillen-auth-role"
  assume_policy_name      = "assume-pipeline-provisioner"
  provisioner_policy_name = "provision-delivery-control-plane"
  provisioner_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "CreateConnection"
        Effect   = "Allow"
        Action   = ["codestar-connections:CreateConnection", "codestar-connections:DeleteConnection", "codestar-connections:GetConnection", "codestar-connections:ListTagsForResource", "codestar-connections:PassConnection", "codestar-connections:TagResource"]
        Resource = "*"
      },
      {
        Sid      = "ManageBuildAndPipeline"
        Effect   = "Allow"
        Action   = ["codebuild:BatchGetProjects", "codebuild:CreateProject", "codebuild:DeleteProject", "codebuild:UpdateProject", "codepipeline:CreatePipeline", "codepipeline:DeletePipeline", "codepipeline:GetPipeline", "codepipeline:GetPipelineState", "codepipeline:ListTagsForResource", "codepipeline:UpdatePipeline"]
        Resource = "*"
      },
      {
        Sid      = "ManageArtifactBucket"
        Effect   = "Allow"
        Action   = ["s3:CreateBucket", "s3:DeleteBucket", "s3:GetBucketPolicy", "s3:GetBucketVersioning", "s3:ListBucket", "s3:PutEncryptionConfiguration", "s3:PutBucketPublicAccessBlock", "s3:PutBucketVersioning"]
        Resource = "*"
      },
      {
        Sid      = "ReadArtifactBucket"
        Effect   = "Allow"
        Action   = ["s3:Get*", "s3:ListBucket"]
        Resource = "arn:aws:s3:::${local.name_prefix}-pipeline-artifacts-${data.aws_caller_identity.current.account_id}"
      },
      {
        Sid      = "ManageArtifactKey"
        Effect   = "Allow"
        Action   = ["kms:CreateAlias", "kms:CreateKey", "kms:DeleteAlias", "kms:DescribeKey", "kms:EnableKeyRotation", "kms:GetKeyRotationStatus", "kms:PutKeyPolicy", "kms:ScheduleKeyDeletion", "kms:TagResource"]
        Resource = "*"
      },
      {
        Sid      = "ReadArtifactKey"
        Effect   = "Allow"
        Action   = ["kms:Get*", "kms:ListAliases", "kms:ListResourceTags"]
        Resource = "*"
      },
      {
        Sid      = "ManageBuildLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:DeleteLogGroup", "logs:DescribeLogGroups", "logs:ListTagsForResource", "logs:PutRetentionPolicy"]
        Resource = "*"
      },
      {
        Sid    = "ManagePipelineServiceRoles"
        Effect = "Allow"
        Action = [
          "iam:CreateRole",
          "iam:DeleteRole",
          "iam:DeleteRolePolicy",
          "iam:GetRole",
          "iam:GetRolePolicy",
          "iam:ListAttachedRolePolicies",
          "iam:ListRolePolicies",
          "iam:ListRoleTags",
          "iam:PassRole",
          "iam:PutRolePolicy",
          "iam:TagRole",
          "iam:UntagRole",
        ]
        Resource = "arn:aws:iam::${var.account_id}:role/${local.name_prefix}-*"
      },
    ]
  })
}

module "pipeline" {
  source = "../modules/pipeline"

  name_prefix              = local.name_prefix
  account_id               = data.aws_caller_identity.current.account_id
  aws_region               = var.aws_region
  github_repository        = var.github_repository
  github_branch            = var.github_branch
  backend_repository_name  = var.backend_repository_name
  frontend_repository_name = var.frontend_repository_name
  ecs_cluster_name         = var.ecs_cluster_name
  backend_service_name     = var.backend_service_name
  frontend_service_name    = var.frontend_service_name
  ecs_task_role_arns       = var.ecs_task_role_arns
}
