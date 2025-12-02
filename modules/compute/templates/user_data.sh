#!/bin/bash
set -ex

# Log output
exec > >(tee /var/log/training.log) 2>&1

echo "=============================================="
echo "TrainForge Training Job"
echo "=============================================="
echo "Run ID: ${run_id}"
echo "Instance Type: ${instance_type}"
echo "Repository: ${repo_url}"
echo "Training Script: ${training_script}"
echo "Started at: $(date)"
echo "=============================================="

# Update and install packages
apt-get update -y
apt-get install -y python3-pip python3-venv git curl unzip jq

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

%{ if is_gpu ~}
# Install NVIDIA Container Toolkit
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
%{ endif ~}

# Setup workspace
mkdir -p /opt/training /opt/outputs
cd /opt/training

# Clone repo
echo "Cloning repository..."
git clone ${repo_url} repo
cd repo

# Setup Python environment
echo "Setting up Python environment..."
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip

# Install requirements
if [ -f "${requirements_file}" ]; then
  echo "Installing requirements from ${requirements_file}..."
  pip install -r ${requirements_file}
fi

# Run training
echo "=============================================="
echo "Starting training: ${training_script}"
echo "=============================================="

TRAINING_START=$(date +%s)
python ${training_script} --output /opt/outputs 2>&1 || TRAIN_EXIT_CODE=$?
TRAINING_END=$(date +%s)
TRAINING_DURATION=$((TRAINING_END - TRAINING_START))

echo "=============================================="
echo "Training completed in $TRAINING_DURATION seconds"
echo "Exit code: $${TRAIN_EXIT_CODE:-0}"
echo "=============================================="

# Upload results
echo "Uploading results to S3..."
BUCKET="${bucket_name}"
RUN_ID="${run_id}"

aws s3 cp /opt/outputs s3://$BUCKET/$RUN_ID/outputs/ --recursive || true
aws s3 cp /var/log/training.log s3://$BUCKET/$RUN_ID/logs/training.log || true

# Create summary
cat > /tmp/summary.json << SUMMARY
{
  "run_id": "$RUN_ID",
  "status": "$${TRAIN_EXIT_CODE:-0}",
  "duration_seconds": $TRAINING_DURATION,
  "instance_type": "${instance_type}",
  "completed_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
SUMMARY
aws s3 cp /tmp/summary.json s3://$BUCKET/$RUN_ID/summary.json

# Signal completion
echo "completed" > /tmp/status
aws s3 cp /tmp/status s3://$BUCKET/$RUN_ID/status

echo "=============================================="
echo "Results uploaded to s3://$BUCKET/$RUN_ID/"
echo "Instance will shutdown in ${auto_shutdown_minutes} minutes"
echo "=============================================="

# Schedule shutdown
shutdown -h +${auto_shutdown_minutes}
