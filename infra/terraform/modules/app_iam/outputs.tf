output "backend_runtime_policy_arn" {
  description = "ARN of the backend runtime IAM policy"
  value       = aws_iam_policy.backend_runtime.arn
}

output "frontend_runtime_policy_arn" {
  description = "ARN of the frontend runtime IAM policy"
  value       = aws_iam_policy.frontend_runtime.arn
}

output "signin_lambda_role_arn" {
  description = "ARN of the sign-in Lambda execution role"
  value       = aws_iam_role.signin_lambda.arn
}

output "signin_lambda_execution_policy_id" {
  description = "ID of the sign-in Lambda inline execution policy"
  value       = aws_iam_role_policy.signin_lambda_execution.id
}
