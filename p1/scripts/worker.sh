#!/bin/bash
set -e

apt-get update
apt-get install -y curl openssh-server

# Detect the private network interface (e.g. enp0s8 on ubuntu/jammy64)
IFACE=$(ip -o -4 addr show | awk '/192.168.56.111/ {print $2}')

# Install K3s in agent (worker) mode
curl -sfL https://get.k3s.io | \
  K3S_URL="https://192.168.56.110:6443" \
  K3S_TOKEN="$(cat /vagrant/node-token)" \
  INSTALL_K3S_EXEC="agent --node-ip=192.168.56.111 --flannel-iface=${IFACE}" sh -
