locals {
  iam_account_id      = "817817875692"
  iam_resource_region = "us-east-1"
}

variable "github_eice_endpoint_id" {
  description = "EC2 Instance Connect Endpoint that the GitHub deployment user may access"
  type        = string
  default     = "eice-05b0600db42072e83"
}

variable "github_eice_instance_ids" {
  description = "EC2 instances that the GitHub deployment user may access through EICE"
  type        = set(string)
  default = [
    "i-0b4fbf3f4de952cc3",
    "i-0d74afb4ece339164",
    "i-0664e55923cd0f5c2",
  ]
}

variable "signin_lambda_memory_size" {
  description = "Memory allocated to the sign-in and sign-up Lambda function in MB"
  type        = number
  default     = 512

  validation {
    condition     = var.signin_lambda_memory_size >= 128 && var.signin_lambda_memory_size <= 10240
    error_message = "signin_lambda_memory_size must be between 128 and 10240 MB."
  }
}

resource "aws_iam_role" "backend_runtime" {
  name        = "retail-ec2role"
  description = "Allows EC2 instances to call AWS services on your behalf."

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  lifecycle {
    ignore_changes = [managed_policy_arns]
  }
}

resource "aws_iam_role" "frontend_runtime" {
  name = "retail-frontend-runtime-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  lifecycle {
    ignore_changes = [managed_policy_arns]
  }
}

resource "aws_iam_role" "signin_lambda" {
  name = "retaillen-signin-lambda"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  lifecycle {
    ignore_changes = [inline_policy, managed_policy_arns]
  }
}

resource "aws_iam_policy" "backend_runtime" {
  name        = "retaillen-backend-runtime-policy"
  description = "for backend server to run the code"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "S3ReadPublicUploadsResults"
        Effect = "Allow"
        Action = "s3:GetObject"
        Resource = [
          "arn:aws:s3:::retaillen-dev/public/*",
          "arn:aws:s3:::retaillen-dev/uploads/*",
          "arn:aws:s3:::retaillen-dev/results/*",
        ]
      },
      {
        Sid    = "S3PutUploadsAndResults"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:DeleteObject",
        ]
        Resource = [
          "arn:aws:s3:::retaillen-dev/uploads/*",
          "arn:aws:s3:::retaillen-dev/results/*",
        ]
      },
      {
        Sid    = "DynamoDbAppTables"
        Effect = "Allow"
        Action = [
          "dynamodb:DescribeTable",
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query",
          "dynamodb:Scan",
        ]
        Resource = [
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-users",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-users/index/*",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-login-history",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-login-history/index/*",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-password-reset",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-otps",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-analyses",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-analyses/index/*",
        ]
      },
      {
        Sid    = "SqsAnalysisQueue"
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:SendMessage",
          "sqs:GetQueueAttributes",
          "sqs:ChangeMessageVisibility",
        ]
        Resource = "arn:aws:sqs:${local.iam_resource_region}:${local.iam_account_id}:retaillen-analysis-queue"
      },
      {
        Sid      = "SnsSmsOtp"
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = "*"
        Condition = {
          StringEquals = {
            "sns:Protocol" = "sms"
          }
        }
      },
      {
        Sid    = "SnsAnalysisComplete"
        Effect = "Allow"
        Action = [
          "sns:Publish",
          "sns:Subscribe",
          "sns:Unsubscribe",
          "sns:SetSubscriptionAttributes",
        ]
        Resource = [
          "arn:aws:sns:${local.iam_resource_region}:${local.iam_account_id}:retaillen-analysis-complete",
          "arn:aws:sns:${local.iam_resource_region}:${local.iam_account_id}:retaillen-analysis-complete:*",
        ]
      },
      {
        Sid    = "ReadRuntimeSecrets"
        Effect = "Allow"
        Action = "secretsmanager:GetSecretValue"
        Resource = [
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/jwt-*",
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/openai-*",
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/REDIS_URL-*",
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/REDIS_PASSWORD-*",
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/SMTP_USER-*",
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/SMTP_PASSWORD-*",
        ]
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "backend_runtime" {
  role       = aws_iam_role.backend_runtime.name
  policy_arn = aws_iam_policy.backend_runtime.arn
}

resource "aws_iam_policy" "frontend_runtime" {
  name = "frontend-runtime-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadFrontendRuntimeSecrets"
        Effect = "Allow"
        Action = "secretsmanager:GetSecretValue"
        Resource = [
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/AUTH_API_URL-*",
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/REDIS_URL-*",
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/REDIS_PASSWORD-*",
          "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/SESSION_COOKIE_PASSWORD-*",
        ]
      },
      {
        Sid    = "AllowFrontendContainerLogs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams",
        ]
        Resource = [
          "arn:aws:logs:${local.iam_resource_region}:${local.iam_account_id}:log-group:/retaillen/frontend",
          "arn:aws:logs:${local.iam_resource_region}:${local.iam_account_id}:log-group:/retaillen/frontend:log-stream:*",
        ]
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "frontend_runtime" {
  role       = aws_iam_role.frontend_runtime.name
  policy_arn = aws_iam_policy.frontend_runtime.arn
}

resource "aws_iam_role_policy" "signin_lambda_execution" {
  name = "signin-lamdba-policy"
  role = aws_iam_role.signin_lambda.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Logs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
        ]
        Resource = "arn:aws:logs:${local.iam_resource_region}:${local.iam_account_id}:log-group:/aws/lambda/retaillen-signin*"
      },
      {
        Sid    = "UsersAndLoginHistory"
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query",
        ]
        Resource = [
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-users",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-users/index/*",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-login-history",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-login-history/index/*",
          "arn:aws:dynamodb:${local.iam_resource_region}:${local.iam_account_id}:table/retaillen-otps",
        ]
      },
      {
        Sid      = "SmsOtp"
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = "*"
        Condition = {
          StringEquals = {
            "sns:Protocol" = "sms"
          }
        }
      },
      {
        Sid      = "ReadJwtSecret"
        Effect   = "Allow"
        Action   = "secretsmanager:GetSecretValue"
        Resource = "arn:aws:secretsmanager:${local.iam_resource_region}:${local.iam_account_id}:secret:retaillen/jwt-*"
      },
    ]
  })
}

resource "aws_lambda_function" "signin" {
  function_name = "retaillen-signin"
  filename      = "${path.module}/../dist/signin-lambda.zip"
  source_code_hash = filebase64sha256(
    "${path.module}/../dist/signin-lambda.zip"
  )

  role          = aws_iam_role.signin_lambda.arn
  handler       = "lambda_signin.handler.lambda_handler"
  runtime       = "python3.12"
  architectures = ["x86_64"]
  memory_size   = var.signin_lambda_memory_size
  timeout       = 15

  environment {
    variables = {
      APP_ENV         = "aws"
      JWT_SECRET_NAME = "retaillen/jwt"
    }
  }

  depends_on = [aws_iam_role_policy.signin_lambda_execution]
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

output "signin_lambda_function_url" {
  value = aws_lambda_function_url.signin.function_url
}

resource "aws_iam_user_policy" "github_eice" {
  name = "github-vm-connect-ec2-policy"
  user = "github-eice"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DescribeInstancesForEiceSsh"
        Effect   = "Allow"
        Action   = "ec2:DescribeInstances"
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = local.iam_resource_region
          }
        }
      },
      {
        Sid      = "DescribeEiceEndpoint"
        Effect   = "Allow"
        Action   = "ec2:DescribeInstanceConnectEndpoints"
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = local.iam_resource_region
          }
        }
      },
      {
        Sid    = "SendSshPublicKey"
        Effect = "Allow"
        Action = "ec2-instance-connect:SendSSHPublicKey"
        Resource = [
          for instance_id in var.github_eice_instance_ids :
          "arn:aws:ec2:${local.iam_resource_region}:${local.iam_account_id}:instance/${instance_id}"
        ]
        Condition = {
          StringEquals = {
            "ec2:osuser" = "mike"
          }
        }
      },
      {
        Sid      = "OpenEiceTunnel"
        Effect   = "Allow"
        Action   = "ec2-instance-connect:OpenTunnel"
        Resource = "arn:aws:ec2:${local.iam_resource_region}:${local.iam_account_id}:instance-connect-endpoint/${var.github_eice_endpoint_id}"
      },
    ]
  })
}

resource "aws_iam_user_policy" "signin_lambda_deployer" {
  name = "signin-lambda-deployer"
  user = "mike"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "LambdaSignInFunction"
        Effect = "Allow"
        Action = [
          "lambda:CreateFunction",
          "lambda:UpdateFunctionCode",
          "lambda:UpdateFunctionConfiguration",
          "lambda:GetFunction",
          "lambda:GetFunctionConfiguration",
          "lambda:DeleteFunction",
          "lambda:AddPermission",
          "lambda:RemovePermission",
          "lambda:GetPolicy",
          "lambda:CreateFunctionUrlConfig",
          "lambda:UpdateFunctionUrlConfig",
          "lambda:GetFunctionUrlConfig",
          "lambda:DeleteFunctionUrlConfig",
          "lambda:TagResource",
          "lambda:UntagResource",
          "lambda:ListTags",
        ]
        Resource = [
          "arn:aws:lambda:${local.iam_resource_region}:${local.iam_account_id}:function:retaillen-signin",
          "arn:aws:lambda:${local.iam_resource_region}:${local.iam_account_id}:function:retaillen-signin:*",
        ]
      },
      {
        Sid    = "IamLambdaExecutionRole"
        Effect = "Allow"
        Action = [
          "iam:CreateRole",
          "iam:GetRole",
          "iam:PassRole",
          "iam:PutRolePolicy",
          "iam:GetRolePolicy",
          "iam:TagRole",
        ]
        Resource = "arn:aws:iam::${local.iam_account_id}:role/retaillen-signin-lambda"
      },
    ]
  })
}

import {
  to = aws_iam_role.backend_runtime
  id = "retail-ec2role"
}

import {
  to = aws_iam_role.frontend_runtime
  id = "retail-frontend-runtime-role"
}

import {
  to = aws_iam_role.signin_lambda
  id = "retaillen-signin-lambda"
}

import {
  to = aws_iam_policy.backend_runtime
  id = "arn:aws:iam::817817875692:policy/retaillen-backend-runtime-policy"
}

import {
  to = aws_iam_policy.frontend_runtime
  id = "arn:aws:iam::817817875692:policy/frontend-runtime-policy"
}

import {
  to = aws_iam_role_policy.signin_lambda_execution
  id = "retaillen-signin-lambda:signin-lamdba-policy"
}

import {
  to = aws_iam_user_policy.github_eice
  id = "github-eice:github-vm-connect-ec2-policy"
}