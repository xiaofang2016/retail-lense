resource "aws_sqs_queue" "analysis_dead_letter" {
  name                        = "${local.fargate_name}-analysis-dlq.fifo"
  fifo_queue                  = true
  content_based_deduplication = true
}

resource "aws_sqs_queue" "analysis" {
  name                        = "${local.fargate_name}-analysis-queue.fifo"
  fifo_queue                  = true
  content_based_deduplication = true
  visibility_timeout_seconds  = 300
  message_retention_seconds   = 86400
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.analysis_dead_letter.arn
    maxReceiveCount     = 3
  })
}

resource "aws_sns_topic" "analysis_complete" {
  name = "${local.fargate_name}-analysis-complete"
}

resource "aws_dynamodb_table" "users" {
  name         = "${local.fargate_name}-users"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "user_id"

  attribute {
    name = "user_id"
    type = "S"
  }
  attribute {
    name = "email"
    type = "S"
  }
  attribute {
    name = "username"
    type = "S"
  }

  global_secondary_index {
    name            = "EmailIndex"
    hash_key        = "email"
    projection_type = "ALL"
  }

  global_secondary_index {
    name            = "UsernameIndex"
    hash_key        = "username"
    projection_type = "ALL"
  }
}

resource "aws_dynamodb_table" "login_history" {
  name         = "${local.fargate_name}-login-history"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "user_id"
  range_key    = "sk"

  attribute {
    name = "user_id"
    type = "S"
  }
  attribute {
    name = "sk"
    type = "S"
  }
  attribute {
    name = "ip"
    type = "S"
  }
  attribute {
    name = "created_at"
    type = "S"
  }

  global_secondary_index {
    name            = "IpIndex"
    hash_key        = "ip"
    range_key       = "created_at"
    projection_type = "ALL"
  }
}

resource "aws_dynamodb_table" "password_reset" {
  name         = "${local.fargate_name}-password-reset"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "token"

  attribute {
    name = "token"
    type = "S"
  }

  ttl {
    attribute_name = "ttl"
    enabled        = true
  }
}

resource "aws_dynamodb_table" "otps" {
  name         = "${local.fargate_name}-otps"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "email"

  attribute {
    name = "email"
    type = "S"
  }

  ttl {
    attribute_name = "ttl"
    enabled        = true
  }
}

resource "aws_dynamodb_table" "analyses" {
  name         = "${local.fargate_name}-analyses"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "analysis_id"

  attribute {
    name = "analysis_id"
    type = "S"
  }
  attribute {
    name = "user_id"
    type = "S"
  }

  global_secondary_index {
    name            = "UserIndex"
    hash_key        = "user_id"
    projection_type = "ALL"
  }
}

resource "aws_iam_role" "analysis_completion_lambda" {
  name = "${local.fargate_name}-analysis-completion-lambda"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "analysis_completion_lambda" {
  name = "analysis-completion"
  role = aws_iam_role.analysis_completion_lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "arn:aws:logs:${local.iam_resource_region}:${local.iam_account_id}:log-group:/aws/lambda/${local.fargate_name}-analysis-complete*"
      },
      {
        Effect   = "Allow"
        Action   = "dynamodb:UpdateItem"
        Resource = aws_dynamodb_table.analyses.arn
      },
      {
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = aws_sns_topic.analysis_complete.arn
      },
      {
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.terraform_s3_bucket.arn}/results/*"
      },
    ]
  })
}

data "archive_file" "analysis_completion_lambda" {
  type        = "zip"
  source_file = "${path.module}/../../backend/lambda/analysis_processor/handler.py"
  output_path = "${path.module}/.terraform/analysis-completion.zip"
}

resource "aws_lambda_function" "analysis_completion" {
  function_name    = "${local.fargate_name}-analysis-complete"
  filename         = data.archive_file.analysis_completion_lambda.output_path
  source_code_hash = data.archive_file.analysis_completion_lambda.output_base64sha256

  role    = aws_iam_role.analysis_completion_lambda.arn
  handler = "handler.handler"
  runtime = "python3.12"
  timeout = 30

  environment {
    variables = {
      DDB_ANALYSES_TABLE              = aws_dynamodb_table.analyses.name
      SNS_ANALYSIS_COMPLETE_TOPIC_ARN = aws_sns_topic.analysis_complete.arn
      S3_PREFIX_RESULTS               = "results/"
    }
  }

  depends_on = [aws_iam_role_policy.analysis_completion_lambda]
}

resource "aws_lambda_permission" "analysis_completion_s3" {
  statement_id  = "AllowS3ResultNotifications"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.analysis_completion.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.terraform_s3_bucket.arn
}

resource "aws_sqs_queue_policy" "analysis" {
  queue_url = aws_sqs_queue.analysis.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.analysis.arn
      Condition = {
        ArnEquals = { "aws:SourceArn" = aws_cloudwatch_event_rule.analysis_upload.arn }
      }
    }]
  })
}

resource "aws_s3_bucket_public_access_block" "application" {
  bucket                  = aws_s3_bucket.terraform_s3_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_notification" "application" {
  bucket      = aws_s3_bucket.terraform_s3_bucket.id
  eventbridge = true

  lambda_function {
    lambda_function_arn = aws_lambda_function.analysis_completion.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "results/"
    filter_suffix       = "report.json"
  }

  depends_on = [
    aws_lambda_permission.analysis_completion_s3,
    aws_sqs_queue_policy.analysis,
  ]
}

resource "aws_cloudwatch_event_rule" "analysis_upload" {
  name        = "${local.fargate_name}-analysis-upload"
  description = "Route uploaded analysis files to the FIFO worker queue"

  event_pattern = jsonencode({
    source        = ["aws.s3"]
    "detail-type" = ["Object Created"]
    detail = {
      bucket = {
        name = [aws_s3_bucket.terraform_s3_bucket.bucket]
      }
      object = {
        key = [{ prefix = "uploads/" }]
      }
    }
  })
}

resource "aws_cloudwatch_event_target" "analysis_upload" {
  rule = aws_cloudwatch_event_rule.analysis_upload.name
  arn  = aws_sqs_queue.analysis.arn

  sqs_target {
    message_group_id = "analysis"
  }
}

output "analysis_queue_url" {
  value = aws_sqs_queue.analysis.url
}

output "analysis_dead_letter_queue_url" {
  value = aws_sqs_queue.analysis_dead_letter.url
}