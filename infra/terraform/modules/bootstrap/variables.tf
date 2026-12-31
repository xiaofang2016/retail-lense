variable "role_name" {
  description = "Name of the provisioner IAM role"
  type        = string
}

variable "trusted_role_arn" {
  description = "IAM role allowed to assume the provisioner role"
  type        = string
}

variable "auth_role_name" {
  description = "Existing authentication role that receives sts:AssumeRole on the provisioner"
  type        = string
}

variable "assume_policy_name" {
  description = "Inline policy name attached to the authentication role"
  type        = string
}

variable "provisioner_policy_name" {
  description = "Inline policy name attached to the provisioner role"
  type        = string
}

variable "provisioner_policy_json" {
  description = "IAM policy document granted to the provisioner role"
  type        = string
}
