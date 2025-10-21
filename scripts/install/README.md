## ⚙️ Prerequisites (on all nodes)

**Applies to master + workers**

```bash
# 1. Update system
sudo apt update && sudo apt upgrade -y

# 2. Disable swap (required by kubeadm)
sudo swapoff -a
sudo sed -i '/ swap / s/^/#/' /etc/fstab

# 3. Load kernel modules
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

sudo modprobe overlay
sudo modprobe br_netfilter

# 4. Set required sysctl params
cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

sudo sysctl --system

# 5. Install container runtime (containerd is most common)
sudo apt install -y containerd

# Configure containerd
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml > /dev/null

# Use systemd as cgroup driver (recommended)
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

# Restart
sudo systemctl restart containerd
sudo systemctl enable containerd

# 6. Install Kubernetes tools (same version everywhere)
sudo apt install -y apt-transport-https ca-certificates curl gpg

sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.27/deb/Release.key | \
sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.27/deb/ /" | \
sudo tee /etc/apt/sources.list.d/kubernetes.list

sudo apt update
sudo apt install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl
```

✅ Up to this point — **run on all nodes** (master + workers).

---

## 🧠 On Master Node Only

```bash
# 1. Initialize the cluster (use your network CIDR, e.g. for flannel: 10.244.0.0/16)
sudo kubeadm init --pod-network-cidr=10.244.0.0/16
```

When it finishes, it’ll output a **join command** like this:

```
kubeadm join <MASTER_IP>:6443 --token abcdef.0123456789abcdef \
    --discovery-token-ca-cert-hash sha256:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

👉 Copy this command — you’ll run it on all **worker nodes**.

---

### 2. Set up kubeconfig (so kubectl works)

```bash
mkdir -p $HOME/.kube
sudo cp /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
```

---

### 3. Install a Pod Network (CNI plugin)

For example, with **Flannel**:

```bash
kubectl apply -f https://raw.githubusercontent.com/flannel-io/flannel/master/Documentation/kube-flannel.yml
```

Or with **Calico** (recommended for production):

```bash
kubectl apply -f https://docs.projectcalico.org/manifests/calico.yaml
```

Check nodes:

```bash
kubectl get nodes
kubectl get pods -A
```

Once the network pods are ready, your master is operational.

---

## ⚙️ On Each Worker Node

Use the `kubeadm join` command you got from the master’s output:

```bash
sudo kubeadm join <MASTER_IP>:6443 --token <token> \
    --discovery-token-ca-cert-hash sha256:<hash>
```

Example:

```bash
sudo kubeadm join 10.0.0.10:6443 --token abcdef.0123456789abcdef \
    --discovery-token-ca-cert-hash sha256:7a2ff59...
```

---

## ✅ Back on Master: Verify Cluster

```bash
kubectl get nodes
```

You should see:

```
NAME      STATUS   ROLES           AGE   VERSION
master    Ready    control-plane   5m    v1.27.0
worker1   Ready    <none>          1m    v1.27.0
worker2   Ready    <none>          1m    v1.27.0
```

---

## 🧩 Summary

| Step                     | Node Type       | Description            |
| ------------------------ | --------------- | ---------------------- |
| System prep + kube tools | Master + Worker | Common setup           |
| `kubeadm init`           | Master          | Initialize cluster     |
| Copy kubeconfig          | Master          | Allow `kubectl` access |
| Install CNI              | Master          | Enable pod networking  |
| `kubeadm join ...`       | Worker          | Join cluster           |
| Verify                   | Master          | Check nodes and pods   |

---
