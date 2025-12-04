# ------------------------------------------------------------------------------
# Compute Module - Variables
# ------------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID for the instance"
  type        = string
}

variable "security_group_id" {
  description = "Security group ID"
  type        = string
}

variable "instance_profile_name" {
  description = "IAM instance profile name"
  type        = string
}

variable "root_volume_size" {
  description = "Root volume size in GB"
  type        = number
  default     = 50
}

variable "run_id" {
  description = "Unique run identifier"
  type        = string
}

variable "repo_url" {
  description = "Git repository URL"
  type        = string
}

variable "run_command" {
  description = "Command to run for training"
  type        = string
}

variable "requirements_file" {
  description = "Python requirements file path"
  type        = string
}

variable "bucket_name" {
  description = "S3 bucket name for artifacts"
  type        = string
}

variable "auto_shutdown_minutes" {
  description = "Minutes to shutdown after training"
  type        = number
  default     = 5
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
