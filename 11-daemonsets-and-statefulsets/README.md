# Module 11 – Kubernetes DaemonSets and StatefulSets

## 1. Introduction

Kubernetes provides different workload controllers for managing application Pods.

So far, we have worked with Pods, ReplicaSets, and Deployments. Deployments are suitable for stateless applications where Pods are interchangeable.

However, some workloads need different behavior.

Examples:

- Monitoring agents running on every Kubernetes node.
- Log collection agents running on every worker node.
- Storage agents running on selected nodes.
- Databases requiring stable network identities.
- Applications requiring persistent storage for each replica.

Kubernetes provides two important controllers for these use cases:

1. **DaemonSet**
2. **StatefulSet**

---

# Part 1 – DaemonSets

## 2. What is a DaemonSet?

A DaemonSet ensures that a copy of a particular Pod runs on every eligible node in a Kubernetes cluster.

When a new eligible node joins the cluster, Kubernetes automatically schedules the DaemonSet Pod on that node.

When a node is removed, the corresponding Pod is no longer needed.

### Example

Consider a cluster containing three worker nodes:

```text
                Kubernetes Cluster
                       |
          +------------+------------+
          |            |            |
       Worker 1     Worker 2     Worker 3
          |            |            |
      Fluent Bit   Fluent Bit   Fluent Bit
          |            |            |
       Log Agent    Log Agent    Log Agent
```

Each worker node runs one copy of the DaemonSet Pod.

If another eligible worker node joins the cluster, Kubernetes schedules another Pod automatically.

## 3. Why do we need DaemonSets?

Imagine you manage 50 Kubernetes worker nodes.

You want to collect system logs from every node.

Using a Deployment with 50 replicas is not the ideal approach because Kubernetes can schedule multiple replicas on the same node.

A DaemonSet is designed specifically for this requirement.

### Common production use cases

| Use case | Example |
|---|---|
| Log collection | Fluent Bit, Fluentd |
| Monitoring | Node Exporter |
| Networking | CNI components |
| Security | Host security agents |
| Storage | Storage node agents |

DaemonSets are commonly used by Kubernetes infrastructure components.

## 4. DaemonSet architecture

```text
                 Kubernetes API Server
                          |
                    DaemonSet
                          |
              Kubernetes Controller
                          |
           +--------------+--------------+
           |              |              |
        Worker 1       Worker 2       Worker 3
           |              |              |
        Pod-1           Pod-2           Pod-3
      Log Agent       Log Agent       Log Agent
```

The DaemonSet controller continuously monitors eligible nodes and ensures the required Pods exist.

Important points:

- DaemonSets do not use a `replicas` field.
- The controller determines the number of Pods based on eligible nodes.
- A new eligible node receives a DaemonSet Pod automatically.
- Node selectors, affinity, and tolerations can influence where Pods run.
- A DaemonSet does not guarantee a Pod on every node if some nodes are excluded or unsuitable.

## 5. DaemonSet YAML structure

Example:

```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: nginx-daemonset
spec:
  selector:
    matchLabels:
      app: nginx-daemon

  template:
    metadata:
      labels:
        app: nginx-daemon

    spec:
      containers:
        - name: nginx
          image: nginx:stable
          ports:
            - containerPort: 80
```

### Important fields

| Field | Purpose |
|---|---|
| apiVersion | Kubernetes API version |
| kind | DaemonSet |
| metadata | Name and labels |
| selector | Identifies Pods managed by DaemonSet |
| template | Defines the Pod specification |
| containers | Container configuration |

Notice that there is no `replicas` field.

## 6. DaemonSet vs Deployment

| Feature | Deployment | DaemonSet |
|---|---|---|
| Purpose | Run a desired number of replicas | Run a Pod on each eligible node |
| Replicas | Explicitly configured | Determined by eligible nodes |
| Scheduling | Any suitable nodes | One Pod per eligible node |
| Scaling | Change replica count | Add or remove eligible nodes |
| Common use | Web applications, APIs | Monitoring and logging agents |

Example:

- Nginx application: Deployment.
- Prometheus Node Exporter: DaemonSet.
- Fluent Bit log collector: DaemonSet.

## 7. DaemonSet with nodeSelector

You can restrict a DaemonSet to specific nodes using `nodeSelector`.

Example:

```yaml
spec:
  template:
    spec:
      nodeSelector:
        node-type: monitoring
```

First, label a node:

```bash
kubectl label node <NODE_NAME> node-type=monitoring
```

Verify:

```bash
kubectl get nodes --show-labels
```

Now the DaemonSet schedules Pods only on nodes matching that label, subject to other scheduling constraints.

## 8. DaemonSet and tolerations

Kubernetes nodes can have taints that prevent ordinary Pods from being scheduled.

DaemonSets can use tolerations to allow their Pods to run on nodes with matching taints.

Example:

```yaml
spec:
  template:
    spec:
      tolerations:
        - operator: Exists
```

This tolerates all taints, subject to the toleration's default effect behavior.

Be careful: broad tolerations can allow workloads to run on nodes that were intentionally restricted.

DaemonSets created by Kubernetes for infrastructure components may have automatic tolerations for certain node conditions.

## 9. DaemonSet commands

Create a DaemonSet:

```bash
kubectl apply -f manifests/daemonset.yaml
```

List DaemonSets:

```bash
kubectl get daemonsets
```

Detailed information:

```bash
kubectl describe daemonset nginx-daemonset
```

Check Pods:

```bash
kubectl get pods -o wide
```

Check DaemonSet in all namespaces:

```bash
kubectl get daemonsets -A
```

Delete DaemonSet:

```bash
kubectl delete daemonset nginx-daemonset
```

---

# Part 2 – StatefulSets

## 10. What is a StatefulSet?

A StatefulSet is a Kubernetes workload controller designed for applications that require stable identities and persistent storage.

Unlike Deployment Pods, StatefulSet Pods have predictable names and identities.

For example:

```text
nginx-stateful-0
nginx-stateful-1
nginx-stateful-2
```

These identities remain associated with their respective StatefulSet ordinals even if Pods are recreated.

StatefulSets are useful for workloads that need stable identity and storage.

Examples:

- MongoDB
- MySQL
- PostgreSQL
- Kafka
- Elasticsearch
- Stateful distributed applications

A StatefulSet does not automatically make an application highly available or configure database replication. Those capabilities must be implemented by the application or an appropriate operator.

## 11. Why do we need StatefulSets?

Consider a database cluster with three members.

Each member may have:

- Its own data.
- Its own persistent volume.
- A predictable network identity.
- A specific role in the cluster.

If a database Pod is deleted and recreated, it should reconnect to its own persistent data.

A Deployment is generally not suitable for managing these stable per-replica identities.

StatefulSet addresses this requirement.

## 12. Deployment vs StatefulSet

| Feature | Deployment | StatefulSet |
|---|---|---|
| Pod identity | Interchangeable | Stable ordinal identity |
| Pod names | Generated names | Predictable names |
| Storage | Can use shared or separate PVCs | Supports per-Pod PVCs through volumeClaimTemplates |
| Deployment order | No ordered guarantee | Ordered by default |
| Scaling | Generally parallel | Ordered by default |
| Best suited for | Stateless workloads | Stateful workloads |

## 13. StatefulSet architecture

```text
                  StatefulSet
                       |
              Headless Service
                       |
          +------------+------------+
          |            |            |
       Pod-0         Pod-1         Pod-2
          |            |            |
        PVC-0        PVC-1        PVC-2
          |            |            |
        PV-0         PV-1         PV-2
```

Each Pod has a stable ordinal identity and can receive its own persistent volume claim.

The StatefulSet controller manages Pod creation, scaling, and identity.

## 14. Stable Pod identity

A StatefulSet creates Pods with predictable names.

For example, a StatefulSet named `web` with three replicas creates:

```text
web-0
web-1
web-2
```

If `web-1` is deleted, Kubernetes recreates it with the same name.

This stable identity is important for distributed applications.

Check Pod names:

```bash
kubectl get pods
```

Delete one Pod:

```bash
kubectl delete pod web-1
```

Watch Kubernetes recreate it:

```bash
kubectl get pods -w
```

The replacement Pod retains the identity `web-1`.

## 15. Headless Service

StatefulSets commonly use a headless Service to provide stable network identities.

A normal ClusterIP Service provides a virtual IP address.

A headless Service does not allocate a ClusterIP.

It is configured using:

```yaml
clusterIP: None
```

Example:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: web-headless
spec:
  clusterIP: None
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 80
```

### Why is it needed?

A headless Service enables DNS records for individual StatefulSet Pods.

For a StatefulSet named `web` using the Service `web-headless`, the DNS identity of a Pod follows this pattern:

```text
<pod-name>.<service-name>.<namespace>.svc.cluster.local
```

Example:

```text
web-0.web-headless.stateful-lab.svc.cluster.local
web-1.web-headless.stateful-lab.svc.cluster.local
web-2.web-headless.stateful-lab.svc.cluster.local
```

This is useful when applications need to communicate with specific members rather than using only a shared Service address.

## 16. StatefulSet YAML structure

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: web
spec:
  serviceName: web-headless
  replicas: 3

  selector:
    matchLabels:
      app: web

  template:
    metadata:
      labels:
        app: web

    spec:
      containers:
        - name: nginx
          image: nginx:stable
          ports:
            - containerPort: 80
              name: web
```

### Important fields

| Field | Purpose |
|---|---|
| serviceName | Governing Service for stable network identity |
| replicas | Desired number of Pods |
| selector | Identifies managed Pods |
| template | Pod specification |
| volumeClaimTemplates | Defines per-Pod PVC templates |
| podManagementPolicy | Controls Pod creation and deletion ordering |

The governing Service should normally be headless for the stable per-Pod DNS behavior described above.

## 17. Ordered deployment and scaling

By default, StatefulSets use:

```yaml
podManagementPolicy: OrderedReady
```

This means Pods are created sequentially.

For three replicas:

```text
web-0 → web-1 → web-2
```

The next Pod is normally created after the preceding Pod becomes Ready.

During scale-down, Pods are normally removed in reverse ordinal order:

```text
web-2 → web-1 → web-0
```

### Parallel policy

You can configure:

```yaml
podManagementPolicy: Parallel
```

This allows Pods to be created and deleted in parallel during scaling operations.

Important: `podManagementPolicy` affects scaling behavior, not every aspect of StatefulSet updates. StatefulSet update strategies have separate behavior.

## 18. Persistent storage with StatefulSets

This is one of the most important StatefulSet features.

A StatefulSet can use `volumeClaimTemplates` to create a separate PVC for each Pod.

Example:

```yaml
volumeClaimTemplates:
  - metadata:
      name: data
    spec:
      accessModes:
        - ReadWriteOnce
      resources:
        requests:
          storage: 1Gi
```

If the StatefulSet has three replicas, Kubernetes creates three PVCs:

```text
data-web-0
data-web-1
data-web-2
```

Each Pod mounts its corresponding claim.

### Why is this important?

Suppose `web-1` is deleted.

Kubernetes recreates `web-1` and associates it with its existing PVC, provided the claim and storage are still available.

The Pod can therefore retain its data across Pod recreation.

### Important storage notes

- A suitable StorageClass or manually provisioned PVs are required.
- PVCs are not automatically deleted when a StatefulSet is scaled down or deleted by default.
- PVC retention behavior can be configured using StatefulSet `persistentVolumeClaimRetentionPolicy` where supported.
- Deleting a PVC can result in data loss, depending on the PV reclaim policy and storage backend.
- `ReadWriteOnce` does not mean only one Pod can ever use a volume; it describes node-level access semantics, with details depending on the storage driver.

Check available StorageClasses:

```bash
kubectl get storageclass
```

Check PVCs:

```bash
kubectl get pvc
```

## 19. StatefulSet update strategies

StatefulSets support two main update strategies:

### RollingUpdate

The default strategy.

Pods are updated in reverse ordinal order, generally beginning with the highest ordinal.

### OnDelete

Pods are not automatically updated when the StatefulSet Pod template changes.

You must delete Pods manually to trigger their recreation with the updated template.

Example:

```yaml
updateStrategy:
  type: OnDelete
```

Use OnDelete when you want more manual control over the update process.

## 20. Practical lab – DaemonSet

1. Create the namespace.
2. Deploy the DaemonSet.
3. Check how many Pods are created.
4. Identify the node where each Pod is running.
5. Label a node and test the node-selector example.
6. Delete a DaemonSet Pod and observe its recreation.

Commands:

```bash
kubectl apply -f manifests/namespace.yaml

kubectl apply -f manifests/daemonset.yaml

kubectl get daemonsets -n stateful-lab

kubectl get pods -n stateful-lab -o wide

kubectl describe daemonset nginx-daemonset -n stateful-lab
```

Delete one DaemonSet Pod:

```bash
kubectl delete pod <POD_NAME> -n stateful-lab
```

Observe:

```bash
kubectl get pods -n stateful-lab -w
```

## 21. Practical lab – StatefulSet

Before starting, verify that your cluster has a suitable default StorageClass if you plan to use the PVC example.

```bash
kubectl get storageclass
```

Create the namespace and headless Service:

```bash
kubectl apply -f manifests/namespace.yaml

kubectl apply -f manifests/headless-service.yaml
```

Deploy the basic StatefulSet:

```bash
kubectl apply -f manifests/statefulset-basic.yaml
```

Check Pods:

```bash
kubectl get pods -n stateful-lab
```

Expected naming pattern:

```text
web-0
web-1
web-2
```

Describe StatefulSet:

```bash
kubectl describe statefulset web -n stateful-lab
```

Check DNS records from a temporary Pod:

```bash
kubectl run dns-test \
  --image=busybox:1.36 \
  --restart=Never \
  -n stateful-lab \
  -- sleep 3600
```

Run DNS lookup:

```bash
kubectl exec -it dns-test -n stateful-lab -- \
  nslookup web-0.web-headless.stateful-lab.svc.cluster.local
```

Delete a Pod:

```bash
kubectl delete pod web-1 -n stateful-lab
```

Observe its recreation:

```bash
kubectl get pods -n stateful-lab -w
```

## 22. Practical lab – StatefulSet with persistent storage

Apply the PVC-based StatefulSet:

```bash
kubectl apply -f manifests/statefulset-pvc.yaml
```

Check PVCs:

```bash
kubectl get pvc -n stateful-lab
```

Check Pods:

```bash
kubectl get pods -n stateful-lab
```

Write a file to the first Pod:

```bash
kubectl exec -it web-0 -n stateful-lab -- \
  sh -c 'echo "Persistent data from web-0" > /usr/share/nginx/html/data.txt'
```

Read the file:

```bash
kubectl exec -it web-0 -n stateful-lab -- \
  cat /usr/share/nginx/html/data.txt
```

Delete the Pod:

```bash
kubectl delete pod web-0 -n stateful-lab
```

Wait for recreation and read the file again:

```bash
kubectl exec -it web-0 -n stateful-lab -- \
  cat /usr/share/nginx/html/data.txt
```

The file should remain available because the recreated Pod reuses its PVC, assuming the storage backend is functioning correctly.

## 23. Troubleshooting

### Problem 1: DaemonSet is not creating Pods

Check:

```bash
kubectl describe daemonset <DAEMONSET_NAME> -n stateful-lab
kubectl get nodes
kubectl get events -n stateful-lab --sort-by=.lastTimestamp
```

Possible causes:

- Node selector does not match.
- Node affinity excludes nodes.
- Node has taints without matching tolerations.
- Insufficient CPU or memory.
- Container image cannot be pulled.

### Problem 2: StatefulSet Pods are stuck in Pending

Check:

```bash
kubectl describe pod <POD_NAME> -n stateful-lab
kubectl get pvc -n stateful-lab
kubectl get pv
kubectl get storageclass
```

Possible causes:

- No default StorageClass.
- PVC is not bound.
- Insufficient available storage.
- No matching PersistentVolume.
- Storage provisioner is unavailable.

### Problem 3: StatefulSet Pods are created one by one

This is expected behavior with the default `OrderedReady` policy.

Check:

```bash
kubectl get statefulset -n stateful-lab
kubectl describe statefulset web -n stateful-lab
```

If your application supports parallel startup, consider `podManagementPolicy: Parallel`.

### Problem 4: Pod DNS name is not resolving

Check:

```bash
kubectl get svc -n stateful-lab
kubectl get endpointslices -n stateful-lab
kubectl get pods -n kube-system
```

Verify:

- The Service is headless.
- The Service selector matches Pod labels.
- The StatefulSet references the correct `serviceName`.
- The Pod is ready and DNS records have been published according to the Service's readiness settings.

### Problem 5: Data is missing after Pod recreation

Check:

```bash
kubectl get pvc -n stateful-lab
kubectl describe pvc <PVC_NAME> -n stateful-lab
kubectl get pv
```

Possible causes:

- Pod is using a different claim.
- PVC was deleted.
- Storage backend has an issue.
- Application is writing data to a different directory.
- Volume was not mounted correctly.

---

# Part 3 – Interview Questions and Answers

## 24. DaemonSet Interview Questions

### Q1. What is a DaemonSet in Kubernetes?

A DaemonSet ensures that a copy of a specific Pod runs on every eligible node in a Kubernetes cluster. It is commonly used for monitoring, logging, networking, and security agents.

### Q2. What happens when a new node joins the cluster?

The DaemonSet controller detects the new eligible node and schedules a corresponding Pod on it automatically.

### Q3. Does a DaemonSet use a replicas field?

No. Unlike Deployments, DaemonSets do not use a `replicas` field. The number of Pods depends on the number of eligible nodes.

### Q4. What happens if a DaemonSet Pod gets deleted?

The DaemonSet controller detects that the required Pod is missing and creates a replacement on the corresponding eligible node.

### Q5. Can we run a DaemonSet on selected nodes only?

Yes. We can use `nodeSelector`, node affinity, and tolerations to control where DaemonSet Pods are scheduled.

### Q6. What are common DaemonSet use cases?

Log collection, monitoring agents, CNI components, storage agents, and node-level security agents.

### Q7. Can a DaemonSet run on control-plane nodes?

Yes, if scheduling rules and taints permit it. Control-plane nodes commonly have taints that prevent ordinary workloads from running there. Appropriate tolerations may be required.

### Q8. What is the difference between a DaemonSet and a Deployment?

A Deployment manages a specified number of interchangeable replicas. A DaemonSet manages one Pod per eligible node.

### Q9. How do you check DaemonSet status?

```bash
kubectl get daemonsets -A
kubectl describe daemonset <NAME> -n <NAMESPACE>
```

### Q10. What happens if a node is removed from the cluster?

The DaemonSet no longer needs a Pod for that removed node. The controller maintains Pods on the remaining eligible nodes.

## 25. StatefulSet Interview Questions

### Q11. What is a StatefulSet?

A StatefulSet manages stateful applications that need stable Pod identities, predictable ordering, and persistent storage.

### Q12. What is the main difference between Deployment and StatefulSet?

Deployment Pods are generally interchangeable and have generated names. StatefulSet Pods have stable ordinal names and can have individual persistent storage.

### Q13. What are StatefulSet Pod names?

They follow a predictable ordinal naming pattern.

For example:

```text
mysql-0
mysql-1
mysql-2
```

### Q14. What is a headless Service?

A headless Service is a Service configured with `clusterIP: None`. It does not provide a virtual ClusterIP and can publish DNS records for individual backing Pods.

### Q15. Why does a StatefulSet need a headless Service?

The headless Service provides stable network identities and DNS records for StatefulSet Pods. This helps distributed applications communicate with specific members.

### Q16. What is volumeClaimTemplates?

It is a StatefulSet specification field used to create a separate PersistentVolumeClaim for each Pod.

For three replicas, Kubernetes creates three PVCs.

### Q17. What happens if a StatefulSet Pod is deleted?

The StatefulSet controller recreates the Pod with the same ordinal identity. Its corresponding PVC can be reused to retain data.

### Q18. What is OrderedReady?

It is the default StatefulSet Pod management policy. Pods are created sequentially, waiting for the preceding Pod to become Ready.

### Q19. What is Parallel Pod management policy?

It allows StatefulSet Pods to be created or deleted in parallel during scaling operations rather than waiting for each preceding Pod to become Ready.

### Q20. Does deleting a StatefulSet delete its PVCs?

Not by default. PVCs are retained by default to help protect persistent data. Retention behavior can be configured, and manual cleanup may be necessary.

### Q21. Can a Deployment use persistent volumes?

Yes. Deployments can use PVCs. However, StatefulSets are generally more suitable when each replica needs its own stable identity and dedicated storage.

### Q22. Does StatefulSet automatically configure database replication?

No. StatefulSet manages Pod identity, ordering, and storage. Database replication and clustering must be configured by the application or an appropriate operator.

### Q23. What is the difference between RollingUpdate and OnDelete in StatefulSets?

RollingUpdate automatically updates Pods according to StatefulSet update rules. OnDelete waits for Pods to be manually deleted before recreating them with the updated template.

### Q24. What happens when a StatefulSet is scaled from three replicas to two?

With the default ordered policy, the highest ordinal Pod is removed first. For example, `web-2` is removed, while `web-0` and `web-1` remain.

### Q25. What is the difference between a PersistentVolume and PersistentVolumeClaim?

A PersistentVolume is a storage resource available to the cluster. A PersistentVolumeClaim is a request for storage made by a workload. Kubernetes binds a suitable PV to a PVC.

## 26. Scenario-Based Interview Questions

### Q26. You have 20 worker nodes and need to run a log collection agent on every node. Which controller would you use?

I would use a DaemonSet because it ensures that one Pod runs on every eligible node. When new nodes join, the DaemonSet automatically schedules additional Pods.

### Q27. You need to deploy a three-member database cluster where each member has its own persistent data. Which controller would you use?

I would use a StatefulSet with a headless Service and `volumeClaimTemplates`. Each database Pod receives a stable identity and its own persistent volume claim.

### Q28. A StatefulSet Pod was deleted, but the replacement Pod is not starting. How would you troubleshoot it?

I would check the Pod events, PVC status, PV binding, StorageClass, and container logs.

```bash
kubectl describe pod <POD_NAME>
kubectl get pvc
kubectl get pv
kubectl get storageclass
kubectl logs <POD_NAME>
```

I would identify whether the problem is scheduling, storage provisioning, image pulling, or application startup.

### Q29. You updated a StatefulSet image, but existing Pods are not getting updated. What could be the reason?

The StatefulSet may use the `OnDelete` update strategy. Under this strategy, existing Pods must be manually deleted before they are recreated with the updated template.

### Q30. You need a monitoring agent on every worker node but not on control-plane nodes. How would you implement this?

I would use a DaemonSet with appropriate node selectors or node affinity to target worker nodes. I would also review node taints and tolerations to ensure the scheduling behavior matches the requirement.

---

# 27. Command Cheat Sheet

| Task | Command |
|---|---|
| List DaemonSets | `kubectl get ds -A` |
| Describe DaemonSet | `kubectl describe ds NAME` |
| List StatefulSets | `kubectl get sts -A` |
| Describe StatefulSet | `kubectl describe sts NAME` |
| List Pods | `kubectl get pods -o wide` |
| List PVCs | `kubectl get pvc` |
| List PVs | `kubectl get pv` |
| List StorageClasses | `kubectl get sc` |
| Scale StatefulSet | `kubectl scale sts NAME --replicas=3` |
| Delete Pod | `kubectl delete pod POD_NAME` |
| Check Services | `kubectl get svc` |
| Check EndpointSlices | `kubectl get endpointslices` |
| Watch Pods | `kubectl get pods -w` |

---

# 28. Key Takeaways

- DaemonSets run one Pod on every eligible node.
- DaemonSets are commonly used for logging, monitoring, networking, and security agents.
- StatefulSets manage workloads that need stable identities and persistent storage.
- StatefulSet Pods have predictable ordinal names.
- Headless Services provide stable DNS identities for StatefulSet Pods.
- `volumeClaimTemplates` create individual PVCs for StatefulSet replicas.
- StatefulSets use ordered Pod management by default.
- StatefulSets do not automatically configure application-level replication or high availability.
- PVCs are retained by default when StatefulSets are deleted or scaled down.

# 29. Module Completion Checklist

- [ ] Understand DaemonSet architecture.
- [ ] Deploy a DaemonSet.
- [ ] Verify one Pod per eligible node.
- [ ] Test DaemonSet self-healing.
- [ ] Understand node selectors and tolerations.
- [ ] Understand StatefulSet architecture.
- [ ] Deploy a StatefulSet.
- [ ] Understand stable Pod identities.
- [ ] Create a headless Service.
- [ ] Verify StatefulSet DNS records.
- [ ] Deploy a StatefulSet with persistent storage.
- [ ] Verify PVC creation.
- [ ] Test data persistence after Pod recreation.
- [ ] Understand OrderedReady and Parallel policies.
- [ ] Review interview questions and answers.

---

# 30. What's Next?

**Module 12 – Kubernetes Jobs and CronJobs**

In the next module, we will cover:

- Jobs and their lifecycle.
- One-time batch workloads.
- Completions and parallelism.
- Backoff limits and restart policies.
- CronJobs and scheduling syntax.
- Concurrency policies.
- Job history limits.
- Practical backup and scheduled task examples.
- Interview questions with answers.