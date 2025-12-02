# =============================================================================
# TrainForge Terraform Module - Outputs
# =============================================================================

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.training.id
}

output "instance_public_ip" {
  description = "Public IP address of the training instance"
  value       = aws_instance.training.public_ip
}

output "instance_private_ip" {
  description = "Private IP address of the training instance"
  value       = aws_instance.training.private_ip
}

output "bucket_name" {
  description = "S3 bucket name for artifacts"
  value       = aws_s3_bucket.artifacts.id
}

output "bucket_arn" {
  description = "S3 bucket ARN"
  value       = aws_s3_bucket.artifacts.arn
}

output "artifacts_path" {
  description = "S3 path to training artifacts"
  value       = "s3://${aws_s3_bucket.artifacts.id}/${var.run_id}/"
}

output "security_group_id" {
  description = "Security group ID"
  value       = aws_security_group.training.id
}

output "iam_role_arn" {
  description = "IAM role ARN for the training instance"
  value       = aws_iam_role.training.arn
}
