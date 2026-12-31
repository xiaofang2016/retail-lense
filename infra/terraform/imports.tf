import {
  to = module.app_iam.aws_iam_role.backend_runtime
  id = "retail-ec2role"
}

import {
  to = module.app_iam.aws_iam_role.frontend_runtime
  id = "retail-frontend-runtime-role"
}

import {
  to = module.app_iam.aws_iam_role.signin_lambda
  id = "retaillen-signin-lambda"
}

import {
  to = module.app_iam.aws_iam_policy.backend_runtime
  id = "arn:aws:iam::817817875692:policy/retaillen-backend-runtime-policy"
}

import {
  to = module.app_iam.aws_iam_policy.frontend_runtime
  id = "arn:aws:iam::817817875692:policy/frontend-runtime-policy"
}

import {
  to = module.app_iam.aws_iam_role_policy.signin_lambda_execution
  id = "retaillen-signin-lambda:signin-lamdba-policy"
}

import {
  to = module.app_iam.aws_iam_user_policy.github_eice
  id = "github-eice:github-vm-connect-ec2-policy"
}

import {
  to = module.observability.aws_cloudwatch_log_group.lambda["signin"]
  id = "/aws/lambda/retaillen-signin"
}
