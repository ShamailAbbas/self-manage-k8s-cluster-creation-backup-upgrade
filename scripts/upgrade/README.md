## ⚙️ OVERVIEW

Here’s the correct **high-level upgrade flow** for kubeadm clusters:

1. ✅ Upgrade `kubeadm` on **all nodes** (master + workers)
2. 🧠 Apply `kubeadm upgrade apply` on **master**
3. 🔁 Upgrade `kubelet` + `kubectl` on **master**
4. 🚀 Restart kubelet on **master**
5. 🔗 Drain each worker one-by-one
6. 🔁 Upgrade `kubelet` + `kubectl` on **each worker**
7. 🚀 Restart kubelet + uncordon each worker
8. 🧾 Verify cluster and node versions

---

## ⚠️ Prep: Pre-upgrade Backup

Make sure to take bakeup before upgrade

---

## 🧩 STEP-BY-STEP EXECUTION

### 🧠 On MASTER node:

```bash
bash upgrade-master.sh
```

### ⚙️ On each WORKER node:

Before SSHing in:

```bash
kubectl drain worker1 --ignore-daemonsets --delete-emptydir-data
```

Then SSH into the worker:

```bash
bash upgrade-worker.sh
```

Then uncordon:

```bash
kubectl uncordon worker1
```

Repeat for each worker.

---

## 🧾 Verification

After all upgrades:

```bash
kubectl get nodes
kubectl version --short
```

✅ All nodes should show **v1.32.x** for both control plane and kubelet.

---
