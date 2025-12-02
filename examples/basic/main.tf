# =============================================================================
# Example: Basic CPU Training
# =============================================================================

module "training" {
  source = "../"

  project_name      = "my-ml-project"
  environment       = "dev"
  instance_type     = "t3.medium"
  repo_url          = "https://github.com/username/ml-training-demo.git"
  training_script   = "train.py"
  requirements_file = "requirements.txt"
  run_id            = "run-001"
}

output "instance_ip" {
  value = module.training.instance_public_ip
}

output "artifacts" {
  value = module.training.artifacts_path
}
