#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFS_DIR="${SCRIPT_DIR}/../confs"
CLUSTER_NAME="iot"

for cmd in docker kubectl k3d; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: '$cmd' is not installed. Run '${SCRIPT_DIR}/install.sh' first." >&2
    exit 1
  fi
done

if ! docker info >/dev/null 2>&1; then
  echo "Error: Cannot connect to the Docker daemon. Run 'newgrp docker' (or re-login) and try again." >&2
  exit 1
fi

# 1. Create K3d cluster exposing 8080 (Argo CD UI) and 8888 (wil-playground app)
if ! k3d cluster list | awk 'NR>1 {print $1}' | grep -qx "${CLUSTER_NAME}"; then
  echo "==> Creating K3d cluster '${CLUSTER_NAME}'..."
  k3d cluster create "${CLUSTER_NAME}" \
    -p "8080:30080@loadbalancer" \
    -p "8888:30888@loadbalancer" \
    --agents 1
else
  echo "==> K3d cluster '${CLUSTER_NAME}' already exists."
  k3d kubeconfig merge "${CLUSTER_NAME}" --kubeconfig-switch-context >/dev/null
fi

echo "==> Waiting for cluster nodes to be Ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=120s

# 2. Create namespaces
echo "==> Creating 'argocd' and 'dev' namespaces..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace dev --dry-run=client -o yaml | kubectl apply -f -

# 3. Install Argo CD
echo "==> Installing Argo CD in namespace 'argocd'..."
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Run Argo CD server over HTTP (no TLS redirect) on NodePort 30080 -> localhost:8080
# and poll Git every 15s instead of 3m so updates show up quickly during evaluation.
echo "==> Configuring Argo CD HTTP exposure and fast Git polling..."
kubectl -n argocd patch configmap argocd-cmd-params-cm --type merge \
  -p '{"data":{"server.insecure":"true"}}'
kubectl -n argocd patch configmap argocd-cm --type merge \
  -p '{"data":{"timeout.reconciliation":"15s"}}'
kubectl -n argocd patch svc argocd-server \
  -p '{"spec":{"type":"NodePort","ports":[{"port":80,"targetPort":8080,"nodePort":30080}]}}'

kubectl -n argocd rollout restart deployment argocd-server
kubectl -n argocd rollout restart statefulset argocd-application-controller

echo "==> Waiting for Argo CD pods to become Ready (this takes ~1-2 minutes on first pull)..."
kubectl wait --for=condition=available deployment --all -n argocd --timeout=300s
kubectl rollout status statefulset/argocd-application-controller -n argocd --timeout=300s

# 4. Register the Argo CD Application (syncs wil-playground into 'dev' from GitHub)
echo "==> Applying Argo CD Application manifest..."
kubectl apply -f "${CONFS_DIR}/application.yaml"

# 5. Fetch initial Argo CD admin password
echo "==> Waiting for Argo CD initial admin secret..."
until kubectl -n argocd get secret argocd-initial-admin-secret >/dev/null 2>&1; do
  sleep 2
done
ARGOCD_PASSWORD="$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"

echo ""
echo "============================================================"
echo " Part 3 setup complete!"
echo "------------------------------------------------------------"
echo " Argo CD UI : http://localhost:8080"
echo " Username   : admin"
echo " Password   : ${ARGOCD_PASSWORD}"
echo "------------------------------------------------------------"
echo " App URL    : http://localhost:8888"
echo " Check pods : kubectl get pods -n dev"
echo "============================================================"
