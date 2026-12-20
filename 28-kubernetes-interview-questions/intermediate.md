# Intermediate Kubernetes Interview Questions

This file covers workload management, scheduling, storage, networking, security, scaling, and practical troubleshooting.

## 1. What is the difference between StatefulSet and Deployment?

**Answer:**

Deployment is generally used for stateless applications where Pods are interchangeable.

StatefulSet is designed for stateful applications that require stable identities and persistent storage.

StatefulSet provides:

- Stable Pod names and ordinals.
- Stable network identity with a headless Service.
- Per-Pod persistent storage using `volumeClaimTemplates`.
- Ordered deployment and termination by default.

Examples include database clusters and distributed systems.

## 2. What is a DaemonSet?

**Answer:**

A DaemonSet ensures that a Pod runs on each eligible node.

Typical use cases:

- Log collectors.
- Monitoring agents.
- Node networking agents.
- Storage agents.

DaemonSet Pods can be excluded from nodes through selectors, affinity, and taints/tolerations.

## 3. What is the difference between DaemonSet and Deployment?

**Answer:**

A Deployment manages a specified number of replicas.

A DaemonSet manages one Pod on each eligible node.

Use a Deployment for application replicas and a DaemonSet for node-level services.

## 4. Explain Kubernetes Jobs and CronJobs.

**Answer:**

A Job manages Pods that run until a task completes successfully.

A CronJob creates Jobs according to a schedule.

Examples include:

- Database backup.
- Report generation.
- Scheduled cleanup.
- Batch processing.

Example:

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: daily-backup
spec:
  schedule: "0 2 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure
          containers:
            - name: backup
              image: busybox:stable
              command: ["sh", "-c", "echo Backup task"]
```

## 5. Explain liveness, readiness, and startup probes.

**Answer:**

- **Liveness:** Determines whether a container should be restarted.
- **Readiness:** Determines whether a Pod should receive Service traffic.
- **Startup:** Gives slow-starting applications time to initialize before liveness and readiness checks begin.

A failed readiness probe does not itself restart a container. A failed liveness probe can cause a restart.

## 6. What are resource requests and limits?

**Answer:**

Requests represent the resources used for scheduling and resource accounting.

Limits define the maximum resource consumption allowed for a container.

Example:

```yaml
resources:
  requests:
    cpu: "250m"
    memory: "256Mi"
  limits:
    cpu: "500m"
    memory: "512Mi"
```

CPU is throttled when its limit is exceeded. Memory-limit violations can result in an OOM kill.

## 7. Explain Kubernetes QoS classes.

**Answer:**

Kubernetes has three QoS classes:

- Guaranteed.
- Burstable.
- BestEffort.

Guaranteed requires every container to have CPU and memory requests and limits set, with matching request and limit values for each resource.

Burstable applies when the Pod has resource requests or limits but does not meet Guaranteed criteria.

BestEffort applies when no container has CPU or memory requests or limits.

QoS can influence eviction behavior, but eviction decisions also consider priority and resource usage relative to requests.

## 8. What is a PersistentVolume?

**Answer:**

A PersistentVolume (PV) is a cluster storage resource provisioned by an administrator or dynamically by a storage provisioner.

It represents storage independently of a particular Pod's lifecycle.

A PV can be backed by cloud disks, network storage, or other supported storage systems.

## 9. What is a PersistentVolumeClaim?

**Answer:**

A PersistentVolumeClaim (PVC) is a request for storage made by a user or workload.

A PVC specifies requirements such as:

- Storage size.
- Access modes.
- StorageClass.
- Volume mode.

Kubernetes binds a suitable PV to the PVC or dynamically provisions storage through a StorageClass.

## 10. What is a StorageClass?

**Answer:**

A StorageClass defines how dynamic storage provisioning should happen.

It identifies a provisioner and can include parameters for the underlying storage platform.

For example, a cloud CSI driver can provision a block volume when a PVC requests a particular StorageClass.

## 11. Explain PV access modes.

**Answer:**

Common access modes include:

- ReadWriteOnce (RWO): Read-write mounting from one node.
- ReadOnlyMany (ROX): Read-only mounting from multiple nodes.
- ReadWriteMany (RWX): Read-write mounting from multiple nodes.
- ReadWriteOncePod (RWOP): Read-write mounting by one Pod cluster-wide, with supported CSI drivers.

RWO does not necessarily mean only one Pod can use the volume; multiple Pods on the same node may be able to use it, depending on the driver.

## 12. What is the difference between static and dynamic provisioning?

**Answer:**

Static provisioning means an administrator creates PV resources in advance.

Dynamic provisioning creates storage automatically when a PVC requests it through a StorageClass and supported provisioner.

Dynamic provisioning reduces manual storage administration.

## 13. What is a headless Service?

**Answer:**

A headless Service is created with:

```yaml
spec:
  clusterIP: None
```

It does not allocate a normal ClusterIP.

Instead, DNS can return individual Pod addresses, making it useful for StatefulSets and applications that need to discover individual instances.

## 14. What is Ingress?

**Answer:**

Ingress is a Kubernetes API resource that defines HTTP and HTTPS routing rules to Services.

It can route traffic based on hostnames and URL paths.

An Ingress resource requires an Ingress Controller to implement those rules.

## 15. What is the difference between Ingress and Service?

**Answer:**

A Service provides stable networking for a set of Pods.

Ingress defines external HTTP/HTTPS routing to Services.

For example:

- `api.example.com` routes to an API Service.
- `app.example.com` routes to a frontend Service.

Ingress is not itself a complete traffic-handling implementation; an Ingress Controller is required.

## 16. What is a NetworkPolicy?

**Answer:**

A NetworkPolicy controls permitted network traffic to and/or from selected Pods.

It can restrict traffic by:

- Pod selectors.
- Namespace selectors.
- IP blocks.
- Ports and protocols.

The cluster's network plugin must support NetworkPolicy enforcement.

## 17. What is RBAC?

**Answer:**

Role-Based Access Control manages access to Kubernetes resources.

Main objects:

- Role.
- ClusterRole.
- RoleBinding.
- ClusterRoleBinding.

Role and RoleBinding generally apply within a namespace. ClusterRole and ClusterRoleBinding support cluster-scoped permissions and reusable permissions across namespaces.

## 18. What is a ServiceAccount?

**Answer:**

A ServiceAccount provides an identity for a process running inside a Pod.

It can be used when an application needs to communicate with the Kubernetes API.

Access is controlled using RBAC.

Applications should receive only the permissions they require. Disable automatic token mounting when API access is unnecessary.

## 19. What is HPA?

**Answer:**

Horizontal Pod Autoscaler automatically adjusts the number of workload replicas based on observed metrics.

It can use CPU, memory, and custom or external metrics when supported.

Example:

```bash
kubectl autoscale deployment nginx \
  --cpu-percent=70 \
  --min=2 \
  --max=10
```

CPU-based scaling requires resource requests and a functioning metrics pipeline, commonly Metrics Server for basic resource metrics.

## 20. What is VPA?

**Answer:**

Vertical Pod Autoscaler recommends or adjusts CPU and memory requests and limits for Pods, depending on its configuration.

It is useful when workloads need better resource sizing.

VPA requires separate components and must be configured carefully, especially when used alongside HPA.

## 21. What is Cluster Autoscaler?

**Answer:**

Cluster Autoscaler adjusts the number of cluster nodes when Pods cannot be scheduled due to insufficient resources or when nodes are underutilized.

It requires integration with a supported infrastructure provider or node-group system.

HPA scales Pods; Cluster Autoscaler scales nodes.

## 22. What is a taint and toleration?

**Answer:**

A taint is applied to a node to repel Pods that do not tolerate it.

A toleration allows a Pod to be considered for scheduling on a node with a matching taint.

Example:

```bash
kubectl taint nodes worker-1 dedicated=database:NoSchedule
```

A matching Pod toleration can allow database workloads onto that node.

A toleration does not guarantee that the Pod will be scheduled there.

## 23. What is node affinity?

**Answer:**

Node affinity is a scheduling rule that attracts or restricts Pods to nodes based on node labels.

It supports:

- `requiredDuringSchedulingIgnoredDuringExecution`.
- `preferredDuringSchedulingIgnoredDuringExecution`.

Required rules are mandatory for scheduling. Preferred rules are scoring preferences.

## 24. What is Pod affinity and anti-affinity?

**Answer:**

Pod affinity attracts Pods toward nodes where matching Pods are running.

Pod anti-affinity discourages or prevents Pods from being placed near matching Pods, depending on the rule.

These features are useful for workload co-location and spreading replicas across failure domains.

## 25. What is a PodDisruptionBudget?

**Answer:**

A PodDisruptionBudget (PDB) limits how many replicas can be voluntarily disrupted at a given time.

It can specify:

- `minAvailable`.
- `maxUnavailable`.

PDBs help protect application availability during operations such as node draining.

They do not prevent every involuntary failure and do not guarantee that a rollout is safe.

## 26. How do you perform a Deployment rollback?

**Answer:**

Check rollout history:

```bash
kubectl rollout history deployment/nginx
```

Rollback:

```bash
kubectl rollout undo deployment/nginx
```

Check status:

```bash
kubectl rollout status deployment/nginx
```

A Deployment rollback restores a previous Pod template. It does not automatically reverse database migrations or external side effects.

## 27. How do you debug ImagePullBackOff?

**Answer:**

Check:

```bash
kubectl describe pod <pod-name>
kubectl get events --sort-by=.lastTimestamp
```

Common causes include:

- Incorrect image name or tag.
- Private registry authentication failure.
- Registry connectivity issues.
- Rate limits.
- Missing image pull credentials.

Fix the root cause and verify that the container starts successfully.

## 28. How do you debug CrashLoopBackOff?

**Answer:**

Use:

```bash
kubectl describe pod <pod-name>
kubectl logs <pod-name>
kubectl logs <pod-name> --previous
```

Investigate:

- Application exceptions.
- Incorrect command or arguments.
- Missing configuration.
- Dependency failures.
- Failed liveness probes.
- Resource limits.

CrashLoopBackOff is a restart backoff state, not the actual root cause.

## 29. What is Helm?

**Answer:**

Helm is a package manager for Kubernetes.

It packages Kubernetes manifests into reusable charts and supports:

- Templates.
- Configurable values.
- Dependencies.
- Releases.
- Upgrades and rollbacks.

Example:

```bash
helm install my-app ./my-chart
helm upgrade my-app ./my-chart
helm list -A
helm rollback my-app 1
```

Helm 3 does not use the old Tiller server component.

## 30. What is a Helm chart?

**Answer:**

A Helm chart is a package containing Kubernetes templates, default values, and metadata.

Common files include:

```text
my-chart/
├── Chart.yaml
├── values.yaml
└── templates/
    ├── deployment.yaml
    └── service.yaml
```

A chart allows the same application to be deployed with different values in development, staging, and production.

## 31. What is the difference between monitoring and logging?

**Answer:**

Monitoring collects metrics that indicate system health and performance.

Logging records events and messages generated by applications and infrastructure.

Examples:

- Monitoring: CPU usage, memory, request latency, error rate.
- Logging: application errors, authentication failures, request details.

Both are necessary for effective observability.

## 32. What is Metrics Server?

**Answer:**

Metrics Server collects resource usage metrics from Kubernetes nodes and Pods.

It makes basic metrics available through the Metrics API.

It is commonly used by HPA and commands such as:

```bash
kubectl top nodes
kubectl top pods -A
```

It is not a replacement for a full monitoring system such as Prometheus.

## 33. What is the difference between Prometheus and Grafana?

**Answer:**

Prometheus collects and stores time-series metrics and supports querying through PromQL.

Grafana visualizes metrics and other data sources through dashboards.

They are commonly used together for Kubernetes monitoring.

## 34. How do you troubleshoot a Service that cannot reach its Pods?

**Answer:**

Check:

```bash
kubectl get service <service-name>
kubectl describe service <service-name>
kubectl get pods --show-labels
kubectl get endpointslices \
  -l kubernetes.io/service-name=<service-name>
```

Investigate:

- Selector mismatch.
- Pod readiness.
- Incorrect targetPort.
- Application listening on the wrong interface or port.
- NetworkPolicy restrictions.
- Cluster networking issues.

## 35. What happens when a node becomes NotReady?

**Answer:**

The control plane marks the node as unhealthy based on node health reporting.

Existing workloads may be affected, and Pods can eventually be evicted or replaced depending on controller behavior and configured tolerations.

Investigate:

```bash
kubectl describe node <node-name>
kubectl get pods -A -o wide
```

Also inspect kubelet, container runtime, network connectivity, and node resource pressure.

## 36. What is a rolling update strategy?

**Answer:**

A Deployment's RollingUpdate strategy controls how old Pods are replaced.

Two important settings are:

- `maxSurge`: Maximum additional Pods allowed above the desired replica count.
- `maxUnavailable`: Maximum Pods allowed to be unavailable during the update.

Correct readiness probes and application shutdown behavior are also important for availability.

## 37. What is the difference between `cordon` and `drain`?

**Answer:**

`cordon` marks a node unschedulable so new normal workloads are not scheduled there.

`drain` evicts eligible workloads from the node so it can be maintained.

Example:

```bash
kubectl cordon worker-1
kubectl drain worker-1 --ignore-daemonsets
kubectl uncordon worker-1
```

Draining can be affected by PDBs and local-storage constraints. DaemonSet Pods are not removed by the normal drain operation.

## 38. What is GitOps?

**Answer:**

GitOps uses Git as the source of truth for desired infrastructure and application configuration.

A GitOps controller continuously compares the cluster with the configuration stored in Git and reconciles differences.

Examples include Argo CD and Flux.

Benefits include:

- Version-controlled deployments.
- Auditability.
- Repeatability.
- Drift detection.
- Easier rollback to previous configurations.

## 39. What is the difference between CNI, CSI, and CRI?

**Answer:**

These are Kubernetes-related integration interfaces:

- CNI: Container Network Interface – networking integration.
- CSI: Container Storage Interface – storage integration.
- CRI: Container Runtime Interface – container runtime integration.

They allow Kubernetes components and ecosystem implementations to integrate through defined interfaces.

## 40. How do you check whether a Pod has sufficient resources?

**Answer:**

Use:

```bash
kubectl describe pod <pod-name>
kubectl top pod <pod-name>
kubectl describe node <node-name>
```

Check the Pod's requests and limits, actual resource usage, node allocatable capacity, and scheduling events.

A Pod can have low current CPU usage but still be unschedulable if its requested resources cannot fit on an eligible node.