#!/bin/bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  SUDO="sudo"
  TARGET_USER="$USER"
else
  SUDO=""
  TARGET_USER="${SUDO_USER:-root}"
fi

echo "==> Installing base dependencies..."
$SUDO apt-get update
$SUDO apt-get install -y ca-certificates curl gnupg git

# 1. Install Docker
if ! command -v docker >/dev/null 2>&1; then
  echo "==> Installing Docker..."
  $SUDO install -m 0755 -d /etc/apt/keyrings
  $SUDO curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  $SUDO chmod a+r /etc/apt/keyrings/docker.asc

  # shellcheck source=/dev/null
  . /etc/os-release
  ARCH="$(dpkg --print-architecture)"
  echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/${ID} ${VERSION_CODENAME} stable" | \
    $SUDO tee /etc/apt/sources.list.d/docker.list >/dev/null

  $SUDO apt-get update
  $SUDO apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
else
  echo "==> Docker is already installed."
fi

$SUDO systemctl enable --now docker

if [ "$TARGET_USER" != "root" ]; then
  $SUDO usermod -aG docker "$TARGET_USER"
fi

# 2. Install kubectl
if ! command -v kubectl >/dev/null 2>&1; then
  echo "==> Installing kubectl..."
  ARCH="$(dpkg --print-architecture)"
  K8S_VERSION="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
  $SUDO curl -fsSL -o /usr/local/bin/kubectl "https://dl.k8s.io/release/${K8S_VERSION}/bin/linux/${ARCH}/kubectl"
  $SUDO chmod 0755 /usr/local/bin/kubectl
else
  echo "==> kubectl is already installed."
fi

# 3. Install k3d
if ! command -v k3d >/dev/null 2>&1; then
  echo "==> Installing k3d..."
  curl -fsSL https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | $SUDO bash
else
  echo "==> k3d is already installed."
fi

# Add 'k' alias for target user
USER_HOME="$(eval echo "~${TARGET_USER}")"
if [ -f "${USER_HOME}/.bashrc" ]; then
  grep -qxF "alias k='kubectl'" "${USER_HOME}/.bashrc" || echo "alias k='kubectl'" >> "${USER_HOME}/.bashrc"
fi

echo ""
echo "==> Installation complete!"
docker --version
kubectl version --client
k3d version
echo "==> Run 'newgrp docker' (or log out and back in) so you can run docker/k3d without sudo."
