# Module 14 – Kubernetes Resource Management

## 1. Introduction

Kubernetes runs multiple applications across a cluster. Each application consumes resources such as:

- CPU
- Memory
- Ephemeral storage
- Network bandwidth

If resource consumption is not managed properly, one workload can affect other workloads running on the same node.

For example, suppose a Kubernetes worker node has 4 GB of memory.

```text
             Worker Node
              4 GB RAM
                  |
       +----------+----------+
       |          |          |
     Pod A      Pod B      Pod C
      1 GB       2 GB       2 GB
```

The total requested memory is 5 GB, but the node has only 4 GB available.

Kubernetes may not schedule all three Pods on this node because their resource requests cannot be satisfied.

Resource management helps Kubernetes schedule workloads efficiently and protects nodes from resource exhaustion.

## 2. What are Kubernetes resource requests and limits?

Kubernetes allows you to define two important resource values for containers:

1. **Requests:** The amount of CPU or memory Kubernetes uses when making scheduling decisions.
2. **Limits:** The maximum amount of a resource a container is allowed to consume.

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

This means:

- The container requests 250 millicores of CPU.
- The container requests 256 MiB of memory.
- The container has a CPU limit of 500 millicores.
- The container has a memory limit of 512 MiB.

### Requests vs Limits

| Feature | Requests | Limits |
|---|---|---|
| Purpose | Scheduling and resource reservation accounting | Resource consumption ceiling |
| CPU | Used for scheduling | CPU is throttled when the limit is enforced |
| Memory | Used for scheduling | Exceeding the enforced limit can result in OOM termination |
| Required? | No, unless enforced by policies or defaults | No, unless enforced by policies or defaults |
| Effect on scheduling | Yes | Not directly used as the scheduling resource request |

Important: Requests are not a guarantee that the container will continuously receive exactly that amount of CPU or memory. They are used by Kubernetes for scheduling and resource management.

## 3. Understanding CPU units

Kubernetes measures CPU in CPU cores and millicores.

One CPU core equals 1000 millicores.

| CPU value | Meaning |
|---|---:|
| `1` | 1 CPU core |
| `500m` | 0.5 CPU core |
| `250m` | 0.25 CPU core |
| `100m` | 0.1 CPU core |
| `50m` | 0.05 CPU core |

Examples:

```yaml
resources:
  requests:
    cpu: "500m"
  limits:
    cpu: "1"
```

This requests half a CPU core and allows consumption up to one CPU core.

Another example:

```yaml
resources:
  requests:
    cpu: "100m"
  limits:
    cpu: "200m"
```

This requests 0.1 CPU core and sets a maximum of 0.2 CPU core.

### What happens when a CPU limit is reached?

CPU is a compressible resource.

If a container attempts to consume more CPU than its configured limit, the Linux kernel's CPU control mechanisms throttle it.

The container is not normally killed just because it reaches its CPU limit.

This can cause:

- Increased application latency.
- Slow API responses.
- Longer processing times.
- Increased request queues.

## 4. Understanding memory units

Kubernetes supports memory quantities such as:

- Ki – Kibibyte
- Mi – Mebibyte
- Gi – Gibibyte
- Ti – Tebibyte

Examples:

| Value | Meaning |
|---|---:|
| `128Mi` | 128 MiB |
| `256Mi` | 256 MiB |
| `512Mi` | 512 MiB |
| `1Gi` | 1 GiB |
| `2Gi` | 2 GiB |

Use binary units such as `Mi` and `Gi` for predictable memory sizing.

Example:

```yaml
resources:
  requests:
    memory: "256Mi"
  limits:
    memory: "512Mi"
```

### What happens when a memory limit is exceeded?

Memory is a non-compressible resource.

When a container exceeds its enforced memory limit, the Linux kernel can terminate a process in that container through an out-of-memory event.

Kubernetes commonly reports this as:

```text
Reason: OOMKilled
Exit Code: 137
```

Exit code 137 commonly indicates termination by SIGKILL. It is not exclusive proof of an OOM event, so always check the Pod's termination reason and events.

## 5. How Kubernetes uses resource requests

The Kubernetes scheduler uses resource requests when deciding which node can accommodate a Pod.

Suppose we have two worker nodes:

```text
Worker Node 1
Allocatable CPU: 2 cores
Allocatable Memory: 4Gi

Worker Node 2
Allocatable CPU: 4 cores
Allocatable Memory: 8Gi
```

A Pod requests:

```yaml
resources:
  requests:
    cpu: "1"
    memory: "2Gi"
```

Kubernetes checks whether a node has enough unallocated allocatable resources to accommodate the request.

If Worker Node 1 has only 500m CPU and 1Gi memory remaining for scheduling, the Pod cannot be placed there.

Worker Node 2 may be selected if its remaining allocatable resources are sufficient and other scheduling constraints are satisfied.

### Important scheduler concept

Kubernetes considers the total resource requests of scheduled workloads, not just their current observed CPU or memory usage.

This is why a node can appear to have free CPU or memory while still being unable to accept another Pod.

## 6. Node capacity vs allocatable resources

When you execute:

```bash
kubectl describe node <NODE_NAME>
```

You can see:

- Capacity
- Allocatable
- Allocated resources

### Capacity

The total resources available on the node.

### Allocatable

The resources Kubernetes makes available for Pods after accounting for system and Kubernetes reservations.

### Allocated resources

The requests and limits declared by Pods scheduled on the node.

Example:

```text
Capacity:
  cpu:                4
  memory:             16384000Ki

Allocatable:
  cpu:                3800m
  memory:             14000000Ki
```

The allocatable amount is lower because resources may be reserved for the operating system and Kubernetes components.

Check node resources:

```bash
kubectl describe node <NODE_NAME>
```

Check resource usage if Metrics Server is installed:

```bash
kubectl top nodes
kubectl top pods -A
```

## 7. CPU throttling

CPU throttling happens when a container tries to use more CPU than its configured CPU limit allows.

Example:

```yaml
resources:
  requests:
    cpu: "100m"
  limits:
    cpu: "200m"
```

The container can use up to approximately 200 millicores under the enforced CPU limit.

If it attempts to use more, CPU execution is restricted.

### Symptoms of CPU throttling

- Slow API responses.
- High application latency.
- Increased request processing time.
- Delayed background jobs.
- Application performance degradation despite apparently available node CPU.

### Important distinction

CPU throttling is not the same as an OOMKilled event.

| CPU throttling | OOMKilled |
|---|---|
| CPU usage is restricted | Process is terminated due to memory pressure |
| Container generally continues running | Container may restart |
| Often causes performance degradation | Can cause application interruption |
| Associated with CPU limits | Associated with memory limits and memory pressure |

### Monitoring CPU throttling

Kubernetes Metrics Server provides CPU usage, but it does not by itself expose detailed CPU throttling metrics.

For deeper monitoring, use Prometheus with container metrics such as:

```text
container_cpu_cfs_throttled_seconds_total
container_cpu_cfs_throttled_periods_total
container_cpu_cfs_periods_total
```

Metric availability depends on the container runtime and monitoring configuration.

## 8. OOMKilled containers

OOMKilled means a container process was terminated due to an out-of-memory condition.

Consider this example:

```yaml
resources:
  requests:
    memory: "128Mi"

  limits:
    memory: "256Mi"
```

If the container's memory consumption exceeds the enforced limit, the kernel may terminate a process in the container.

Check Pod status:

```bash
kubectl get pods
```

Describe the Pod:

```bash
kubectl describe pod <POD_NAME>
```

You may find:

```text
Last State: Terminated
Reason: OOMKilled
Exit Code: 137
```

Check the previous container logs:

```bash
kubectl logs <POD_NAME> --previous
```

### How to troubleshoot OOMKilled

1. Check the configured memory request and limit.
2. Check actual memory consumption.
3. Review application logs.
4. Investigate memory leaks.
5. Review JVM heap or runtime memory configuration if applicable.
6. Increase the memory limit if the workload legitimately requires more memory.
7. Optimize application memory consumption.

Do not blindly increase memory limits without understanding the application's memory usage.

## 9. Quality of Service (QoS) classes

Kubernetes assigns every Pod a Quality of Service (QoS) class.

There are three QoS classes:

1. Guaranteed
2. Burstable
3. BestEffort

QoS classification influences how Kubernetes prioritizes Pods during node resource pressure.

### A. Guaranteed

A Pod receives Guaranteed QoS when every container has CPU and memory requests and limits specified, and each request equals its corresponding limit.

Example:

```yaml
resources:
  requests:
    cpu: "500m"
    memory: "256Mi"

  limits:
    cpu: "500m"
    memory: "256Mi"
```

This configuration meets the Guaranteed QoS requirement.

For multi-container Pods, every container must satisfy the requirement.

### B. Burstable

A Pod receives Burstable QoS when it does not qualify for Guaranteed but at least one container has a CPU or memory request or limit configured.

Example:

```yaml
resources:
  requests:
    cpu: "100m"
    memory: "128Mi"

  limits:
    cpu: "500m"
    memory: "512Mi"
```

Another example is a Pod with only a memory request and no corresponding memory limit.

### C. BestEffort

A Pod receives BestEffort QoS when no container in the Pod has CPU or memory requests or limits specified.

Example:

```yaml
containers:
  - name: nginx
    image: nginx:stable
```

### QoS comparison

| QoS class | Resource configuration | Relative eviction priority |
|---|---|---|
| Guaranteed | CPU and memory requests equal limits for all containers | Lowest |
| Burstable | Some CPU or memory request/limit configured, but not Guaranteed | Intermediate |
| BestEffort | No CPU or memory requests or limits | Highest |

This describes the relative QoS-based eviction ordering, not an unconditional guarantee. Actual eviction decisions also consider node pressure, Pod priority, and how much memory a Pod uses relative to its requests.

Check QoS:

```bash
kubectl get pods -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass
```

Or:

```bash
kubectl describe pod <POD_NAME>
```

## 10. LimitRange

A LimitRange is a Kubernetes namespace-level policy that can enforce default resource requests, default limits, and minimum or maximum resource values for individual containers or Pods.

It helps administrators prevent workloads from being created with unreasonable resource configurations.

### Example scenario

Suppose a development team deploys containers without specifying resource requests or limits.

An administrator wants to apply default values.

A LimitRange can define:

- Default CPU limit.
- Default CPU request.
- Default memory limit.
- Default memory request.
- Minimum resource values.
- Maximum resource values.

### Example

```yaml
apiVersion: v1
kind: LimitRange
metadata:
  name: resource-limits
spec:
  limits:
    - type: Container
      default:
        cpu: "500m"
        memory: "512Mi"
      defaultRequest:
        cpu: "100m"
        memory: "128Mi"
      min:
        cpu: "50m"
        memory: "64Mi"
      max:
        cpu: "2"
        memory: "2Gi"
```

### Important fields

| Field | Purpose |
|---|---|
| default | Default container limits |
| defaultRequest | Default container requests |
| min | Minimum allowed resource values |
| max | Maximum allowed resource values |

When a container does not specify resource values, the LimitRange can provide defaults.

If a submitted resource configuration violates the policy, Kubernetes rejects the request.

Important: LimitRange is not a namespace-wide aggregate resource cap. It applies constraints and defaults to individual resources.

## 11. ResourceQuota

A ResourceQuota limits aggregate resource consumption in a namespace.

Suppose a development team shares a Kubernetes cluster.

You want to ensure that the namespace cannot request unlimited CPU, memory, or Pod count.

ResourceQuota helps enforce this.

### Example

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
spec:
  hard:
    requests.cpu: "4"
    requests.memory: "4Gi"
    limits.cpu: "8"
    limits.memory: "8Gi"
    pods: "10"
```

This defines namespace-level hard limits for aggregate resource requests, limits, and Pod count.

### ResourceQuota vs LimitRange

| Feature | LimitRange | ResourceQuota |
|---|---|---|
| Scope | Individual resources | Aggregate namespace usage |
| Default values | Yes | No |
| Minimum and maximum per container | Yes | No |
| Maximum number of Pods | No | Yes |
| Total CPU and memory request limits | No | Yes |

### Check ResourceQuota

```bash
kubectl get resourcequota -n resource-lab
```

Detailed view:

```bash
kubectl describe resourcequota compute-quota -n resource-lab
```

## 12. Ephemeral storage resources

Containers also consume temporary storage.

Examples:

- Container writable layers.
- Temporary files.
- Application logs written inside the container.
- EmptyDir volumes.

Kubernetes supports requests and limits for ephemeral storage.

Example:

```yaml
resources:
  requests:
    ephemeral-storage: "1Gi"

  limits:
    ephemeral-storage: "2Gi"
```

This helps Kubernetes account for local ephemeral storage usage.

If a container or Pod exceeds its configured local ephemeral-storage limit, it can be evicted.

Node-level disk pressure can also trigger eviction.

Check node conditions:

```bash
kubectl describe node <NODE_NAME>
```

Look for:

```text
DiskPressure
```

Important: Ephemeral storage is not the same as persistent storage. Use PersistentVolumes and PVCs for data that must survive Pod recreation.

## 13. LimitRange and ResourceQuota together

In production, both resources are commonly used.

Example:

```text
                Kubernetes Namespace
                         |
               +---------+---------+
               |                   |
           LimitRange          ResourceQuota
               |                   |
       Individual defaults    Aggregate limits
       and constraints        for namespace
               |                   |
               +---------+---------+
                         |
                    Application
                        Pods
```

LimitRange controls individual resource configurations.

ResourceQuota controls the aggregate resource consumption permitted in the namespace.

## 14. Resource troubleshooting commands

Check Pod resource requests and limits:

```bash
kubectl describe pod <POD_NAME>
```

Check node capacity and allocatable resources:

```bash
kubectl describe node <NODE_NAME>
```

Check CPU and memory usage:

```bash
kubectl top nodes
kubectl top pods -A
```

Check namespace quota:

```bash
kubectl get resourcequota -A
kubectl describe resourcequota -n <NAMESPACE>
```

Check LimitRange:

```bash
kubectl get limitrange -A
kubectl describe limitrange -n <NAMESPACE>
```

Check Pod QoS:

```bash
kubectl get pods \
  -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass
```

Check events:

```bash
kubectl get events --sort-by=.lastTimestamp
```

---

# Part 2 – Practical Labs

## 15. Lab 1: Configure CPU and memory requests and limits

Deploy a Pod with resource requests and limits.

Apply:

```bash
kubectl apply -f manifests/namespace.yaml

kubectl apply -f manifests/pod-requests-limits.yaml
```

Check:

```bash
kubectl get pods -n resource-lab

kubectl describe pod resource-demo -n resource-lab
```

Inspect the resource configuration.

## 16. Lab 2: Deploy an application with resource limits

Apply:

```bash
kubectl apply -f manifests/deployment-resources.yaml
```

Check:

```bash
kubectl get deployment -n resource-lab

kubectl get pods -n resource-lab

kubectl describe deployment resource-web -n resource-lab
```

Verify the requests and limits configured for the containers.

## 17. Lab 3: Understand QoS classes

Apply the three examples:

```bash
kubectl apply -f manifests/pod-no-limits.yaml

kubectl apply -f manifests/pod-burstable.yaml

kubectl apply -f manifests/pod-besteffort.yaml
```

Check:

```bash
kubectl get pods -n resource-lab \
  -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass
```

Expected classification:

| Pod | Expected QoS |
|---|---|
| resource-no-limits | Guaranteed, if requests and limits are injected by a policy |
| resource-burstable | Burstable |
| resource-besteffort | BestEffort |

For the no-limits example, the actual result depends on whether a LimitRange injects default resource values. Run that example before applying the LimitRange.

## 18. Lab 4: Configure LimitRange

Apply:

```bash
kubectl apply -f manifests/limitrange.yaml
```

Check:

```bash
kubectl describe limitrange resource-limits -n resource-lab
```

Now create a Pod without specifying resource requests and limits.

Kubernetes applies the LimitRange defaults during admission.

Verify:

```bash
kubectl get pod <POD_NAME> -n resource-lab -o yaml
```

Inspect the resulting resource values.

## 19. Lab 5: Configure ResourceQuota

Apply:

```bash
kubectl apply -f manifests/resourcequota.yaml
```

Check:

```bash
kubectl describe resourcequota compute-quota -n resource-lab
```

Apply the example that attempts to exceed the configured quota:

```bash
kubectl apply -f manifests/pod-exceeding-quota.yaml
```

You should receive an admission error if the quota is exceeded.

Inspect current usage:

```bash
kubectl describe resourcequota compute-quota -n resource-lab
```

## 20. Lab 6: Troubleshoot OOMKilled

Apply the memory stress example:

```bash
kubectl apply -f manifests/pod-memory-stress.yaml
```

Watch the Pod:

```bash
kubectl get pods -n resource-lab -w
```

Describe it:

```bash
kubectl describe pod memory-stress -n resource-lab
```

Look for:

```text
Reason: OOMKilled
```

This lab deliberately uses a memory-intensive workload. Run it only in your practice cluster and ensure the node has sufficient capacity for the other workloads.

---

# Part 3 – Production Best Practices

## 21. Resource management best practices

1. Define CPU and memory requests for production workloads.
2. Set memory limits based on measured application behavior.
3. Avoid unnecessarily low CPU limits for latency-sensitive applications.
4. Monitor CPU throttling rather than relying only on average CPU usage.
5. Investigate OOMKilled events instead of blindly increasing limits.
6. Use LimitRanges to establish namespace-level defaults and individual resource constraints.
7. Use ResourceQuotas to prevent a namespace from consuming unlimited aggregate resources.
8. Monitor node allocatable resources and scheduling capacity.
9. Account for sidecar containers when calculating Pod resource requirements.
10. Review JVM heap settings and application memory overhead.
11. Use ephemeral-storage requests and limits for disk-intensive workloads.
12. Monitor resource trends over time and adjust requests and limits accordingly.

### Production sizing example

Suppose you deploy a Node.js API.

Initial resource configuration:

```yaml
resources:
  requests:
    cpu: "250m"
    memory: "256Mi"

  limits:
    cpu: "1"
    memory: "512Mi"
```

This is only an illustrative starting point.

In production, resource values should be selected using actual usage measurements, load tests, latency requirements, and expected traffic.

---

# Part 4 – Interview Questions and Answers

## 22. Basic Resource Management Questions

### Q1. What are resource requests in Kubernetes?

Requests specify the CPU and memory resources a container needs for scheduling purposes. The Kubernetes scheduler uses them when deciding which node can accommodate a Pod.

### Q2. What are resource limits?

Limits define the maximum CPU or memory consumption permitted for a container under the configured resource enforcement.

### Q3. What is the difference between requests and limits?

Requests are used primarily for scheduling and resource accounting. Limits define consumption ceilings. CPU limits cause throttling, while exceeding a memory limit can result in an OOM termination.

### Q4. What does 500m CPU mean?

It means 500 millicores, or half of one CPU core.

### Q5. What is the difference between Mi and Gi?

Mi represents mebibytes and Gi represents gibibytes. They are binary memory units.

### Q6. What happens when a container exceeds its CPU limit?

The container is throttled by CPU control mechanisms. It generally continues running, but application performance can degrade.

### Q7. What happens when a container exceeds its memory limit?

The kernel may terminate a process in the container due to an out-of-memory condition. Kubernetes may report the container termination reason as OOMKilled.

### Q8. What is OOMKilled?

OOMKilled indicates that a process was terminated due to an out-of-memory condition. It commonly happens when a container exceeds its memory limit or when memory pressure triggers an OOM event.

### Q9. What is exit code 137?

It commonly indicates that a process was terminated by SIGKILL. OOMKilled containers often show exit code 137, but you must inspect the termination reason to confirm an OOM event.

### Q10. What is CPU throttling?

CPU throttling occurs when a container is restricted from consuming more CPU than its configured CPU limit permits.

## 23. Scheduling and QoS Questions

### Q11. How does the Kubernetes scheduler use resource requests?

It evaluates the resource requests of a Pod against the remaining allocatable resources on candidate nodes, along with other scheduling constraints.

### Q12. What is node allocatable?

Allocatable is the amount of node resources Kubernetes makes available for Pods after accounting for resources reserved for system and Kubernetes components.

### Q13. What are Kubernetes QoS classes?

The three QoS classes are Guaranteed, Burstable, and BestEffort.

### Q14. When does a Pod receive Guaranteed QoS?

Every container must have CPU and memory requests and limits specified, with each request equal to its corresponding limit.

### Q15. When does a Pod receive Burstable QoS?

A Pod receives Burstable QoS when it does not meet Guaranteed requirements but at least one container has a CPU or memory request or limit configured.

### Q16. When does a Pod receive BestEffort QoS?

When none of its containers has CPU or memory requests or limits configured.

### Q17. Which QoS class is most likely to be evicted first during node memory pressure?

BestEffort Pods generally have the highest relative eviction priority. Actual eviction also considers Pod priority and memory usage relative to requests.

### Q18. Can a Pod be Pending even if a node appears to have free memory?

Yes. The scheduler evaluates requested resources against allocatable resources and other constraints, not just current memory utilization. A Pod can remain Pending if no suitable node can satisfy its requests.

## 24. LimitRange and ResourceQuota Questions

### Q19. What is a LimitRange?

A LimitRange is a namespace-level policy that can define default, minimum, and maximum resource values for containers or Pods.

### Q20. What is a ResourceQuota?

A ResourceQuota limits aggregate resource consumption or resource object counts within a namespace.

### Q21. What is the difference between LimitRange and ResourceQuota?

LimitRange controls individual resource configurations and defaults. ResourceQuota controls aggregate namespace usage.

### Q22. Can we use LimitRange and ResourceQuota together?

Yes. LimitRange controls individual resource values, while ResourceQuota controls the total resource consumption allowed in a namespace.

### Q23. What happens if a Pod exceeds ResourceQuota?

The API server rejects the resource creation or update that would violate the quota, with an admission error.

### Q24. Does ResourceQuota automatically assign default CPU and memory requests?

No. LimitRange can assign default requests and limits. ResourceQuota enforces aggregate limits.

## 25. Scenario-Based Interview Questions

### Q25. A Pod is continuously restarting with OOMKilled. How would you troubleshoot it?

I would inspect the Pod description, previous container logs, memory limits, and actual memory usage.

```bash
kubectl describe pod <POD_NAME>
kubectl logs <POD_NAME> --previous
kubectl top pod <POD_NAME>
```

I would investigate memory leaks, runtime memory configuration, and whether the configured limit is sufficient.

### Q26. Your application is slow, but CPU usage appears low. What would you investigate?

I would check CPU throttling, application latency, resource requests, CPU limits, thread contention, and dependency response times. Average CPU utilization alone may not reveal throttling.

### Q27. A Pod is Pending because of insufficient CPU. What would you check?

I would inspect the Pod events, node allocatable CPU, and existing resource requests.

```bash
kubectl describe pod <POD_NAME>
kubectl describe node <NODE_NAME>
kubectl get pods -A
```

I would then evaluate whether to adjust requests, scale the cluster, or move workloads to nodes with sufficient capacity.

### Q28. You manage a shared Kubernetes cluster for multiple teams. How would you prevent one team from consuming all cluster resources?

I would create namespace-level ResourceQuotas for aggregate CPU, memory, and Pod counts. I would also configure LimitRanges to establish defaults and enforce per-container resource boundaries.

### Q29. Would you always configure CPU limits in production?

Not necessarily. CPU limits can cause throttling and increase latency for some workloads. I would use CPU requests for scheduling and evaluate whether CPU limits are appropriate based on workload behavior and cluster policy.

### Q30. A container has a memory request of 128Mi and a limit of 512Mi. What does this mean?

The scheduler uses 128Mi as the container's memory request when placing the Pod. The container can consume more than 128Mi, subject to available node resources and enforcement, but its memory limit is 512Mi. Exceeding the enforced limit can result in an OOM termination.

---

# 26. Command Cheat Sheet

| Task | Command |
|---|---|
| Check Pod resources | `kubectl describe pod NAME` |
| Check node capacity | `kubectl describe node NAME` |
| CPU and memory usage | `kubectl top nodes` |
| Pod resource usage | `kubectl top pods -A` |
| Check QoS | `kubectl get pods -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass` |
| List LimitRanges | `kubectl get limitrange -A` |
| Describe LimitRange | `kubectl describe limitrange NAME` |
| List ResourceQuotas | `kubectl get resourcequota -A` |
| Describe ResourceQuota | `kubectl describe resourcequota NAME` |
| Check events | `kubectl get events --sort-by=.lastTimestamp` |
| Previous container logs | `kubectl logs POD_NAME --previous` |
| Check node conditions | `kubectl describe node NODE_NAME` |

---

# 27. Key Takeaways

- Requests are used for scheduling and resource accounting.
- Limits define container resource ceilings.
- CPU limits cause throttling rather than normal container termination.
- Memory limit violations can result in OOMKilled.
- Kubernetes has three QoS classes: Guaranteed, Burstable, and BestEffort.
- The scheduler evaluates resource requests against node allocatable resources.
- LimitRange controls individual resource defaults and constraints.
- ResourceQuota controls aggregate namespace resource consumption.
- Ephemeral storage can also be requested and limited.
- Production resource values should be based on measurements and workload behavior.

---

# 28. Module Completion Checklist

- [ ] Understand CPU requests and limits.
- [ ] Understand memory requests and limits.
- [ ] Understand CPU millicores.
- [ ] Understand memory units.
- [ ] Understand how scheduling uses requests.
- [ ] Understand node capacity and allocatable resources.
- [ ] Understand CPU throttling.
- [ ] Troubleshoot OOMKilled containers.
- [ ] Understand Guaranteed, Burstable, and BestEffort QoS.
- [ ] Configure a LimitRange.
- [ ] Configure a ResourceQuota.
- [ ] Understand ephemeral storage.
- [ ] Review all interview questions and answers.

---

# 29. What's Next?

## Module 15 – Kubernetes Persistent Volumes and Persistent Volume Claims

In the next module, we'll cover Kubernetes storage in depth:

- Volumes and volume types.
- PersistentVolumes (PV).
- PersistentVolumeClaims (PVC).
- StorageClasses.
- Dynamic and static provisioning.
- Access modes.
- Reclaim policies.
- Volume binding modes.
- Mounting persistent storage into Pods.
- Troubleshooting Pending PVCs.
- Practical storage labs.
- Interview questions with answers.