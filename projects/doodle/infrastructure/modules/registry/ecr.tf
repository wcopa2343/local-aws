# ECR requires lowercase names: set-le-ss/..., set-staging-ss/..., set-prod-ss/...
locals {
  prefix = "set-${lower(var.env_label)}-ss"
}

resource "aws_ecr_repository" "html_conversion" {
  name         = "${local.prefix}/html-to-pdf"
  force_delete = var.force_delete
  tags         = var.common_tags
}

resource "aws_ecr_repository" "office_conversion" {
  name         = "${local.prefix}/ms-to-pdf"
  force_delete = var.force_delete
  tags         = var.common_tags
}
