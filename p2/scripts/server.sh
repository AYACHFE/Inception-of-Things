#!/bin/bash
set -e

# Add 1G swap so the VM doesn't thrash/OOM while pulling images and running pods
if [ ! -f /swapfile ]; then
  fallocate -l 1G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

if ! command -v curl >/dev/null 2>&1 || ! command -v sshd >/dev/null 2>&1; then
  apt-get update
  apt-get install -y curl openssh-server
fi

# Detect the private network interface (e.g. enp0s8 on ubuntu/jammy64)
IFACE=$(ip -o -4 addr show | awk '/192.168.56.110/ {print $2}')

# Install K3s in server mode
curl -sfL https://get.k3s.io | K3S_KUBECONFIG_MODE="644" \
  INSTALL_K3S_EXEC="server --node-ip=192.168.56.110 --flannel-iface=${IFACE}" sh -

# Wait for the K3s node to become Ready before applying manifests
until k3s kubectl get nodes 2>/dev/null | grep -q " Ready"; do
  sleep 2
done

# Deploy the 3 web applications and the Ingress
k3s kubectl apply -f /vagrant/confs/

# Add 'k' alias for convenience during evaluation
grep -qxF "alias k='kubectl'" /home/vagrant/.bashrc || echo "alias k='kubectl'" >> /home/vagrant/.bashrc
