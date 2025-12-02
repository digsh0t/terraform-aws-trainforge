# ------------------------------------------------------------------------------
# Compute Module - EC2 Training Instance
# ------------------------------------------------------------------------------

locals {
  is_gpu = length(regexall("^(g[0-9]|p[0-9])", var.instance_type)) > 0
}

# Deep Learning AMI for GPU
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

# Ubuntu AMI for CPU
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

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

resource "aws_instance" "this" {
  ami                    = local.is_gpu ? data.aws_ami.deep_learning.id : data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.security_group_id]
  iam_instance_profile   = var.instance_profile_name

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  user_data = base64encode(templatefile("${path.module}/templates/user_data.sh", {
    run_id                = var.run_id
    instance_type         = var.instance_type
    repo_url              = var.repo_url
    training_script       = var.training_script
    requirements_file     = var.requirements_file
    bucket_name           = var.bucket_name
    auto_shutdown_minutes = var.auto_shutdown_minutes
    is_gpu                = local.is_gpu
  }))

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tags = merge(var.tags, {
    Name     = "${var.name_prefix}-${var.run_id}"
    AutoStop = "true"
  })

  lifecycle {
    ignore_changes = [ami]
  }
}
