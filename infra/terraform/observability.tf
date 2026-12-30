resource "aws_iam_role" "firehose_log_archive" {
  name = "${local.fargate_name}-firehose-log-archive"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "firehose.amazonaws.com" }
    }]
  })
}

resource "aws_kms_key" "log_archive" {
  description             = "Encrypts ${local.fargate_name} log archive objects"
  deletion_window_in_days = 14
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowAccountAdministration"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${local.iam_account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "AllowFirehoseLogArchive"
        Effect    = "Allow"
        Principal = { AWS = aws_iam_role.firehose_log_archive.arn }
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey",
          "kms:Encrypt",
          "kms:GenerateDataKey*",
          "kms:ReEncrypt*",
        ]
        Resource = "*"
      },
    ]
  })
}

resource "aws_kms_alias" "log_archive" {
  name          = "alias/${local.fargate_name}-log-archive"
  target_key_id = aws_kms_key.log_archive.key_id
}

resource "aws_s3_bucket" "log_archive" {
  bucket = "${local.fargate_name}-logs-${local.iam_account_id}"
}

resource "aws_s3_bucket_public_access_block" "log_archive" {
  bucket                  = aws_s3_bucket.log_archive.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "log_archive" {
  bucket = aws_s3_bucket.log_archive.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.log_archive.arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "log_archive" {
  bucket = aws_s3_bucket.log_archive.id

  rule {
    id     = "archive-retention"
    status = "Enabled"

    filter {}

    transition {
      days          = 90
      storage_class = "STANDARD_IA"
    }

    expiration {
      days = 365
    }
  }
}

resource "aws_cloudwatch_log_group" "lambda" {
  for_each = {
    signin     = "/aws/lambda/retaillen-signin"
    completion = "/aws/lambda/${local.fargate_name}-analysis-complete"
  }

  name              = each.value
  retention_in_days = 30
}

resource "aws_cloudwatch_log_group" "firehose" {
  name              = "/retaillen/firehose/log-archive"
  retention_in_days = 30
}

resource "aws_cloudwatch_log_stream" "firehose" {
  name           = "delivery"
  log_group_name = aws_cloudwatch_log_group.firehose.name
}

resource "aws_iam_role_policy" "firehose_log_archive" {
  name = "log-archive-delivery"
  role = aws_iam_role.firehose_log_archive.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:AbortMultipartUpload",
          "s3:GetBucketLocation",
          "s3:GetObject",
          "s3:ListBucket",
          "s3:PutObject",
        ]
        Resource = [
          aws_s3_bucket.log_archive.arn,
          "${aws_s3_bucket.log_archive.arn}/*",
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey",
          "kms:Encrypt",
          "kms:GenerateDataKey*",
          "kms:ReEncrypt*",
        ]
        Resource = aws_kms_key.log_archive.arn
      },
      {
        Effect   = "Allow"
        Action   = ["logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.firehose.arn}:log-stream:${aws_cloudwatch_log_stream.firehose.name}"
      },
    ]
  })
}

resource "aws_kinesis_firehose_delivery_stream" "log_archive" {
  name        = "${local.fargate_name}-log-archive"
  destination = "extended_s3"

  extended_s3_configuration {
    role_arn            = aws_iam_role.firehose_log_archive.arn
    bucket_arn          = aws_s3_bucket.log_archive.arn
    prefix              = "cloudwatch/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/"
    error_output_prefix = "errors/!{firehose:error-output-type}/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/"
    buffering_size      = 5
    buffering_interval  = 300
    compression_format  = "GZIP"
    kms_key_arn         = aws_kms_key.log_archive.arn

    cloudwatch_logging_options {
      enabled         = true
      log_group_name  = aws_cloudwatch_log_group.firehose.name
      log_stream_name = aws_cloudwatch_log_stream.firehose.name
    }
  }

  depends_on = [aws_iam_role_policy.firehose_log_archive]
}

resource "aws_iam_role" "cloudwatch_logs_to_firehose" {
  name = "${local.fargate_name}-logs-to-firehose"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "logs.${local.iam_resource_region}.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "cloudwatch_logs_to_firehose" {
  name = "put-log-records"
  role = aws_iam_role.cloudwatch_logs_to_firehose.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["firehose:PutRecord", "firehose:PutRecordBatch"]
      Resource = aws_kinesis_firehose_delivery_stream.log_archive.arn
    }]
  })
}

locals {
  archived_log_groups = merge(
    { for name, group in aws_cloudwatch_log_group.ecs : "ecs-${name}" => group.name },
    { for name, group in aws_cloudwatch_log_group.lambda : "lambda-${name}" => group.name },
  )
}

resource "aws_cloudwatch_log_subscription_filter" "archive" {
  for_each = local.archived_log_groups

  name            = "${local.fargate_name}-${each.key}-archive"
  log_group_name  = each.value
  filter_pattern  = ""
  destination_arn = aws_kinesis_firehose_delivery_stream.log_archive.arn
  role_arn        = aws_iam_role.cloudwatch_logs_to_firehose.arn

  depends_on = [aws_iam_role_policy.cloudwatch_logs_to_firehose]
}

output "log_archive_bucket" {
  value = aws_s3_bucket.log_archive.bucket
}