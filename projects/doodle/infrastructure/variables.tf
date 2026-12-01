variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "env_label" {
  description = "Environment label used in resource names: SET-<env_label>-... (dev = LE, staging = STAGING, prod = PROD)"
  type        = string

  validation {
    condition     = can(regex("^[A-Z][A-Z0-9]*$", var.env_label))
    error_message = "env_label must be uppercase letters/digits (e.g. LE, STAGING, PROD)."
  }
}

variable "lifecycle_prefix" {
  description = "S3 prefix the 2-day expiration applies to (\"\" = whole bucket)"
  type        = string
  default     = ""
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "target_env" {
  description = "Target: aws = real AWS; any other value (floci) = local emulator at tf_endpoint"
  type        = string
  default     = "floci"
}

variable "tf_endpoint" {
  description = "Emulator endpoint URL (empty for real AWS)"
  type        = string
  default     = "http://floci:4566"
}
