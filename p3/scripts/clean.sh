#!/bin/bash
set -euo pipefail

CLUSTER_NAME="iot"

if k3d cluster list | awk 'NR>1 {print $1}' | grep -qx "${CLUSTER_NAME}"; then
  echo "==> Deleting K3d cluster '${CLUSTER_NAME}'..."
  k3d cluster delete "${CLUSTER_NAME}"
  echo "==> Cluster '${CLUSTER_NAME}' deleted."
else
  echo "==> K3d cluster '${CLUSTER_NAME}' does not exist."
fi
