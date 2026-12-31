variable "name" {
  description = "Name prefix for network resources"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the application VPC"
  type        = string
}

variable "tags" {
  description = "Tags applied to named network resources"
  type        = map(string)
  default     = {}
}
