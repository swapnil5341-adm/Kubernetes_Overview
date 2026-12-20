# Kubernetes Administration Cheatsheet

## 1. Node Administration

```bash
kubectl get nodes -o wide

kubectl describe node <node-name>

kubectl cordon <node-name>

kubectl drain <node-name> --ignore-daemonsets

kubectl uncordon <node-name>
```

Before draining, review PDBs, local data, DaemonSets, and available replacement capacity.

## 2. RBAC

Check permissions:

```bash
kubectl auth can-i get pods
kubectl auth can-i create deployments -n production
kubectl auth can-i --list -n production
```

Test as a user:

```bash
kubectl auth can-i get pods \
  --as=<username> \
  -n production
```

List RBAC objects:

```bash
kubectl get roles -A
kubectl get rolebindings -A
kubectl get clusterroles
kubectl get clusterrolebindings
```

## 3. ServiceAccounts

```bash
kubectl get serviceaccounts -A
kubectl describe serviceaccount <name> -n <namespace>
```

## 4. Pod Security

```bash
kubectl get namespaces --show-labels
kubectl get pods -A -o yaml
```

Pod Security Admission labels commonly use:

```yaml
pod-security.kubernetes.io/enforce: restricted
pod-security.kubernetes.io/audit: restricted
pod-security.kubernetes.io/warn: restricted
```

Apply these labels deliberately after checking workload compatibility.

## 5. Certificates – kubeadm Clusters

Check certificate expiry:

```bash
sudo kubeadm certs check-expiration
```

Renew certificates where appropriate:

```bash
sudo kubeadm certs renew all
```

Inspect a certificate:

```bash
openssl x509 -in certificate.crt -noout -dates
```

These kubeadm commands apply to kubeadm-managed certificates. External CA and managed control-plane environments require their own procedures.

## 6. etcd Backup – kubeadm Example

```bash
sudo ETCDCTL_API=3 etcdctl snapshot save /backup/etcd.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key
```

Check snapshot status using a compatible etcdutl version:

```bash
sudo etcdutl snapshot status /backup/etcd.db -w table
```

Paths and certificate choices depend on the cluster setup.

## 7. kubelet Administration

On systemd-based Linux nodes:

```bash
sudo systemctl status kubelet
sudo systemctl restart kubelet
sudo systemctl enable kubelet
sudo journalctl -u kubelet -f
```

## 8. Container Runtime Administration

For containerd:

```bash
sudo systemctl status containerd
sudo systemctl restart containerd
sudo journalctl -u containerd -f
```

Use `crictl` where installed and configured:

```bash
sudo crictl info
sudo crictl ps -a
sudo crictl pods
sudo crictl images
```

## 9. Cluster Upgrade – kubeadm

Before upgrading:

```bash
kubectl get nodes
kubectl get pods -A
kubectl get events -A
sudo kubeadm certs check-expiration
```

Follow the supported kubeadm upgrade plan for the target version.

Do not skip supported minor-version upgrade steps.

## 10. Resource Quotas and LimitRanges

```bash
kubectl get resourcequota -A
kubectl describe resourcequota <quota-name>

kubectl get limitrange -A
kubectl describe limitrange <limit-range-name>
```

## 11. HPA

```bash
kubectl get hpa -A
kubectl describe hpa <hpa-name>
kubectl autoscale deployment nginx \
  --cpu-percent=70 \
  --min=2 \
  --max=10
```

## 12. Helm

```bash
helm list -A
helm repo list
helm search repo nginx

helm install my-app ./chart
helm upgrade my-app ./chart
helm history my-app
helm rollback my-app 1
helm uninstall my-app

helm lint ./chart
helm template my-app ./chart
```

## 13. GitOps / Argo CD

If Argo CD CLI is installed:

```bash
argocd app list
argocd app get <app-name>
argocd app sync <app-name>
argocd app history <app-name>
```

Use synchronization commands according to your deployment policy and permissions.

## 14. API Server Health

For clusters where the endpoint is accessible and authenticated:

```bash
kubectl get --raw='/livez?verbose'
kubectl get --raw='/readyz?verbose'
```

These endpoints help check API server health and readiness.

## 15. Production Safety Checklist

Before making a change:

- [ ] Confirm current Kubernetes context.
- [ ] Confirm namespace.
- [ ] Check resource dependencies.
- [ ] Review YAML differences.
- [ ] Check application replicas and capacity.
- [ ] Verify backup status for stateful workloads.
- [ ] Review PDB and disruption impact.
- [ ] Use least-privilege credentials.
- [ ] Monitor the rollout.
- [ ] Verify application health afterward.

## 16. Important Linux Commands for Kubernetes Nodes

```bash
# Memory
free -h

# Disk
df -h

# CPU and load
uptime
top

# Disk I/O
iostat -xz 1

# Network listeners
sudo ss -tulpn

# Kernel and service logs
dmesg -T
journalctl -xe
```

## Final Reminder

Kubernetes administration commands can affect workloads across an entire cluster. Always verify the context and target before running destructive operations such as `delete`, `drain`, `uncordon`, certificate renewal, or cluster recovery commands.