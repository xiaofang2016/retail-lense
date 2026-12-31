variable "role_arn" {
  description = "Execution role ARN for the sign-in Lambda"
  type        = string
}

variable "lambda_zip_path" {
  description = "Path to the packaged sign-in Lambda zip"
  type        = string
}

variable "memory_size" {
  description = "Memory allocated to the sign-in and sign-up Lambda function in MB"
  type        = number

  validation {
    condition     = var.memory_size >= 128 && var.memory_size <= 10240
    error_message = "memory_size must be between 128 and 10240 MB."
  }
}
