# terraform-aws-trainforge

Terraform module for provisioning ephemeral AWS EC2 instances for ML training jobs. Used by [TrainForge](https://github.com/digsh0t/ai-training-cluster-setup) to run training workloads via GitHub Actions.

## Features

- 🚀 Ephemeral EC2 instances (CPU or GPU)
- 📦 S3 bucket for artifacts
- 🔐 IAM roles with least-privilege access
- 🐳 Docker & NVIDIA container toolkit (GPU instances)
- ⏰ Auto-shutdown after training completion
- 📊 Training logs uploaded to S3

## Usage

### Basic Usage

```hcl
module "training" {
  source  = "github.com/digsh0t/terraform-aws-trainforge?ref=v1.0.0"

  project_name     = "my-ml-project"
  environment      = "dev"
  instance_type    = "t3.medium"
  repo_url         = "https://github.com/myuser/my-ml-repo.git"
  training_script  = "train.py"
  run_id           = "run-123"
}
```

### GPU Training

```hcl
module "training" {
  source  = "github.com/digsh0t/terraform-aws-trainforge?ref=v1.0.0"

  project_name     = "my-ml-project"
  environment      = "prod"
  instance_type    = "g4dn.xlarge"  # NVIDIA T4 GPU
  repo_url         = "https://github.com/myuser/my-ml-repo.git"
  training_script  = "train.py"
  requirements_file = "requirements.txt"
  run_id           = "run-456"
  root_volume_size = 100
}
```

## Instance Types

| Template | Instance Type | vCPUs | Memory | GPU | Cost/hr* |
|----------|--------------|-------|--------|-----|----------|
| cpu-small | t3.medium | 2 | 4 GB | - | ~$0.04 |
| cpu-large | t3.xlarge | 4 | 16 GB | - | ~$0.17 |
| gpu-t4 | g4dn.xlarge | 4 | 16 GB | T4 | ~$0.53 |
| gpu-a10 | g5.xlarge | 4 | 16 GB | A10G | ~$1.01 |

*Prices are approximate for us-east-1, on-demand pricing.

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.0 |
| aws | >= 5.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| project_name | Project name for resource naming | `string` | `"trainforge"` | no |
| environment | Environment (dev/staging/prod) | `string` | `"dev"` | no |
| instance_type | EC2 instance type | `string` | `"t3.medium"` | no |
| repo_url | Git repository URL to clone | `string` | n/a | yes |
| training_script | Path to training script | `string` | `"train.py"` | no |
| requirements_file | Path to requirements file | `string` | `"requirements.txt"` | no |
| run_id | Unique identifier for this run | `string` | n/a | yes |
| root_volume_size | Root EBS volume size in GB | `number` | `50` | no |
| auto_shutdown_minutes | Minutes after completion to shutdown | `number` | `5` | no |

## Outputs

| Name | Description |
|------|-------------|
| instance_id | EC2 instance ID |
| instance_public_ip | Public IP of the instance |
| bucket_name | S3 bucket for artifacts |
| bucket_arn | S3 bucket ARN |

## How It Works

1. **Provision**: Creates EC2 instance, S3 bucket, IAM roles, security group
2. **User Data**: Instance boots and runs setup script automatically:
   - Installs Python, Docker, AWS CLI
   - Clones your repository
   - Installs dependencies
   - Runs training script
   - Uploads results to S3
   - Signals completion
3. **Cleanup**: Instance self-terminates, Terraform destroys remaining resources

## License

MIT
