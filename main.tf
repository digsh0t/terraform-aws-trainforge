# ------------------------------------------------------------------------------
# TrainForge - Main Configuration
# ------------------------------------------------------------------------------
# Provisions ephemeral EC2 instances for ML training workloads.
# Instances auto-terminate after training completion.
# ------------------------------------------------------------------------------

terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

# ------------------------------------------------------------------------------
# Local Variables
# ------------------------------------------------------------------------------

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
    TrainRunId  = var.run_id
  }
}

# ------------------------------------------------------------------------------
# Networking
# ------------------------------------------------------------------------------

module "networking" {
  source = "./modules/networking"

  name_prefix = local.name_prefix
  tags        = local.common_tags
}

# ------------------------------------------------------------------------------
# Storage
# ------------------------------------------------------------------------------

module "storage" {
  source = "./modules/storage"

  name_prefix    = local.name_prefix
  run_id         = var.run_id
  retention_days = var.artifact_retention_days
  tags           = local.common_tags
}

# ------------------------------------------------------------------------------
# IAM
# ------------------------------------------------------------------------------

module "iam" {
  source = "./modules/iam"

  name_prefix   = local.name_prefix
  s3_bucket_arn = module.storage.bucket_arn
  tags          = local.common_tags
}

# ------------------------------------------------------------------------------
# Compute
# ------------------------------------------------------------------------------

module "compute" {
  source = "./modules/compute"

  name_prefix           = local.name_prefix
  instance_type         = var.instance_type
  subnet_id             = module.networking.subnet_ids[0]
  security_group_id     = module.networking.security_group_id
  instance_profile_name = module.iam.instance_profile_name
  root_volume_size      = var.root_volume_size
  run_id                = var.run_id
  repo_url              = var.repo_url
  training_script       = var.training_script
  requirements_file     = var.requirements_file
  bucket_name           = module.storage.bucket_id
  auto_shutdown_minutes = var.auto_shutdown_minutes
  tags                  = local.common_tags
}
