terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  alias   = "bootstrap"
  region  = var.aws_region
  profile = var.aws_profile
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  assume_role {
    role_arn = "arn:aws:iam::817817875692:role/${var.project_name}-${var.environment}-pipeline-provisioner"
  }
}

data "aws_caller_identity" "current" {}

locals {
  name_prefix       = "${var.project_name}-${var.environment}"
  backend_repo_arn  = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/${var.backend_repository_name}"
  frontend_repo_arn = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/${var.frontend_repository_name}"
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "aws_profile" {
  type    = string
  default = "mike-assume-auth"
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

resource "aws_iam_role" "pipeline_provisioner" {
  provider = aws.bootstrap
  name     = "${local.name_prefix}-pipeline-provisioner"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { AWS = "arn:aws:iam::817817875692:role/retaillen-auth-role" }
    }]
  })
}

resource "aws_iam_role_policy" "pipeline_provisioner" {
  provider = aws.bootstrap
  name     = "provision-delivery-control-plane"
  role     = aws_iam_role.pipeline_provisioner.id

  policy = jsonencode({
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
        Resource = "arn:aws:iam::817817875692:role/${local.name_prefix}-*"
      },
    ]
  })
}

resource "aws_iam_role_policy" "auth_assume_pipeline_provisioner" {
  provider = aws.bootstrap
  name     = "assume-pipeline-provisioner"
  role     = "retaillen-auth-role"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "sts:AssumeRole"
      Resource = aws_iam_role.pipeline_provisioner.arn
    }]
  })
}

resource "aws_codestarconnections_connection" "github" {
  name          = "${local.name_prefix}-github"
  provider_type = "GitHub"
}

resource "aws_iam_role" "codebuild" {
  name = "${local.name_prefix}-codebuild"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "codebuild.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role" "codepipeline" {
  name = "${local.name_prefix}-codepipeline"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "codepipeline.amazonaws.com" }
    }]
  })
}

resource "aws_kms_key" "artifacts" {
  description             = "Encrypts ${local.name_prefix} CodePipeline artifacts"
  deletion_window_in_days = 14
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Effect = "Allow"
        Principal = {
          AWS = [aws_iam_role.codebuild.arn, aws_iam_role.codepipeline.arn]
        }
        Action   = ["kms:Decrypt", "kms:DescribeKey", "kms:Encrypt", "kms:GenerateDataKey*"]
        Resource = "*"
      },
    ]
  })
}

resource "aws_kms_alias" "artifacts" {
  name          = "alias/${local.name_prefix}-pipeline-artifacts"
  target_key_id = aws_kms_key.artifacts.key_id
}

resource "aws_s3_bucket" "artifacts" {
  bucket = "${local.name_prefix}-pipeline-artifacts-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket                  = aws_s3_bucket.artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.artifacts.arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_cloudwatch_log_group" "codebuild" {
  name              = "/retaillen/codebuild/${local.name_prefix}"
  retention_in_days = 30
}

resource "aws_iam_role_policy" "codebuild" {
  name = "build-and-push-images"
  role = aws_iam_role.codebuild.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart",
        ]
        Resource = [local.backend_repo_arn, local.frontend_repo_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.codebuild.arn}:*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:GetObjectVersion", "s3:PutObject"]
        Resource = "${aws_s3_bucket.artifacts.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt", "kms:DescribeKey", "kms:Encrypt", "kms:GenerateDataKey*"]
        Resource = aws_kms_key.artifacts.arn
      },
    ]
  })
}

resource "aws_codebuild_project" "images" {
  name         = "${local.name_prefix}-images"
  description  = "Builds and pushes immutable backend and frontend images"
  service_role = aws_iam_role.codebuild.arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_MEDIUM"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    privileged_mode             = true
    image_pull_credentials_type = "CODEBUILD"

    environment_variable {
      name  = "BACKEND_REPOSITORY"
      value = var.backend_repository_name
    }

    environment_variable {
      name  = "FRONTEND_REPOSITORY"
      value = var.frontend_repository_name
    }
  }

  logs_config {
    cloudwatch_logs {
      group_name  = aws_cloudwatch_log_group.codebuild.name
      stream_name = "build"
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "buildspec.yml"
  }
}

resource "aws_iam_role_policy" "codepipeline" {
  name = "source-build-and-deploy"
  role = aws_iam_role.codepipeline.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "codestar-connections:UseConnection"
        Resource = aws_codestarconnections_connection.github.arn
      },
      {
        Effect   = "Allow"
        Action   = ["codebuild:BatchGetBuilds", "codebuild:StartBuild"]
        Resource = aws_codebuild_project.images.arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetBucketVersioning", "s3:GetObject", "s3:GetObjectVersion", "s3:PutObject"]
        Resource = [aws_s3_bucket.artifacts.arn, "${aws_s3_bucket.artifacts.arn}/*"]
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt", "kms:DescribeKey", "kms:Encrypt", "kms:GenerateDataKey*"]
        Resource = aws_kms_key.artifacts.arn
      },
      {
        Effect = "Allow"
        Action = [
          "ecs:DescribeServices",
          "ecs:DescribeTaskDefinition",
          "ecs:RegisterTaskDefinition",
          "ecs:UpdateService",
        ]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = tolist(var.ecs_task_role_arns)
      },
    ]
  })
}

resource "aws_codepipeline" "application" {
  name           = "${local.name_prefix}-application"
  role_arn       = aws_iam_role.codepipeline.arn
  pipeline_type  = "V2"
  execution_mode = "SUPERSEDED"

  artifact_store {
    location = aws_s3_bucket.artifacts.bucket
    type     = "S3"

    encryption_key {
      id   = aws_kms_key.artifacts.arn
      type = "KMS"
    }
  }

  stage {
    name = "Source"

    action {
      name             = "GitHub"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["SourceOutput"]

      configuration = {
        BranchName           = var.github_branch
        ConnectionArn        = aws_codestarconnections_connection.github.arn
        DetectChanges        = "true"
        FullRepositoryId     = var.github_repository
        OutputArtifactFormat = "CODE_ZIP"
      }
    }
  }

  stage {
    name = "Build"

    action {
      name             = "Images"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["SourceOutput"]
      output_artifacts = ["BuildOutput"]
      configuration = {
        ProjectName = aws_codebuild_project.images.name
      }
    }
  }

  stage {
    name = "Deploy"

    action {
      name            = "Backend"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "ECS"
      version         = "1"
      input_artifacts = ["BuildOutput"]
      run_order       = 1
      configuration = {
        ClusterName = var.ecs_cluster_name
        ServiceName = var.backend_service_name
        FileName    = "backend-imagedefinitions.json"
      }
    }

    action {
      name            = "Frontend"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "ECS"
      version         = "1"
      input_artifacts = ["BuildOutput"]
      run_order       = 2
      configuration = {
        ClusterName = var.ecs_cluster_name
        ServiceName = var.frontend_service_name
        FileName    = "frontend-imagedefinitions.json"
      }
    }
  }
}

output "codeconnections_connection_arn" {
  value = aws_codestarconnections_connection.github.arn
}

output "codepipeline_name" {
  value = aws_codepipeline.application.name
}