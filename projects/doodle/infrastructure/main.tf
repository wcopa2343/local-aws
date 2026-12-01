locals {
  common_tags = {
    Environment = var.environment
    Project     = "doodle"
    ManagedBy   = "terraform"
  }
}

module "storage" {
  source           = "./modules/storage"
  environment      = var.environment
  lifecycle_prefix = var.lifecycle_prefix
  common_tags      = local.common_tags
}

module "messaging" {
  source      = "./modules/messaging"
  env_label   = var.env_label
  common_tags = local.common_tags
}

module "registry" {
  source       = "./modules/registry"
  env_label    = var.env_label
  force_delete = var.target_env != "aws"
  common_tags  = local.common_tags
}

module "security" {
  source        = "./modules/security"
  env_label     = var.env_label
  common_tags   = local.common_tags
  s3_bucket_arn = module.storage.bucket_arn
  sqs_arns      = module.messaging.sqs_arns
}

module "compute" {
  source                    = "./modules/compute"
  environment               = var.environment
  env_label                 = var.env_label
  common_tags               = local.common_tags
  lambda_execution_role_arn = module.security.lambda_execution_role_arn
  s3_bucket_name            = module.storage.bucket_name
  sqs_arns                  = module.messaging.sqs_arns
}
