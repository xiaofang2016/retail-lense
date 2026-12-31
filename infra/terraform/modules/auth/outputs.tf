output "function_name" {
  description = "Sign-in Lambda function name"
  value       = aws_lambda_function.signin.function_name
}

output "function_url" {
  description = "Public Function URL for sign-in and sign-up"
  value       = aws_lambda_function_url.signin.function_url
}
