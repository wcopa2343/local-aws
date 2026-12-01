variable "environment" {
  type = string
}

variable "env_label" {
  type = string
}

variable "common_tags" {
  type = map(string)
}

variable "lambda_execution_role_arn" {
  type = string
}

variable "s3_bucket_name" {
  type = string
}

variable "sqs_arns" {
  type = map(string)
}
