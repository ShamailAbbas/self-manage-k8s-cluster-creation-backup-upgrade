#!/bin/bash
set -e

echo "🚀 Starting Kubernetes v1.30 installation..."

# -----------------------------
# STEP 1: System Preparation
# -----------------------------
echo "📦 Updating system..."
sudo apt update && sudo apt upgrade -y

echo "🚫 Disabling swap..."
sudo swapoff -a
sudo sed -i '/ swap / s/^/#/' /etc/fstab

echo "🧩 Enabling kernel modules..."
sudo modprobe overlay
sudo modprobe br_netfilter

echo "⚙️ Applying sysctl params..."
cat <<EOF | sudo tee /etc/sysctl.d/kubernetes.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sudo sysctl --system





# -----------------------------
# STEP 2: Install containerd
# -----------------------------
echo "🐋 Installing containerd runtime..."
sudo apt install -y containerd

sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml > /dev/null
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

sudo systemctl restart containerd
sudo systemctl enable containerd


# -----------------------------
# STEP 3: Install kubeadm, kubelet, kubectl (v1.30)
# -----------------------------
echo "📥 Installing Kubernetes v1.30 components..."
sudo apt-get install -y apt-transport-https ca-certificates curl gpg

sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | \
  sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

cat <<EOF | sudo tee /etc/apt/sources.list.d/kubernetes.list
deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb /
EOF

sudo apt-get update -o Acquire::AllowInsecureRepositories=true
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl


# -----------------------------
# STEP 4: Initialize Control Plane (if user chooses master)
# -----------------------------
echo "🧠 Initializing control plane..."
sudo kubeadm init --kubernetes-version=$(kubeadm version -o short) \
  --pod-network-cidr=10.244.0.0/16

echo "🧩 Setting up kubeconfig for current user..."
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

echo "🌐 Installing Flannel CNI..."
kubectl apply -f https://raw.githubusercontent.com/flannel-io/flannel/master/Documentation/kube-flannel.yml

echo "✅ Control plane setup complete!"
echo "👉 To add workers, run this command on each worker node:"
kubeadm token create --print-join-command


