variable "account_id" {
  description = "AWS account ID used in IAM resource ARNs"
  type        = string
}

variable "region" {
  description = "AWS region used in IAM resource ARNs"
  type        = string
}

variable "github_eice_endpoint_id" {
  description = "EC2 Instance Connect Endpoint that the GitHub deployment user may access"
  type        = string
}

variable "github_eice_instance_ids" {
  description = "EC2 instances that the GitHub deployment user may access through EICE"
  type        = set(string)
}
