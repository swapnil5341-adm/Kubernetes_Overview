# Module 24 – Kubernetes Cluster Administration

## 1. Learning Objectives

By the end of this module, you should understand how to:

- Administer a Kubernetes cluster.
- Understand control-plane and worker-node administration.
- Perform Kubernetes version upgrades.
- Safely maintain worker nodes.
- Use cordon, drain and uncordon.
- Inspect and renew Kubernetes certificates.
- Understand kubeconfig files and contexts.
- Manage cluster access.
- Back up and restore etcd.
- Troubleshoot cluster administration issues.
- Perform basic cluster health checks.

---

## 2. Kubernetes Cluster Architecture

Before administering a cluster, understand its components.

```text
                 Kubernetes Cluster
                         |
             +-----------+-----------+
             |                       |
        Control Plane             Worker Nodes
             |                       |
      +------+-------+          +----+-------+
      |      |       |          |            |
   API     etcd  Scheduler   kubelet     kubelet
  Server           |
      |       Controller      Container Runtime
      |       Manager              |
      |                            |
      +----------------------------+
                 Pods
```

### Control Plane Components

| Component | Responsibility |
|---|---|
| kube-apiserver | Exposes the Kubernetes API |
| etcd | Stores cluster state |
| kube-scheduler | Assigns Pods to nodes |
| kube-controller-manager | Runs control loops |
| cloud-controller-manager | Integrates with cloud providers when used |

### Worker Node Components

| Component | Responsibility |
|---|---|
| kubelet | Manages Pods on the node |
| Container runtime | Runs containers |
| kube-proxy | Implements Service networking rules when deployed |
| CNI plugin | Provides Pod networking |

Note: Some clusters use alternative Service dataplanes and do not run kube-proxy.

---

## 3. Cluster Administration Fundamentals

Cluster administration includes:

1. Cluster installation and configuration.
2. Version upgrades.
3. Node maintenance.
4. Certificate management.
5. Backup and disaster recovery.
6. Access management.
7. Resource and capacity monitoring.
8. Cluster security.
9. Troubleshooting.

Administrative commands often require cluster-admin privileges or root access on the node.

Use the principle of least privilege in production environments.

---

## 4. Cluster Health Checks

Before performing any administrative operation, check cluster health.

### Check cluster information

```bash
kubectl cluster-info
```

### Check nodes

```bash
kubectl get nodes -o wide
```

### Check all Pods

```bash
kubectl get pods -A
```

### Check control-plane components

```bash
kubectl get pods -n kube-system
```

### Check events

```bash
kubectl get events -A \
  --sort-by=.metadata.creationTimestamp
```

### Check API resources

```bash
kubectl api-resources
```

### Check component health

```bash
kubectl get --raw='/readyz?verbose'
```

The API Server readiness endpoint reports checks for the API Server itself and its dependencies. It is not a complete health check for every cluster component.

---

## 5. Node Administration

A Kubernetes cluster may contain multiple worker nodes.

Administrators need to maintain nodes without unnecessarily disrupting running workloads.

Common operations:

- Cordon
- Drain
- Uncordon
- Node inspection
- Node replacement

### What Is Cordon?

Cordon marks a node as unschedulable.

New Pods will not normally be scheduled on that node, but existing Pods continue running.

Command:

```bash
kubectl cordon NODE_NAME
```

Check:

```bash
kubectl get nodes
```

You should see:

```text
NAME          STATUS
worker-01     Ready,SchedulingDisabled
```

### What Is Drain?

Drain prepares a node for maintenance by evicting eligible Pods managed by Kubernetes workloads.

Command:

```bash
kubectl drain NODE_NAME \
  --ignore-daemonsets
```

Important:

- DaemonSet Pods are not removed by normal drain.
- Pods managed directly rather than by a controller may block draining.
- PodDisruptionBudgets can prevent voluntary disruptions.
- Pods using local ephemeral storage may require an explicit decision about `--delete-emptydir-data`.
- Stateful workloads need special care.

Example:

```bash
kubectl drain NODE_NAME \
  --ignore-daemonsets \
  --delete-emptydir-data
```

Use `--delete-emptydir-data` only after confirming that the data stored in `emptyDir` can be discarded.

### What Is Uncordon?

After maintenance, make the node schedulable again.

```bash
kubectl uncordon NODE_NAME
```

### Cordon vs Drain vs Uncordon

| Command | Purpose |
|---|---|
| cordon | Prevent new scheduling |
| drain | Evict eligible workloads for maintenance |
| uncordon | Allow new scheduling |

### Practical Node Maintenance Workflow

```text
Node Maintenance Required
          |
          v
      Check Node
          |
          v
       Cordon
          |
          v
        Drain
          |
          v
   Perform Maintenance
          |
          v
      Verify Node
          |
          v
       Uncordon
          |
          v
  Verify Workloads
```

Commands:

```bash
kubectl get nodes

kubectl cordon worker-01

kubectl drain worker-01 \
  --ignore-daemonsets

# Perform OS maintenance, patching or other work.

kubectl get nodes

kubectl uncordon worker-01

kubectl get pods -A -o wide
```

Do not drain a production node until you have checked available capacity, PodDisruptionBudgets, replica placement and workload availability.

---

## 6. Kubernetes Cluster Upgrade

Kubernetes clusters require periodic upgrades for security fixes, bug fixes and new features.

In kubeadm-managed clusters, upgrade planning is important because the control plane and worker nodes must remain within supported version-skew rules.

### Upgrade Strategy

```text
Current Kubernetes Version
           |
           v
 Check Upgrade Compatibility
           |
           v
    Backup etcd
           |
           v
 Upgrade Control Plane
           |
           v
 Upgrade Worker Nodes
           |
           v
 Verify Cluster Health
```

### Important Upgrade Rules

- Read the release notes for the target version.
- Check Kubernetes version-skew policy.
- Upgrade one minor version at a time when following kubeadm upgrade guidance.
- Upgrade kubeadm before applying the control-plane upgrade.
- Upgrade kubelet and kubectl according to the supported sequence.
- Check CNI and CSI compatibility.
- Back up etcd before upgrading.
- Validate workloads after every stage.

### Step 1: Check Current Version

```bash
kubectl version

kubeadm version

kubelet --version
```

### Step 2: Check Node Versions

```bash
kubectl get nodes
```

### Step 3: Check Available Upgrade Information

On a kubeadm control-plane node:

```bash
sudo kubeadm upgrade plan
```

The command helps identify supported upgrade paths and available versions, subject to the configured package repositories and cluster state.

### Step 4: Upgrade kubeadm

Install the target kubeadm version using your operating system's package manager.

For RPM-based systems, package names and repository configuration depend on the supported Kubernetes package repository.

Verify:

```bash
kubeadm version
```

### Step 5: Apply Control-Plane Upgrade

```bash
sudo kubeadm upgrade apply vX.Y.Z
```

Replace `vX.Y.Z` with the exact version selected after compatibility checks.

### Step 6: Upgrade kubelet and kubectl

Install compatible versions of kubelet and kubectl, then restart kubelet:

```bash
sudo systemctl daemon-reload

sudo systemctl restart kubelet
```

### Step 7: Upgrade Worker Nodes

For each worker node:

1. Drain the worker.
2. Upgrade kubeadm if required by the selected upgrade procedure.
3. Run the appropriate node upgrade command.
4. Upgrade kubelet and kubectl as applicable.
5. Restart kubelet.
6. Verify the node.
7. Uncordon the node.

Example:

```bash
sudo kubeadm upgrade node
```

This command is used in the worker-node upgrade workflow after the appropriate package upgrade and control-plane upgrade steps.

### Step 8: Verify

```bash
kubectl get nodes

kubectl get pods -A

kubectl version
```

**Important:** Do not copy upgrade commands blindly between Ubuntu and Amazon Linux. Package repositories, supported package versions and service configuration differ.

---

## 7. Kubernetes Certificates

Kubernetes uses TLS certificates to secure communication between cluster components.

Certificates are used for communication involving:

- API Server
- kubelet
- etcd
- Controller Manager
- Scheduler
- Administrative clients

### Why Are Certificates Important?

Certificates establish identity and secure communication.

Expired or invalid certificates can cause:

- kubectl authentication failures.
- API Server communication failures.
- kubelet connection problems.
- etcd communication problems.
- Control-plane component failures.

### Check Certificate Expiration with kubeadm

On a kubeadm control-plane node:

```bash
sudo kubeadm certs check-expiration
```

Example output fields include:

```text
CERTIFICATE              EXPIRES
apiserver                ...
apiserver-kubelet-client ...
front-proxy-client       ...
```

### Certificate Renewal

For kubeadm-managed certificates:

```bash
sudo kubeadm certs renew all
```

Important:

- Back up certificate and configuration files first.
- Understand which components need restarting.
- Renew certificates according to the cluster's certificate management model.
- External CA-managed certificates may require a different process.
- Do not assume all clusters use kubeadm-managed certificates.

### Inspect Certificates Manually

Example:

```bash
sudo openssl x509 \
  -in /etc/kubernetes/pki/apiserver.crt \
  -noout -dates
```

Check certificate subject:

```bash
sudo openssl x509 \
  -in /etc/kubernetes/pki/apiserver.crt \
  -noout -subject
```

---

## 8. Kubeconfig Management

A kubeconfig file contains information needed by kubectl to connect to a Kubernetes cluster.

It typically includes:

- Clusters
- Users
- Contexts
- Current context
- Authentication information

Default location:

```text
~/.kube/config
```

### View Current Context

```bash
kubectl config current-context
```

### View All Contexts

```bash
kubectl config get-contexts
```

### View Configuration

```bash
kubectl config view
```

### Switch Context

```bash
kubectl config use-context CONTEXT_NAME
```

### Set Namespace for Current Context

```bash
kubectl config set-context \
  --current \
  --namespace=default
```

### Set Kubeconfig Path

```bash
export KUBECONFIG=/path/to/config
```

### Merge Multiple Kubeconfig Files

```bash
export KUBECONFIG=~/.kube/config:~/cluster-2-config

kubectl config view --merge --flatten
```

Save a merged configuration securely if required.

### Important Security Practices

- Do not commit kubeconfig files to Git.
- Restrict file permissions.
- Avoid sharing cluster-admin credentials.
- Use separate user identities.
- Prefer short-lived credentials when supported.
- Protect client private keys and tokens.

---

## 9. etcd Administration

etcd is a distributed key-value store that stores Kubernetes cluster state.

It stores information such as:

- Pods
- Deployments
- Services
- ConfigMaps
- Secrets
- Namespaces
- Other Kubernetes API objects

etcd is critical to Kubernetes control-plane operation.

### Why Back Up etcd?

If etcd data is lost or corrupted, the Kubernetes control plane may lose access to cluster state.

Backups are essential for disaster recovery.

### Check etcd

For kubeadm clusters, etcd is commonly deployed as a static Pod.

Check:

```bash
kubectl get pods -n kube-system
```

Find the etcd Pod:

```bash
kubectl get pods -n kube-system \
  -l component=etcd
```

### etcdctl

`etcdctl` is the command-line client for interacting with etcd.

For kubeadm clusters, the etcd endpoint and TLS files are commonly available under:

```text
/etc/kubernetes/pki/etcd/
```

Typical paths:

```text
/etc/kubernetes/pki/etcd/ca.crt
/etc/kubernetes/pki/etcd/healthcheck-client.crt
/etc/kubernetes/pki/etcd/healthcheck-client.key
```

Actual certificate paths and permissions must be checked on the cluster.

### Check etcd Health

Example for a kubeadm local etcd endpoint:

```bash
sudo ETCDCTL_API=3 etcdctl \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/healthcheck-client.crt \
  --key=/etc/kubernetes/pki/etcd/healthcheck-client.key \
  endpoint health
```

### etcd Snapshot Backup

```bash
sudo ETCDCTL_API=3 etcdctl \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/healthcheck-client.crt \
  --key=/etc/kubernetes/pki/etcd/healthcheck-client.key \
  snapshot save /backup/etcd-snapshot.db
```

Check snapshot status:

```bash
sudo ETCDCTL_API=3 etcdutl \
  snapshot status /backup/etcd-snapshot.db \
  --write-out=table
```

`etcdutl` is the preferred utility for snapshot status and restore operations in current etcd v3 workflows.

### Backup Best Practices

- Back up etcd regularly.
- Store backups outside the control-plane node.
- Encrypt backup files.
- Restrict access to backups.
- Test restoration in a separate environment.
- Document recovery procedures.
- Back up encryption configuration and relevant certificates separately.

---

## 10. etcd Restore

Restoring etcd is a disaster-recovery operation.

It can replace the existing cluster state and should never be performed casually.

### Important Considerations

- Confirm that the backup is valid.
- Stop or isolate the relevant etcd members before restoring.
- Follow the recovery procedure for your etcd topology.
- Ensure the cluster's static Pod configuration uses the restored data directory.
- Understand how the etcd version and Kubernetes version affect recovery.
- Keep the original data directory as a recovery fallback when appropriate.

Example snapshot restore:

```bash
sudo ETCDCTL_API=3 etcdutl snapshot restore \
  /backup/etcd-snapshot.db \
  --data-dir=/var/lib/etcd-restored
```

This example creates a restored data directory. It does not by itself complete recovery of a running kubeadm cluster.

You must also follow the appropriate etcd member configuration and control-plane recovery procedure.

For multi-member clusters, member names, peer URLs, cluster membership and snapshot restoration must be handled correctly. Do not apply a single-member example to a multi-member production cluster.

---

## 11. Node Maintenance in Production

Before performing node maintenance:

1. Identify workloads running on the node.
2. Check available capacity on other nodes.
3. Check PodDisruptionBudgets.
4. Check local storage and stateful workloads.
5. Cordon the node.
6. Drain eligible Pods.
7. Perform maintenance.
8. Verify node health.
9. Uncordon the node.
10. Confirm workloads are healthy.

### Useful Commands

```bash
kubectl get pods -A -o wide

kubectl get pdb -A

kubectl cordon NODE_NAME

kubectl drain NODE_NAME --ignore-daemonsets

kubectl uncordon NODE_NAME
```

### Check PodDisruptionBudgets

```bash
kubectl get pdb -A
```

PDBs protect workloads from excessive voluntary disruptions. They do not prevent all possible failures, and they do not guarantee that every drain will succeed.

---

## 12. Kubernetes Cluster Security Administration

Cluster administrators must protect the control plane and node infrastructure.

Important practices:

- Restrict API Server access.
- Use RBAC for access control.
- Protect kubeconfig files.
- Rotate credentials when required.
- Configure encryption at rest for Secrets.
- Restrict etcd access.
- Apply network policies.
- Keep nodes patched.
- Restrict SSH access to nodes.
- Monitor audit logs.
- Protect backups.

Never expose etcd or the Kubernetes API Server directly to untrusted networks.

---

## 13. Practical Labs

### Lab 1 – Cordon, Drain and Uncordon

Check nodes:

```bash
kubectl get nodes
```

Choose a worker node:

```bash
kubectl cordon NODE_NAME
kubectl describe node NODE_NAME
```

Drain:

```bash
kubectl drain NODE_NAME \
  --ignore-daemonsets
```

Perform a simulated maintenance activity.

Restore scheduling:

```bash
kubectl uncordon NODE_NAME
kubectl get nodes
```

Verify workloads:

```bash
kubectl get pods -A -o wide
```

### Lab 2 – Inspect Certificates

On a kubeadm control-plane node:

```bash
sudo kubeadm certs check-expiration
```

Inspect the API Server certificate:

```bash
sudo openssl x509 \
  -in /etc/kubernetes/pki/apiserver.crt \
  -noout -dates
```

Record the certificate expiration information.

Do not renew certificates in a production environment just for practice.

### Lab 3 – Manage Kubeconfig Contexts

```bash
kubectl config get-contexts

kubectl config current-context

kubectl config view
```

Create a context that uses a different namespace:

```bash
kubectl config set-context \
  --current \
  --namespace=kube-system
```

Verify:

```bash
kubectl config view --minify
```

Restore the previous namespace setting when finished.

### Lab 4 – etcd Backup

On a kubeadm control-plane node, check etcd health and create a snapshot using the appropriate endpoint and TLS paths.

```bash
sudo mkdir -p /backup

sudo ETCDCTL_API=3 etcdctl \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/healthcheck-client.crt \
  --key=/etc/kubernetes/pki/etcd/healthcheck-client.key \
  snapshot save /backup/etcd-snapshot.db
```

Check:

```bash
sudo ETCDCTL_API=3 etcdutl \
  snapshot status /backup/etcd-snapshot.db \
  --write-out=table
```

Copy the snapshot to secure external storage after verifying it.

Do not restore this snapshot into your working cluster during this basic lab.

---

## 14. Troubleshooting Cluster Administration

### Problem 1: Node Does Not Become Ready After Maintenance

Check:

```bash
kubectl get nodes
kubectl describe node NODE_NAME
```

On the node:

```bash
sudo systemctl status kubelet
sudo journalctl -u kubelet -n 100 --no-pager
sudo systemctl status containerd
```

Investigate networking, runtime health and resource pressure.

### Problem 2: Drain Fails

Check:

```bash
kubectl get pods -A -o wide
kubectl get pdb -A
kubectl describe pod POD_NAME -n NAMESPACE
```

Investigate:

- PodDisruptionBudget.
- Standalone Pods.
- DaemonSet Pods.
- Local storage.
- Insufficient replacement capacity.

Do not use `--force` or bypass PDB protections without understanding the consequences.

### Problem 3: Certificate Expired

Check:

```bash
sudo kubeadm certs check-expiration
```

Inspect the certificate and its CA chain.

If kubeadm manages the certificate, follow the documented renewal procedure and restart or recreate affected control-plane components as required.

### Problem 4: kubectl Cannot Connect to API Server

Check:

```bash
kubectl config current-context
kubectl config view --minify
```

On the control-plane node:

```bash
sudo systemctl status kubelet
sudo crictl ps -a
sudo journalctl -u kubelet -n 100 --no-pager
```

Investigate API Server availability, network connectivity and certificate validity.

### Problem 5: etcd Is Unhealthy

Check:

```bash
sudo ETCDCTL_API=3 etcdctl \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/healthcheck-client.crt \
  --key=/etc/kubernetes/pki/etcd/healthcheck-client.key \
  endpoint health
```

Investigate:

- etcd process health.
- Disk capacity and latency.
- Peer connectivity.
- Certificate validity.
- etcd logs.
- Member health and quorum.

Never delete etcd data to try to fix an unhealthy cluster.

---

## 15. Interview Questions and Answers

### Q1. What is Kubernetes cluster administration?

It is the process of operating and maintaining a Kubernetes cluster, including upgrades, node management, security, certificates, backups, monitoring and troubleshooting.

### Q2. What is the role of the Kubernetes control plane?

The control plane manages the cluster's desired state and coordinates workload scheduling and resource reconciliation. It includes the API Server, Scheduler, Controller Manager and etcd.

### Q3. What is etcd?

etcd is a distributed key-value store used by Kubernetes to persist cluster state. It is a critical control-plane dependency.

### Q4. What is the difference between cordon and drain?

Cordon prevents new Pods from being scheduled on a node. Drain evicts eligible workloads so that the node can be maintained.

### Q5. What does uncordon do?

Uncordon makes a node schedulable again, allowing new Pods to be scheduled on it.

### Q6. Why do we use `--ignore-daemonsets` during drain?

DaemonSet Pods are managed by their DaemonSet controllers and are expected to run on eligible nodes. The drain command does not delete them as ordinary workload Pods, so the flag allows drain to proceed.

### Q7. What is a PodDisruptionBudget?

A PDB specifies the minimum available or maximum unavailable number of Pods during voluntary disruptions. It helps maintain workload availability during operations such as node draining.

### Q8. What is the recommended Kubernetes upgrade approach?

Check compatibility and release notes, back up etcd, upgrade the control plane using the supported sequence, upgrade worker nodes, and verify cluster and workload health.

### Q9. Why should Kubernetes be upgraded one minor version at a time in kubeadm workflows?

The supported kubeadm upgrade path generally requires moving through successive minor versions. This helps maintain compatibility and avoids unsupported version jumps.

### Q10. What is kubeadm?

kubeadm is a Kubernetes tool that helps bootstrap and manage a Kubernetes cluster, including initializing control-plane nodes and joining additional nodes.

### Q11. What is kubeconfig?

A kubeconfig file contains cluster connection information, authentication information and contexts used by kubectl and other Kubernetes clients.

### Q12. What is a Kubernetes context?

A context combines a cluster, user and optional namespace into a named configuration that kubectl can use.

### Q13. Where is the default kubeconfig file stored?

It is normally stored at `~/.kube/config`, although the location can be changed using the `KUBECONFIG` environment variable or command-line options.

### Q14. What are Kubernetes certificates used for?

Certificates secure communication and authenticate cluster components and clients using TLS.

### Q15. How do you check kubeadm certificate expiration?

Run:

```bash
sudo kubeadm certs check-expiration
```

### Q16. How do you renew kubeadm-managed certificates?

Use:

```bash
sudo kubeadm certs renew all
```

First verify the certificate management model, back up relevant files and follow the appropriate control-plane restart procedure.

### Q17. What is etcd backup?

It is a snapshot of etcd data used to recover Kubernetes cluster state in a disaster-recovery situation.

### Q18. How do you create an etcd snapshot?

Use `etcdctl snapshot save` with the correct endpoint and TLS credentials. Verify the snapshot with `etcdutl snapshot status`.

### Q19. Why should etcd backups be stored outside the control-plane node?

If the node or its storage fails, a backup stored only on that node may also be lost. External secure storage improves disaster recovery.

### Q20. What is the difference between etcd backup and Kubernetes resource YAML backup?

An etcd snapshot captures the etcd database state. YAML exports capture selected Kubernetes API resources and may not preserve all cluster state, metadata or internal details required for full recovery.

### Q21. What is the role of kubelet?

Kubelet is the node agent that communicates with the API Server and ensures that the Pods assigned to its node are running as specified.

### Q22. What happens if the API Server becomes unavailable?

Existing containers may continue running, but cluster management operations and scheduling are affected. Components that require API Server communication may also become impaired.

### Q23. How do you check Kubernetes node health?

Use `kubectl get nodes`, `kubectl describe node` and inspect node conditions. On the node, check kubelet, runtime, disk, memory and network health.

### Q24. What is the difference between a control-plane upgrade and a worker-node upgrade?

A control-plane upgrade updates the Kubernetes control-plane components. A worker-node upgrade updates node components such as kubelet and the runtime as required by the upgrade procedure.

### Q25. Why should certificates and kubeconfig files be protected?

They may contain credentials or private keys that allow access to the Kubernetes API. Exposure can lead to unauthorized cluster access.

### Q26. What is a static Pod?

A static Pod is managed directly by kubelet using local Pod manifest files rather than by a regular workload controller through the API. kubeadm commonly uses static Pods for control-plane components.

### Q27. How do you troubleshoot a failed kubeadm upgrade?

Inspect kubeadm output, node and control-plane health, kubelet logs, package versions, API Server readiness and etcd health. Avoid repeating upgrade operations without understanding the failure and checking the supported recovery procedure.

### Q28. Why is etcd quorum important?

In a multi-member etcd cluster, a quorum is required to commit changes. Losing quorum can make the cluster unable to process state updates.

### Q29. What is disaster recovery in Kubernetes?

Disaster recovery is the process of restoring cluster operation and application state after a major failure. It includes backups, recovery procedures, infrastructure replacement and validation.

### Q30. How would you perform maintenance on a production worker node?

I would inspect workloads, capacity and PDBs, cordon and drain the node, perform maintenance, verify node health, uncordon it and confirm that workloads have recovered.

---

## 16. Cluster Administration Command Cheat Sheet

### Node administration

```bash
kubectl get nodes -o wide
kubectl describe node NODE_NAME
kubectl cordon NODE_NAME
kubectl drain NODE_NAME --ignore-daemonsets
kubectl uncordon NODE_NAME
```

### Cluster health

```bash
kubectl cluster-info
kubectl get pods -A
kubectl get events -A
kubectl get --raw='/readyz?verbose'
```

### Kubeconfig

```bash
kubectl config get-contexts
kubectl config current-context
kubectl config use-context CONTEXT_NAME
kubectl config view
```

### Certificates

```bash
sudo kubeadm certs check-expiration
sudo kubeadm certs renew all
```

### etcd

```bash
sudo ETCDCTL_API=3 etcdctl endpoint health

sudo ETCDCTL_API=3 etcdctl snapshot save \
  /backup/etcd-snapshot.db

sudo ETCDCTL_API=3 etcdutl snapshot status \
  /backup/etcd-snapshot.db --write-out=table
```

### Linux node administration

```bash
sudo systemctl status kubelet
sudo systemctl status containerd

sudo journalctl -u kubelet -n 100 --no-pager
sudo journalctl -u containerd -n 100 --no-pager

free -h
df -h
uptime
```

---

## 17. Module Completion Checklist

- [ ] Understand Kubernetes cluster architecture.
- [ ] Understand control-plane components.
- [ ] Understand worker-node components.
- [ ] Perform cluster health checks.
- [ ] Understand cordon, drain and uncordon.
- [ ] Understand kubeadm upgrade workflow.
- [ ] Understand Kubernetes certificate management.
- [ ] Inspect certificate expiration.
- [ ] Understand kubeconfig files and contexts.
- [ ] Understand etcd architecture.
- [ ] Understand etcd snapshot backup.
- [ ] Understand etcd restoration concepts.
- [ ] Understand node maintenance procedures.
- [ ] Understand cluster security administration.
- [ ] Complete practical labs.
- [ ] Revise all 30 interview questions and answers.

---

## 18. Key Takeaways

1. Kubernetes cluster administration requires knowledge of both Kubernetes and Linux.
2. Cordon prevents scheduling, drain evicts eligible workloads, and uncordon restores scheduling.
3. Cluster upgrades must follow Kubernetes version compatibility rules.
4. Certificates are essential for secure cluster communication.
5. Kubeconfig manages cluster, user and context information.
6. etcd stores Kubernetes cluster state.
7. Regular etcd backups are essential for disaster recovery.
8. Node maintenance should be performed carefully to avoid workload disruption.
9. Control-plane components require special attention during upgrades and recovery.
10. Always verify cluster and application health after administrative operations.

## Next Module

**Module 25 – Kubernetes Advanced Concepts**

Topics include Custom Resource Definitions (CRDs), Custom Resources (CRs), Operators, admission controllers, mutating and validating webhooks, and advanced Kubernetes extensibility.