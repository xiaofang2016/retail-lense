variable "name" {
  description = "Name prefix for data-plane resources"
  type        = string
}

variable "bucket_name" {
  description = "Application S3 bucket name"
  type        = string
}

variable "account_id" {
  description = "AWS account ID used in IAM resource ARNs"
  type        = string
}

variable "region" {
  description = "AWS region used in IAM resource ARNs"
  type        = string
}

variable "completion_lambda_source_file" {
  description = "Path to the analysis completion Lambda handler"
  type        = string
}

variable "completion_lambda_zip_path" {
  description = "Path where the analysis completion Lambda zip is written"
  type        = string
}
