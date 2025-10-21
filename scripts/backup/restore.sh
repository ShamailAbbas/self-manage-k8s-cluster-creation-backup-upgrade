#!/bin/bash
set -e
echo "🚀 Starting etcd restore process..."

# -----------------------------
# STEP 1: Stop kubelet and containerd
# -----------------------------
echo "🛑 Stopping kubelet and containerd..."
sudo systemctl stop kubelet
sudo systemctl stop containerd

# -----------------------------
# STEP 2: Backup current etcd data (safety measure)
# -----------------------------
echo "📦 Backing up existing etcd data..."
if [ -d /var/lib/etcd ]; then
  sudo mv /var/lib/etcd /var/lib/etcd-old-$(date +%F_%H-%M)
fi

# -----------------------------
# STEP 3: Restore snapshot
# -----------------------------
export ETCDCTL_API=3
export ETCDCTL_CACERT="/etc/kubernetes/pki/etcd/ca.crt"
export ETCDCTL_CERT="/etc/kubernetes/pki/etcd/server.crt"
export ETCDCTL_KEY="/etc/kubernetes/pki/etcd/server.key"

SNAPSHOT_PATH="/opt/cluster-backups/etcd-snapshot-YYYY-MM-DD_HH-MM.db"

echo "💾 Restoring snapshot from: $SNAPSHOT_PATH ..."
sudo etcdctl snapshot restore "$SNAPSHOT_PATH" \
  --data-dir /var/lib/etcd

# -----------------------------
# STEP 4: Fix ownership and permissions
# -----------------------------
echo "🔧 Fixing permissions..."
sudo chown -R root:root /var/lib/etcd
sudo chmod 700 /var/lib/etcd

# -----------------------------
# STEP 5: Restart containerd
# -----------------------------
echo "🔁 Starting containerd..."
sudo systemctl start containerd

# -----------------------------
# STEP 6: Restart etcd pod (via static manifest reload)
# -----------------------------
echo "♻️ Restarting etcd pod..."
sudo mv /etc/kubernetes/manifests /etc/kubernetes/manifests.bak
sleep 10
sudo mv /etc/kubernetes/manifests.bak /etc/kubernetes/manifests

# -----------------------------
# STEP 7: Start kubelet
# -----------------------------
echo "🚀 Starting kubelet..."
sudo systemctl start kubelet

# -----------------------------
# STEP 8: Verify restore
# -----------------------------
echo "✅ Checking cluster status..."
kubectl get nodes
kubectl get pods -A
