variable "environment" {
  type = string
}

variable "lifecycle_prefix" {
  description = "Prefix the expiration applies to (\"\" = whole bucket)"
  type        = string
}

variable "common_tags" {
  type = map(string)
}
