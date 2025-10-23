#!/bin/bash
set -e
echo "🚀 Starting etcd restore process..."

# Step 1: Stop kubelet and control plane
echo "🛑 Stopping kubelet and control plane components..."
sudo systemctl stop kubelet
sudo pkill -f kube-apiserver || true
sudo pkill -f kube-controller-manager || true
sudo pkill -f kube-scheduler || true
sudo pkill -f etcd || true

# Step 2: Backup current etcd data
echo "📦 Backing up existing etcd data..."
if [ -d /var/lib/etcd ]; then
  sudo mv /var/lib/etcd /var/lib/etcd-old-$(date +%F_%H-%M)
fi

# Step 3: Restore snapshot
export ETCDCTL_API=3
export ETCDCTL_CACERT="/etc/kubernetes/pki/etcd/ca.crt"
export ETCDCTL_CERT="/etc/kubernetes/pki/etcd/server.crt"
export ETCDCTL_KEY="/etc/kubernetes/pki/etcd/server.key"

SNAPSHOT_PATH="/opt/cluster-backups/<SNAPSHOT>"

echo "💾 Restoring snapshot from: $SNAPSHOT_PATH ..."
sudo etcdctl snapshot restore "$SNAPSHOT_PATH" \
  --data-dir="/var/lib/etcd" \
  --initial-cluster="$(hostname -s)=https://127.0.0.1:2380" \
  --initial-advertise-peer-urls="https://127.0.0.1:2380" \
  --name="$(hostname -s)" \
  --initial-cluster-token="etcd-cluster-1"

# Step 4: Fix ownership and permissions
echo "🔧 Fixing permissions..."
sudo chown -R root:root /var/lib/etcd
sudo chmod 700 /var/lib/etcd

# Step 5: Restart etcd via static manifest
echo "♻️ Restarting etcd pod..."
sudo mv /etc/kubernetes/manifests/etcd.yaml /tmp/etcd.yaml.bak
sleep 5
sudo mv /tmp/etcd.yaml.bak /etc/kubernetes/manifests/etcd.yaml

# Step 6: Start kubelet
echo "🚀 Starting kubelet..."
sudo systemctl start kubelet

# Step 7: Wait and verify
echo "⏳ Waiting for control plane to stabilize..."
sleep 60
kubectl get componentstatuses
kubectl get nodes
