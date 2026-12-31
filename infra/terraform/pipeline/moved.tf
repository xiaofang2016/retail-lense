moved {
  from = aws_iam_role.pipeline_provisioner
  to   = module.bootstrap.aws_iam_role.provisioner
}

moved {
  from = aws_iam_role_policy.pipeline_provisioner
  to   = module.bootstrap.aws_iam_role_policy.provisioner
}

moved {
  from = aws_iam_role_policy.auth_assume_pipeline_provisioner
  to   = module.bootstrap.aws_iam_role_policy.auth_assume_provisioner
}

moved {
  from = aws_codestarconnections_connection.github
  to   = module.pipeline.aws_codestarconnections_connection.github
}

moved {
  from = aws_iam_role.codebuild
  to   = module.pipeline.aws_iam_role.codebuild
}

moved {
  from = aws_iam_role.codepipeline
  to   = module.pipeline.aws_iam_role.codepipeline
}

moved {
  from = aws_kms_key.artifacts
  to   = module.pipeline.aws_kms_key.artifacts
}

moved {
  from = aws_kms_alias.artifacts
  to   = module.pipeline.aws_kms_alias.artifacts
}

moved {
  from = aws_s3_bucket.artifacts
  to   = module.pipeline.aws_s3_bucket.artifacts
}

moved {
  from = aws_s3_bucket_public_access_block.artifacts
  to   = module.pipeline.aws_s3_bucket_public_access_block.artifacts
}

moved {
  from = aws_s3_bucket_versioning.artifacts
  to   = module.pipeline.aws_s3_bucket_versioning.artifacts
}

moved {
  from = aws_s3_bucket_server_side_encryption_configuration.artifacts
  to   = module.pipeline.aws_s3_bucket_server_side_encryption_configuration.artifacts
}

moved {
  from = aws_cloudwatch_log_group.codebuild
  to   = module.pipeline.aws_cloudwatch_log_group.codebuild
}

moved {
  from = aws_iam_role_policy.codebuild
  to   = module.pipeline.aws_iam_role_policy.codebuild
}

moved {
  from = aws_codebuild_project.images
  to   = module.pipeline.aws_codebuild_project.images
}

moved {
  from = aws_iam_role_policy.codepipeline
  to   = module.pipeline.aws_iam_role_policy.codepipeline
}

moved {
  from = aws_codepipeline.application
  to   = module.pipeline.aws_codepipeline.application
}
