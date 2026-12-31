provider "aws" {
  alias   = "bootstrap"
  region  = var.aws_region
  profile = var.aws_profile
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  assume_role {
    role_arn = "arn:aws:iam::${var.account_id}:role/${var.project_name}-${var.environment}-pipeline-provisioner"
  }
}
