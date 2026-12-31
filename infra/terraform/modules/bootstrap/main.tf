resource "aws_iam_role" "provisioner" {
  name = var.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { AWS = var.trusted_role_arn }
    }]
  })
}

resource "aws_iam_role_policy" "provisioner" {
  name   = var.provisioner_policy_name
  role   = aws_iam_role.provisioner.id
  policy = var.provisioner_policy_json
}

resource "aws_iam_role_policy" "auth_assume_provisioner" {
  name = var.assume_policy_name
  role = var.auth_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "sts:AssumeRole"
      Resource = aws_iam_role.provisioner.arn
    }]
  })
}
