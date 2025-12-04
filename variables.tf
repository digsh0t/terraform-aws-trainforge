# ------------------------------------------------------------------------------
# TrainForge - Variables
# ------------------------------------------------------------------------------

# ------------------------------------------------------------------------------
# Project Settings
# ------------------------------------------------------------------------------

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "trainforge"
}

variable "environment" {
  description = "Environment (dev/staging/prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

# ------------------------------------------------------------------------------
# Training Settings
# ------------------------------------------------------------------------------

variable "run_id" {
  description = "Unique identifier for this training run"
  type        = string
}

variable "repo_url" {
  description = "Git repository URL to clone for training"
  type        = string
}

variable "run_command" {
  description = "Command to run for training (e.g., 'python train.py' or 'bash run.sh')"
  type        = string
  default     = "python train.py"
}

variable "requirements_file" {
  description = "Path to Python requirements file"
  type        = string
  default     = "requirements.txt"
}

# ------------------------------------------------------------------------------
# Instance Settings
# ------------------------------------------------------------------------------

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

variable "root_volume_size" {
  description = "Size of root EBS volume in GB"
  type        = number
  default     = 50

  validation {
    condition     = var.root_volume_size >= 20 && var.root_volume_size <= 500
    error_message = "Root volume size must be between 20 and 500 GB."
  }
}

variable "auto_shutdown_minutes" {
  description = "Minutes after training completion to shutdown instance"
  type        = number
  default     = 5

  validation {
    condition     = var.auto_shutdown_minutes >= 1 && var.auto_shutdown_minutes <= 60
    error_message = "Auto shutdown must be between 1 and 60 minutes."
  }
}

# ------------------------------------------------------------------------------
# Storage Settings
# ------------------------------------------------------------------------------

variable "artifact_retention_days" {
  description = "Days to retain artifacts in S3 before expiration"
  type        = number
  default     = 30

  validation {
    condition     = var.artifact_retention_days >= 1 && var.artifact_retention_days <= 365
    error_message = "Retention days must be between 1 and 365."
  }
}
