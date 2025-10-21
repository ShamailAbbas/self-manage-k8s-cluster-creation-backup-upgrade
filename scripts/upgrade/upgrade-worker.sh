#!/bin/bash
set -e

FROM_VERSION="v1.31"
TARGET_VERSION="v1.32"
TARGET_FULL="1.32.9"   # Replace with the latest patch version for 1.32
PACKAGE_VERSION="1.32.9-*"  # Wildcard to get latest build of this version

# -----------------------------
# STEP 1: Drain node (do this from master before SSH)
# -----------------------------
# kubectl drain <worker-node-name> --ignore-daemonsets --delete-emptydir-data

# -----------------------------
# STEP 2: Update repo
# -----------------------------
echo "📦 Updating repo to ${TARGET_VERSION}..."
sudo apt-get update -y
sudo apt-get install -y apt-transport-https ca-certificates curl gpg

sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/${TARGET_VERSION}/deb/Release.key | \
  sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

cat <<EOF | sudo tee /etc/apt/sources.list.d/kubernetes.list
deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${TARGET_VERSION}/deb/ /
EOF

sudo apt-get update

# -----------------------------
# STEP 3: Upgrade kubeadm
# -----------------------------

echo "⬆️ Upgrading kubeadm..."
sudo apt-get install -y kubeadm=${PACKAGE_VERSION} --allow-downgrades --allow-change-held-packages
sudo apt-mark hold kubeadm

echo "✅ kubeadm upgraded successfully."
kubeadm version

# -----------------------------
# STEP 4: Apply node upgrade
# -----------------------------
sudo kubeadm upgrade node

# -----------------------------
# STEP 5: Upgrade kubelet + kubectl
# -----------------------------
echo "📦 Upgrading kubelet and kubectl..."
sudo apt-get install -y kubelet=${PACKAGE_VERSION} kubectl=${PACKAGE_VERSION} --allow-downgrades --allow-change-held-packages
sudo apt-mark hold kubelet kubectl

sudo systemctl daemon-reload
sudo systemctl restart kubelet

echo "✅ Worker node upgraded successfully to ${TARGET_FULL}! please uncorden the node"

# -----------------------------
# STEP 6: Uncordon node (run from master)
# -----------------------------
# kubectl uncordon <worker-node-name>
