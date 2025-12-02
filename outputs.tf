# ------------------------------------------------------------------------------
# TrainForge - Outputs
# ------------------------------------------------------------------------------

# ------------------------------------------------------------------------------
# Instance Info
# ------------------------------------------------------------------------------

output "instance_id" {
  description = "EC2 instance ID"
  value       = module.compute.instance_id
}

output "instance_public_ip" {
  description = "Public IP address of the training instance"
  value       = module.compute.public_ip
}

output "instance_private_ip" {
  description = "Private IP address of the training instance"
  value       = module.compute.private_ip
}

output "is_gpu_instance" {
  description = "Whether the instance is GPU-enabled"
  value       = module.compute.is_gpu
}

# ------------------------------------------------------------------------------
# Storage Info
# ------------------------------------------------------------------------------

output "bucket_name" {
  description = "S3 bucket name for artifacts"
  value       = module.storage.bucket_id
}

output "bucket_arn" {
  description = "S3 bucket ARN"
  value       = module.storage.bucket_arn
}

output "artifacts_path" {
  description = "S3 path to training artifacts"
  value       = "s3://${module.storage.bucket_id}/${var.run_id}/"
}

# ------------------------------------------------------------------------------
# Security Info
# ------------------------------------------------------------------------------

output "security_group_id" {
  description = "Security group ID"
  value       = module.networking.security_group_id
}

output "iam_role_arn" {
  description = "IAM role ARN for the training instance"
  value       = module.iam.role_arn
}
