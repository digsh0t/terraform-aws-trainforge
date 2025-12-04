# ------------------------------------------------------------------------------
# Example: GPU Training with NVIDIA T4
# ------------------------------------------------------------------------------

provider "aws" {
  region = "us-east-1"
}

module "training" {
  source = "../../"

  project_name      = "my-ml-project"
  environment       = "prod"
  instance_type     = "g4dn.xlarge"
  repo_url          = "https://github.com/username/ml-training-demo.git"
  run_command       = "python train.py --output /opt/outputs"
  requirements_file = "requirements.txt"
  run_id            = "gpu-run-001"
  root_volume_size  = 100
}

output "instance_ip" {
  value = module.training.instance_public_ip
}

output "artifacts" {
  value = module.training.artifacts_path
}

