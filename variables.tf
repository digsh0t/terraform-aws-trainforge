# =============================================================================
# TrainForge Terraform Module - Variables
# =============================================================================

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "trainforge"
}

variable "environment" {
  description = "Environment (dev/staging/prod)"
  type        = string
  default     = "dev"
}

variable "instance_type" {
  description = "EC2 instance type for training"
  type        = string
  default     = "t3.medium"

  validation {
    condition = contains([
      "t3.medium", "t3.large", "t3.xlarge", "t3.2xlarge",
      "m5.large", "m5.xlarge", "m5.2xlarge",
      "g4dn.xlarge", "g4dn.2xlarge", "g4dn.4xlarge",
      "g5.xlarge", "g5.2xlarge", "g5.4xlarge",
      "p3.2xlarge", "p3.8xlarge"
    ], var.instance_type)
    error_message = "Invalid instance type. Use a supported CPU or GPU instance."
  }
}

variable "repo_url" {
  description = "Git repository URL to clone for training"
  type        = string
}

variable "training_script" {
  description = "Path to the training script to execute"
  type        = string
  default     = "train.py"
}

variable "requirements_file" {
  description = "Path to Python requirements file"
  type        = string
  default     = "requirements.txt"
}

variable "run_id" {
  description = "Unique identifier for this training run"
  type        = string
}

variable "root_volume_size" {
  description = "Size of root EBS volume in GB"
  type        = number
  default     = 50
}

variable "auto_shutdown_minutes" {
  description = "Minutes after training completion to shutdown instance"
  type        = number
  default     = 5
}

variable "artifact_retention_days" {
  description = "Days to retain artifacts in S3 before expiration"
  type        = number
  default     = 30
}
