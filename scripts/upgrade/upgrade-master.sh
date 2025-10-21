#!/bin/bash
set -e

FROM_VERSION="v1.31"
TARGET_VERSION="v1.32"
TARGET_FULL="1.32.9"   # Replace with the latest patch version for 1.32
PACKAGE_VERSION="1.32.9-*"  # Wildcard to get latest build of this version

echo "🚀 Upgrading Kubernetes Control Plane from ${FROM_VERSION} → ${TARGET_VERSION}..."

# -----------------------------
# STEP 1: Update repo to target version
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
# STEP 2: Upgrade kubeadm
# -----------------------------
echo "⬆️ Upgrading kubeadm..."
sudo apt-get install -y kubeadm=${PACKAGE_VERSION} --allow-downgrades --allow-change-held-packages
sudo apt-mark hold kubeadm

echo "✅ kubeadm upgraded successfully."
kubeadm version

# -----------------------------
# STEP 3: Review plan
# -----------------------------
echo "🧠 Checking upgrade plan..."
sudo kubeadm upgrade plan

# -----------------------------
# STEP 4: Apply upgrade
# -----------------------------
echo "🚀 Applying control plane upgrade..."
sudo kubeadm upgrade apply ${TARGET_FULL} -y

# -----------------------------
# STEP 5: Upgrade kubelet + kubectl
# -----------------------------
echo "📦 Upgrading kubelet and kubectl..."
sudo apt-get install -y kubelet=${PACKAGE_VERSION} kubectl=${PACKAGE_VERSION} --allow-downgrades --allow-change-held-packages
sudo apt-mark hold kubelet kubectl

sudo systemctl daemon-reload
sudo systemctl restart kubelet

echo "✅ Master node successfully upgraded to ${TARGET_FULL}!"
