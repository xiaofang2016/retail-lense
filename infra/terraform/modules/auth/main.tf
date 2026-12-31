resource "aws_lambda_function" "signin" {
  function_name = "retaillen-signin"
  filename      = var.lambda_zip_path
  source_code_hash = filebase64sha256(
    var.lambda_zip_path
  )

  role          = var.role_arn
  handler       = "lambda_signin.handler.lambda_handler"
  runtime       = "python3.12"
  architectures = ["x86_64"]
  memory_size   = var.memory_size
  timeout       = 15

  environment {
    variables = {
      APP_ENV         = "aws"
      JWT_SECRET_NAME = "retaillen/jwt"
    }
  }
}

resource "aws_lambda_function_url" "signin" {
  function_name      = aws_lambda_function.signin.function_name
  authorization_type = "NONE"
}

resource "aws_lambda_permission" "signin_function_url" {
  statement_id           = "AllowPublicFunctionUrl"
  action                 = "lambda:InvokeFunctionUrl"
  function_name          = aws_lambda_function.signin.function_name
  principal              = "*"
  function_url_auth_type = "NONE"
}
