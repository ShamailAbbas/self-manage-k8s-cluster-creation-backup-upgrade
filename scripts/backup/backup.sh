#!/bin/bash
set -e
echo "🚀 Starting etcd backup process..."
# -----------------------------
# STEP 2: Prepare backup directory
# -----------------------------
sudo mkdir -p /opt/cluster-backups

# -----------------------------
# STEP 3: Set etcdctl environment variables
# -----------------------------
export ETCDCTL_API=3
export ETCDCTL_CACERT="/etc/kubernetes/pki/etcd/ca.crt"
export ETCDCTL_CERT="/etc/kubernetes/pki/etcd/server.crt"
export ETCDCTL_KEY="/etc/kubernetes/pki/etcd/server.key"

# -----------------------------
# STEP 4: Take snapshot
# -----------------------------
SNAPSHOT_FILE="/opt/cluster-backups/etcd-snapshot-$(date +%F_%H-%M).db"

echo "💾 Taking etcd snapshot to $SNAPSHOT_FILE..."
sudo etcdctl snapshot save "$SNAPSHOT_FILE" \
  --cacert="$ETCDCTL_CACERT" \
  --cert="$ETCDCTL_CERT" \
  --key="$ETCDCTL_KEY"

# -----------------------------
# STEP 5: Verify snapshot
# -----------------------------
echo "🔍 Verifying snapshot..."
sudo etcdctl snapshot status "$SNAPSHOT_FILE"
echo "✅ Backup completed successfully!"
