# =============================================================================
# TrainForge Terraform Module - Main Configuration
# =============================================================================
# Provisions ephemeral EC2 instances for ML training workloads.
# Instances auto-terminate after training completion.
# =============================================================================

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
  
  # Detect if we're using a GPU instance type
  is_gpu_instance = length(regexall("^(g[0-9]|p[0-9])", var.instance_type)) > 0
  
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
    TrainRunId  = var.run_id
  }
}

# =============================================================================
# Data Sources
# =============================================================================

data "aws_region" "current" {}

# AWS Deep Learning AMI for GPU instances
data "aws_ami" "deep_learning" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Deep Learning Base OSS Nvidia Driver GPU AMI (Ubuntu 22.04) *"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# Ubuntu AMI for CPU instances
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# Default VPC
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# =============================================================================
# S3 Bucket for Artifacts
# =============================================================================

resource "aws_s3_bucket" "artifacts" {
  bucket        = "${local.name_prefix}-artifacts-${var.run_id}"
  force_destroy = true
  
  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-artifacts"
  })
}

resource "aws_s3_bucket_lifecycle_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  rule {
    id     = "expire-old-artifacts"
    status = "Enabled"

    expiration {
      days = var.artifact_retention_days
    }
  }
}

# =============================================================================
# Security Group
# =============================================================================

resource "aws_security_group" "training" {
  name_prefix = "${local.name_prefix}-training-"
  description = "Security group for TrainForge training instance"
  vpc_id      = data.aws_vpc.default.id

  # Outbound: Allow all (needed for package downloads, S3 access)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-training-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# =============================================================================
# IAM Role & Instance Profile
# =============================================================================

resource "aws_iam_role" "training" {
  name_prefix = "${local.name_prefix}-training-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy" "s3_access" {
  name_prefix = "s3-access-"
  role        = aws_iam_role.training.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket",
          "s3:DeleteObject"
        ]
        Resource = [
          aws_s3_bucket.artifacts.arn,
          "${aws_s3_bucket.artifacts.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "training" {
  name_prefix = "${local.name_prefix}-training-"
  role        = aws_iam_role.training.name
  
  tags = local.common_tags
}

# =============================================================================
# User Data Script
# =============================================================================

locals {
  user_data = <<-EOF
    #!/bin/bash
    set -ex

    # Log output to file
    exec > >(tee /var/log/training.log) 2>&1
    
    echo "=============================================="
    echo "TrainForge Training Job"
    echo "=============================================="
    echo "Run ID: ${var.run_id}"
    echo "Instance Type: ${var.instance_type}"
    echo "Repository: ${var.repo_url}"
    echo "Training Script: ${var.training_script}"
    echo "Started at: $(date)"
    echo "=============================================="

    # Update system
    apt-get update -y
    
    # Install base packages
    apt-get install -y \
      python3-pip \
      python3-venv \
      git \
      curl \
      unzip \
      jq

    # Install AWS CLI v2
    curl -sL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip -q awscliv2.zip
    ./aws/install
    rm -rf aws awscliv2.zip

    # Install Docker
    apt-get install -y apt-transport-https ca-certificates software-properties-common
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
    apt-get update -y
    apt-get install -y docker-ce docker-ce-cli containerd.io
    systemctl start docker
    systemctl enable docker
    usermod -aG docker ubuntu

    %{if local.is_gpu_instance}
    # Install NVIDIA Container Toolkit (GPU instances only)
    echo "Installing NVIDIA Container Toolkit..."
    distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
    curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
      sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
      tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
    apt-get update -y
    apt-get install -y nvidia-container-toolkit
    nvidia-ctk runtime configure --runtime=docker
    systemctl restart docker
    
    echo "GPU Info:"
    nvidia-smi || echo "nvidia-smi not available"
    %{endif}

    # Create working directory
    mkdir -p /opt/training /opt/outputs
    cd /opt/training

    # Clone repository
    echo "Cloning repository..."
    git clone ${var.repo_url} repo
    cd repo

    # Setup Python virtual environment
    echo "Setting up Python environment..."
    python3 -m venv venv
    source venv/bin/activate
    pip install --upgrade pip

    # Install requirements if file exists
    if [ -f "${var.requirements_file}" ]; then
      echo "Installing requirements from ${var.requirements_file}..."
      pip install -r ${var.requirements_file}
    fi

    # Run training script
    echo "=============================================="
    echo "Starting training: ${var.training_script}"
    echo "=============================================="
    
    TRAINING_START=$(date +%s)
    python ${var.training_script} --output /opt/outputs 2>&1 || TRAIN_EXIT_CODE=$?
    TRAINING_END=$(date +%s)
    TRAINING_DURATION=$((TRAINING_END - TRAINING_START))
    
    echo "=============================================="
    echo "Training completed in $TRAINING_DURATION seconds"
    echo "Exit code: $${TRAIN_EXIT_CODE:-0}"
    echo "=============================================="

    # Upload results to S3
    echo "Uploading results to S3..."
    BUCKET="${aws_s3_bucket.artifacts.id}"
    RUN_ID="${var.run_id}"
    
    aws s3 cp /opt/outputs s3://$BUCKET/$RUN_ID/outputs/ --recursive || true
    aws s3 cp /var/log/training.log s3://$BUCKET/$RUN_ID/logs/training.log || true

    # Create and upload summary
    cat > /tmp/summary.json << SUMMARY
    {
      "run_id": "$RUN_ID",
      "status": "$${TRAIN_EXIT_CODE:-0}",
      "duration_seconds": $TRAINING_DURATION,
      "instance_type": "${var.instance_type}",
      "completed_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    }
    SUMMARY
    aws s3 cp /tmp/summary.json s3://$BUCKET/$RUN_ID/summary.json

    # Signal completion
    echo "completed" > /tmp/status
    aws s3 cp /tmp/status s3://$BUCKET/$RUN_ID/status

    echo "=============================================="
    echo "All results uploaded to s3://$BUCKET/$RUN_ID/"
    echo "Instance will shutdown in ${var.auto_shutdown_minutes} minutes"
    echo "=============================================="

    # Schedule shutdown
    shutdown -h +${var.auto_shutdown_minutes}
  EOF
}

# =============================================================================
# EC2 Training Instance
# =============================================================================

resource "aws_instance" "training" {
  ami                    = local.is_gpu_instance ? data.aws_ami.deep_learning.id : data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = data.aws_subnets.default.ids[0]
  vpc_security_group_ids = [aws_security_group.training.id]
  iam_instance_profile   = aws_iam_instance_profile.training.name

  # Storage
  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  # User data for training
  user_data = base64encode(local.user_data)

  # Metadata options (IMDSv2 for security)
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tags = merge(local.common_tags, {
    Name     = "${local.name_prefix}-training-${var.run_id}"
    AutoStop = "true"
  })

  lifecycle {
    ignore_changes = [ami]
  }
}
