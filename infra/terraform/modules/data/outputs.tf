output "bucket_name" {
  description = "Application S3 bucket name"
  value       = aws_s3_bucket.terraform_s3_bucket.bucket
}

output "bucket_arn" {
  description = "Application S3 bucket ARN"
  value       = aws_s3_bucket.terraform_s3_bucket.arn
}

output "analysis_queue_url" {
  description = "FIFO analysis queue URL"
  value       = aws_sqs_queue.analysis.url
}

output "analysis_dead_letter_queue_url" {
  description = "FIFO analysis dead-letter queue URL"
  value       = aws_sqs_queue.analysis_dead_letter.url
}

output "analysis_complete_topic_arn" {
  description = "SNS topic ARN published when analysis completes"
  value       = aws_sns_topic.analysis_complete.arn
}

output "users_table_name" {
  value = aws_dynamodb_table.users.name
}

output "login_history_table_name" {
  value = aws_dynamodb_table.login_history.name
}

output "password_reset_table_name" {
  value = aws_dynamodb_table.password_reset.name
}

output "otps_table_name" {
  value = aws_dynamodb_table.otps.name
}

output "analyses_table_name" {
  value = aws_dynamodb_table.analyses.name
}

output "completion_lambda_function_name" {
  description = "Analysis completion Lambda function name"
  value       = aws_lambda_function.analysis_completion.function_name
}
