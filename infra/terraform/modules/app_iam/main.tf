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
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-users",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-users/index/*",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-login-history",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-login-history/index/*",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-password-reset",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-otps",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-analyses",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-analyses/index/*",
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
        Resource = "arn:aws:sqs:${var.region}:${var.account_id}:retaillen-analysis-queue"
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
          "arn:aws:sns:${var.region}:${var.account_id}:retaillen-analysis-complete",
          "arn:aws:sns:${var.region}:${var.account_id}:retaillen-analysis-complete:*",
        ]
      },
      {
        Sid    = "ReadRuntimeSecrets"
        Effect = "Allow"
        Action = "secretsmanager:GetSecretValue"
        Resource = [
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/jwt-*",
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/openai-*",
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/REDIS_URL-*",
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/REDIS_PASSWORD-*",
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/SMTP_USER-*",
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/SMTP_PASSWORD-*",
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
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/AUTH_API_URL-*",
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/REDIS_URL-*",
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/REDIS_PASSWORD-*",
          "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/SESSION_COOKIE_PASSWORD-*",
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
          "arn:aws:logs:${var.region}:${var.account_id}:log-group:/retaillen/frontend",
          "arn:aws:logs:${var.region}:${var.account_id}:log-group:/retaillen/frontend:log-stream:*",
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
        Resource = "arn:aws:logs:${var.region}:${var.account_id}:log-group:/aws/lambda/retaillen-signin*"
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
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-users",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-users/index/*",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-login-history",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-login-history/index/*",
          "arn:aws:dynamodb:${var.region}:${var.account_id}:table/retaillen-otps",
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
        Resource = "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:retaillen/jwt-*"
      },
    ]
  })
}

resource "aws_iam_role_policy" "auth_ecr_repositories" {
  name = "manage-fargate-ecr-repositories"
  role = "retaillen-auth-role"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ecr:CreateRepository",
        "ecr:DeleteRepository",
        "ecr:DescribeRepositories",
        "ecr:ListTagsForResource",
        "ecr:TagResource",
        "ecr:UntagResource",
      ]
      Resource = [
        "arn:aws:ecr:${var.region}:${var.account_id}:repository/retaillen-dev-backend",
        "arn:aws:ecr:${var.region}:${var.account_id}:repository/retaillen-dev-frontend",
      ]
    }]
  })
}

resource "aws_iam_role_policy" "auth_ecs_cluster" {
  name = "manage-fargate-ecs-cluster"
  role = "retaillen-auth-role"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ecs:CreateCluster",
        "ecs:DeleteCluster",
        "ecs:DescribeClusters",
        "ecs:ListTagsForResource",
        "ecs:TagResource",
        "ecs:UntagResource",
      ]
      Resource = "arn:aws:ecs:${var.region}:${var.account_id}:cluster/retaillen-dev-cluster"
    }]
  })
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
            "aws:RequestedRegion" = var.region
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
            "aws:RequestedRegion" = var.region
          }
        }
      },
      {
        Sid    = "SendSshPublicKey"
        Effect = "Allow"
        Action = "ec2-instance-connect:SendSSHPublicKey"
        Resource = [
          for instance_id in var.github_eice_instance_ids :
          "arn:aws:ec2:${var.region}:${var.account_id}:instance/${instance_id}"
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
        Resource = "arn:aws:ec2:${var.region}:${var.account_id}:instance-connect-endpoint/${var.github_eice_endpoint_id}"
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
          "arn:aws:lambda:${var.region}:${var.account_id}:function:retaillen-signin",
          "arn:aws:lambda:${var.region}:${var.account_id}:function:retaillen-signin:*",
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
        Resource = "arn:aws:iam::${var.account_id}:role/retaillen-signin-lambda"
      },
    ]
  })
}
