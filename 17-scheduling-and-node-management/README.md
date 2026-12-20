# Module 17: Kubernetes Scheduling and Node Management

## 1. Introduction

Kubernetes scheduling is the process of deciding which worker node should run a newly created Pod.

When you create a Deployment or Pod, you normally do not specify a particular worker node. Kubernetes evaluates the available nodes and selects one that satisfies the Pod's requirements.

The component responsible for this decision is the **kube-scheduler**.

For example, suppose a cluster has three worker nodes:

```text
                 Kubernetes Cluster
                         |
                  kube-scheduler
                         |
             +-----------+-----------+
             |           |           |
          Worker 1    Worker 2    Worker 3
          4 CPU       8 CPU       2 CPU
          8 GB RAM    16 GB RAM   4 GB RAM
```

A Pod requesting 2 CPU and 4 GB memory cannot be scheduled on Worker 3 if its available allocatable resources are insufficient. The scheduler evaluates resource availability along with other scheduling constraints.

As a DevOps engineer, you should understand how to:

- Control where applications run.
- Separate workloads across nodes.
- Reserve nodes for specific workloads.
- Prevent scheduling on unhealthy or maintenance nodes.
- Troubleshoot Pods stuck in `Pending`.
- Safely perform node maintenance.

## 2. Kubernetes Scheduler Architecture

The scheduler is a control-plane component.

Its job is to find a suitable node for each unscheduled Pod.

Simplified scheduling flow:

```text
          User creates Pod
                 |
                 v
          API Server stores Pod
                 |
                 v
          Pod has no assigned node
                 |
                 v
          kube-scheduler detects Pod
                 |
                 v
           Filtering phase
                 |
       Remove unsuitable nodes
                 |
                 v
           Scoring phase
                 |
       Rank suitable nodes
                 |
                 v
          Select best node
                 |
                 v
       Bind Pod to selected node
                 |
                 v
       kubelet starts the Pod
```

### Main scheduler phases

**1. Queueing**

The scheduler identifies Pods that need scheduling and places them into scheduling queues.

**2. Filtering**

The scheduler eliminates nodes that cannot run the Pod.

Examples:

- Insufficient CPU or memory.
- Node selector mismatch.
- Node affinity requirements not satisfied.
- Untolerated taints.
- Volume topology restrictions.
- Other scheduling constraints.

**3. Scoring**

The scheduler scores the remaining feasible nodes using configured scoring plugins and preferences.

**4. Binding**

The scheduler selects a node and records the Pod's node assignment through the Kubernetes API.

The kubelet on that node then takes responsibility for starting the Pod.

**Important:** The scheduler does not directly start containers. The kubelet manages the Pod on the selected node.

## 3. Node Labels

Labels are key-value pairs attached to Kubernetes objects.

Node labels are commonly used to identify nodes based on their characteristics or intended workloads.

Examples:

```text
environment=production
disk=ssd
node-type=compute
zone=ap-south-1a
```

### List nodes

```bash
kubectl get nodes
```

### Display node labels

```bash
kubectl get nodes --show-labels
```

### Add a label

```bash
kubectl label nodes worker-1 disk=ssd
```

### Add another label

```bash
kubectl label nodes worker-1 environment=production
```

### Update an existing label

```bash
kubectl label nodes worker-1 disk=nvme --overwrite
```

### Remove a label

```bash
kubectl label nodes worker-1 disk-
```

### Display selected labels

```bash
kubectl get nodes -L disk,environment
```

Node labels can help organize nodes into workload groups such as:

- General-purpose nodes.
- Compute-intensive nodes.
- Memory-intensive nodes.
- GPU nodes.
- Production and development nodes.

Use labels that describe the node's intended role or properties. Avoid treating labels as a security boundary unless access to modifying those labels is properly controlled.

## 4. nodeSelector

`nodeSelector` is the simplest way to schedule a Pod onto nodes with particular labels.

Example:

```yaml
spec:
  nodeSelector:
    disk: ssd
```

The Pod can only be scheduled on a node that has:

```text
disk=ssd
```

### Practical example

Label a node:

```bash
kubectl label nodes worker-1 disk=ssd
```

Create a Pod:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx-ssd
spec:
  nodeSelector:
    disk: ssd
  containers:
    - name: nginx
      image: nginx:stable
```

Apply:

```bash
kubectl apply -f pod-node-selector.yaml
```

Verify:

```bash
kubectl get pod nginx-ssd -o wide
```

The Pod should be scheduled on a node carrying the required label, provided all other scheduling requirements are satisfied.

### Limitation of nodeSelector

`nodeSelector` supports simple exact key-value matching.

It cannot express more advanced conditions such as:

- Match one of several values.
- Require a key to exist.
- Exclude a particular value.
- Express preferred placement.

For these cases, use node affinity.

## 5. Node Affinity

Node affinity is a more expressive scheduling mechanism than `nodeSelector`.

It allows Pods to specify rules about which nodes they prefer or require.

There are two important types.

### A. requiredDuringSchedulingIgnoredDuringExecution

This is a hard scheduling requirement.

The Pod cannot be scheduled unless the node satisfies the rule.

Example:

```yaml
affinity:
  nodeAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      nodeSelectorTerms:
        - matchExpressions:
            - key: disk
              operator: In
              values:
                - ssd
                - nvme
```

The Pod can run on nodes with either:

```text
disk=ssd
```

or:

```text
disk=nvme
```

### B. preferredDuringSchedulingIgnoredDuringExecution

This is a scheduling preference, not a requirement.

Example:

```yaml
affinity:
  nodeAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 80
        preference:
          matchExpressions:
            - key: disk
              operator: In
              values:
                - ssd
```

The scheduler gives higher preference to matching nodes, but it can still choose another feasible node.

The weight ranges from 1 to 100.

### Common node affinity operators

| Operator | Meaning |
|---|---|
| In | Value must be in the supplied list |
| NotIn | Value must not be in the supplied list |
| Exists | Label key must exist |
| DoesNotExist | Label key must not exist |
| Gt | Label value must be greater than a supplied integer |
| Lt | Label value must be less than a supplied integer |

### What does IgnoredDuringExecution mean?

It means that the scheduling rule is evaluated when the Pod is scheduled.

If a node's labels change after the Pod is running, Kubernetes does not automatically evict that Pod just because the original affinity rule is no longer satisfied.

This is an important distinction when designing placement policies.

## 6. Pod Affinity and Pod Anti-Affinity

Node affinity controls placement based on node labels.

Pod affinity and anti-affinity control placement based on the location of other Pods.

### Pod Affinity

Pod affinity encourages or requires a Pod to run near other matching Pods.

Example use case:

- Run an application worker near its cache Pod.
- Keep tightly coupled components in the same availability zone.

Example:

```yaml
affinity:
  podAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels:
            app: redis
        topologyKey: kubernetes.io/hostname
```

This requires the Pod to be scheduled in the same topology domain as a matching Redis Pod.

### Pod Anti-Affinity

Pod anti-affinity encourages or requires Pods to be placed away from matching Pods.

Example use case:

You have three replicas of a critical application. You want to avoid placing them all on the same worker node.

```yaml
affinity:
  podAntiAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels:
            app: frontend
        topologyKey: kubernetes.io/hostname
```

This prevents matching frontend Pods from sharing the same hostname topology domain.

**Important:** Hard anti-affinity can leave Pods Pending if there are not enough eligible nodes. Consider preferred anti-affinity when availability and scheduling flexibility are more important than strict separation.

### Common topology keys

| Topology key | Meaning |
|---|---|
| `kubernetes.io/hostname` | Individual node |
| `topology.kubernetes.io/zone` | Availability zone |
| `topology.kubernetes.io/region` | Region |

The relevant labels must exist on the nodes.

## 7. Taints and Tolerations

Taints and tolerations are used to control which Pods can be scheduled on particular nodes.

A taint is applied to a node.

A toleration is specified in a Pod.

The taint repels Pods that do not tolerate it.

### Example use case

Suppose you have a dedicated GPU node.

You do not want ordinary application Pods to run on it.

Apply a taint:

```bash
kubectl taint nodes worker-2 dedicated=gpu:NoSchedule
```

The node now has a taint:

```text
dedicated=gpu:NoSchedule
```

Pods without a matching toleration cannot be newly scheduled there because of this taint.

A Pod can tolerate it:

```yaml
tolerations:
  - key: dedicated
    operator: Equal
    value: gpu
    effect: NoSchedule
```

This allows the Pod to be considered for scheduling on that node, subject to its other requirements.

**Important:** A toleration does not force a Pod onto a tainted node. It only removes that particular taint as a scheduling barrier. Use node affinity or nodeSelector as well if the Pod must run on the dedicated node.

### Three taint effects

| Effect | Meaning |
|---|---|
| NoSchedule | New Pods that do not tolerate the taint are not scheduled on the node |
| PreferNoSchedule | The scheduler tries to avoid the node for Pods that do not tolerate the taint |
| NoExecute | New non-tolerating Pods are not scheduled, and existing non-tolerating Pods can be evicted |

### Add taint

```bash
kubectl taint nodes worker-2 dedicated=gpu:NoSchedule
```

### View taints

```bash
kubectl describe node worker-2
```

### Remove taint

```bash
kubectl taint nodes worker-2 dedicated=gpu:NoSchedule-
```

### NoExecute and tolerationSeconds

A Pod can tolerate a `NoExecute` taint for a limited duration.

Example:

```yaml
tolerations:
  - key: maintenance
    operator: Equal
    value: planned
    effect: NoExecute
    tolerationSeconds: 300
```

The Pod can remain on the node for the configured tolerance period after the matching taint is applied. Afterward, it can be evicted if the taint remains.

## 8. Node Scheduling Restrictions

Kubernetes provides node-level mechanisms for controlling scheduling.

### Cordon

Cordon marks a node as unschedulable.

```bash
kubectl cordon worker-1
```

New ordinary Pods are not scheduled on that node.

Existing Pods continue running.

Check:

```bash
kubectl get nodes
```

The node will show `SchedulingDisabled`.

### Drain

Drain safely evicts eligible Pods from a node so that it can be maintained.

```bash
kubectl drain worker-1
```

Drain behavior depends on PodDisruptionBudgets, workload controllers, storage and Pod configuration.

For a lab environment with unmanaged Pods:

```bash
kubectl drain worker-1 --ignore-daemonsets --delete-emptydir-data
```

Understand these flags before using them:

- `--ignore-daemonsets`: DaemonSet-managed Pods are not deleted by drain. They remain on the node.
- `--delete-emptydir-data`: Allows eviction of Pods using `emptyDir`, accepting loss of that ephemeral data.

Do not add `--force` or bypass disruption safeguards blindly. Investigate unmanaged Pods and PDB-related failures first.

### Uncordon

After maintenance, allow scheduling again:

```bash
kubectl uncordon worker-1
```

### Cordon vs Drain

| Command | Effect |
|---|---|
| cordon | Prevents new scheduling |
| drain | Evicts eligible existing Pods and marks node unschedulable |
| uncordon | Allows scheduling again |

A common node maintenance workflow:

```text
1. Cordon node
       |
       v
2. Drain eligible workloads
       |
       v
3. Perform maintenance
       |
       v
4. Verify node health
       |
       v
5. Uncordon node
```

## 9. Topology Spread Constraints

Topology spread constraints help distribute Pods across topology domains such as nodes and availability zones.

They are useful for improving application availability and reducing the risk of a single node or zone failure affecting all replicas.

Example:

```yaml
topologySpreadConstraints:
  - maxSkew: 1
    topologyKey: kubernetes.io/hostname
    whenUnsatisfiable: DoNotSchedule
    labelSelector:
      matchLabels:
        app: frontend
```

### Important fields

| Field | Meaning |
|---|---|
| maxSkew | Maximum permitted difference in matching Pod counts across eligible topology domains |
| topologyKey | Node label that defines a topology domain |
| whenUnsatisfiable | Defines behavior when the spread constraint cannot be satisfied |
| labelSelector | Selects the Pods counted for spreading |

Two common values for `whenUnsatisfiable`:

- `DoNotSchedule`: Keep the Pod Pending if the constraint cannot be satisfied.
- `ScheduleAnyway`: Allow scheduling, but prefer nodes that reduce skew.

For example, with three replicas and three eligible nodes, the scheduler can distribute one replica per node.

Topology spread constraints are often used for production web applications and other replicated services.

## 10. Pod Priority and Preemption

Pod priority helps Kubernetes decide which Pods are more important when scheduling resources are constrained.

A PriorityClass defines a priority value.

Example:

```yaml
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: high-priority
value: 100000
globalDefault: false
description: "High priority application workloads"
```

A Pod can use this class:

```yaml
spec:
  priorityClassName: high-priority
```

When a high-priority Pod cannot be scheduled because of insufficient resources, the scheduler may preempt lower-priority Pods if doing so makes the node feasible.

### Preemption

Preemption is the process of evicting lower-priority Pods to make room for a higher-priority Pod.

Important points:

- Preemption is not guaranteed to make every Pending Pod schedulable.
- PodDisruptionBudgets can influence preemption decisions.
- Priority does not create additional node capacity.
- Priority values are relative to other configured priorities.

Do not assign high priority to every application. Reserve it for workloads that genuinely require it.

## 11. Node Capacity and Allocatable Resources

A Kubernetes node reports resources such as:

- CPU
- Memory
- Ephemeral storage
- Pod capacity

Two important node resource fields are:

### Capacity

The total resource capacity reported by the node.

### Allocatable

The resources available for Pods after accounting for resources reserved for the operating system, kubelet and other system needs.

The scheduler uses allocatable resources when evaluating Pod placement.

Inspect:

```bash
kubectl describe node worker-1
```

Look for:

```text
Capacity:
Allocatable:
Allocated resources:
```

Display node resource information:

```bash
kubectl get nodes -o wide
kubectl top nodes
```

`kubectl top` requires Metrics Server or another compatible resource metrics provider.

### Scheduling example

Suppose a node has 8 CPU and 16 GiB memory capacity.

Its allocatable resources might be lower because some resources are reserved for system processes.

If existing scheduled Pods have already requested most of the allocatable CPU, a new Pod requesting 2 CPU might remain Pending.

The scheduler uses resource requests for placement decisions, not simply current CPU usage.

## 12. Node Conditions and Status

Kubernetes reports node health and readiness through node status and conditions.

Common node conditions:

| Condition | Meaning |
|---|---|
| Ready | Node is healthy and ready to accept workloads |
| MemoryPressure | Node is experiencing memory pressure |
| DiskPressure | Node is experiencing disk pressure |
| PIDPressure | Node is experiencing process ID pressure |
| NetworkUnavailable | Node networking is not properly configured |

Inspect a node:

```bash
kubectl describe node worker-1
```

List nodes:

```bash
kubectl get nodes
```

Watch changes:

```bash
kubectl get nodes -w
```

If a node becomes NotReady, investigate kubelet health, container runtime, networking, disk and memory conditions, and control-plane connectivity.

## 13. Manual Scheduling with nodeName

A Pod can specify a node directly using `spec.nodeName`.

Example:

```yaml
spec:
  nodeName: worker-1
```

This bypasses the normal scheduler selection process.

The kubelet on that node is responsible for the Pod.

### Why should nodeName be used carefully?

- It bypasses normal scheduler filtering and scoring.
- It can assign a Pod to a node that lacks sufficient resources.
- It can bypass scheduling policies such as node affinity.
- It can create operational surprises if the node is unavailable.

Use it mainly for special cases and troubleshooting, not as the normal workload placement strategy.

For ordinary placement requirements, prefer nodeSelector or affinity.

## 14. Scheduling Troubleshooting

One of the most common Kubernetes issues is a Pod stuck in `Pending`.

Start with:

```bash
kubectl get pods -A
kubectl describe pod POD_NAME -n NAMESPACE
kubectl get events -n NAMESPACE --sort-by=.lastTimestamp
```

### Common causes

| Event or message | Possible reason |
|---|---|
| Insufficient cpu | Node does not have enough allocatable CPU for the request |
| Insufficient memory | Node does not have enough allocatable memory for the request |
| node(s) didn't match Pod's node affinity/selector | Required node labels or affinity rules do not match |
| untolerated taint | Pod does not tolerate a node taint |
| node(s) were unschedulable | Node has been cordoned |
| volume node affinity conflict | Storage topology does not match the node |
| Too many pods | Node has reached its Pod capacity |
| topology spread constraints | Available topology domains cannot satisfy a hard spread rule |

### Troubleshooting workflow

```text
Pod is Pending
      |
      v
kubectl describe pod
      |
      v
Check scheduling events
      |
      v
Check node resources
      |
      v
Check node labels and taints
      |
      v
Check affinity and tolerations
      |
      v
Check volume and topology constraints
      |
      v
Correct configuration or capacity issue
      |
      v
Verify Pod scheduling
```

Useful commands:

```bash
kubectl get nodes -o wide
kubectl describe nodes
kubectl get nodes --show-labels
kubectl get pods -o wide -A
kubectl describe pod POD_NAME -n NAMESPACE
kubectl get events -A --sort-by=.lastTimestamp
kubectl top nodes
kubectl top pods -A
```

## 15. Practical Lab

The goal is to understand how labels, affinity, taints and tolerations affect scheduling.

### Lab 1: Inspect cluster nodes

```bash
kubectl get nodes -o wide
kubectl describe nodes
kubectl get nodes --show-labels
```

Identify the available nodes and their labels.

### Lab 2: Label a node

Choose a worker node:

```bash
kubectl label nodes WORKER_NODE disk=ssd
```

Verify:

```bash
kubectl get nodes -L disk
```

Apply the nodeSelector Pod:

```bash
kubectl apply -f manifests/pod-node-selector.yaml
```

Verify placement:

```bash
kubectl get pod nginx-ssd -n scheduling-lab -o wide
```

### Lab 3: Test node affinity

Apply:

```bash
kubectl apply -f manifests/pod-node-affinity.yaml
```

Inspect:

```bash
kubectl describe pod nginx-affinity -n scheduling-lab
```

Change or remove the matching node label and observe the effect on new scheduling attempts. Existing running Pods are not automatically evicted by `IgnoredDuringExecution` rules.

### Lab 4: Test taints and tolerations

Add a taint:

```bash
kubectl taint nodes WORKER_NODE dedicated=lab:NoSchedule
```

Apply a Pod without a toleration and observe its scheduling events.

Then apply the toleration example:

```bash
kubectl apply -f manifests/pod-tolerations.yaml
```

Verify:

```bash
kubectl get pods -n scheduling-lab -o wide
```

Remove the taint:

```bash
kubectl taint nodes WORKER_NODE dedicated=lab:NoSchedule-
```

### Lab 5: Test topology spread

Apply:

```bash
kubectl apply -f manifests/deployment-topology-spread.yaml
```

Verify:

```bash
kubectl get pods -n scheduling-lab -o wide
```

Observe the node distribution.

If there are not enough eligible topology domains, hard spread requirements can leave some replicas Pending.

### Lab 6: Test node maintenance

Choose a worker node that does not host critical workloads.

```bash
kubectl cordon WORKER_NODE
kubectl get nodes
```

Drain it:

```bash
kubectl drain WORKER_NODE --ignore-daemonsets --delete-emptydir-data
```

Check where replacement Pods are scheduled.

After maintenance:

```bash
kubectl uncordon WORKER_NODE
```

**Do not run this exercise on a single-node cluster without understanding the impact.** Draining its only node can leave workloads Pending, and system Pods may require special handling.

## 16. Production Best Practices

1. Use node labels to organize workloads by role, hardware and location.
2. Prefer node affinity over hard-coded nodeName assignments.
3. Use hard scheduling requirements only when they are genuinely required.
4. Use preferred affinity when flexibility is important.
5. Use Pod anti-affinity or topology spread constraints for workload resilience.
6. Apply taints to dedicated nodes and tolerations only to intended workloads.
7. Reserve sufficient CPU and memory for system components.
8. Monitor node readiness, disk pressure and memory pressure.
9. Use PodDisruptionBudgets for critical replicated applications.
10. Cordon and drain nodes carefully before maintenance.
11. Understand persistent volume topology before moving workloads.
12. Avoid using high-priority classes indiscriminately.
13. Review scheduling events when Pods remain Pending.
14. Ensure enough capacity exists across eligible nodes and availability zones.

## 17. Interview Questions and Answers

### Beginner

**1. What is Kubernetes scheduling?**

Scheduling is the process of assigning an unscheduled Pod to a suitable node. The kube-scheduler evaluates resource requirements, node labels, affinity, taints and other constraints before selecting a node.

**2. Which component is responsible for Pod scheduling?**

The kube-scheduler, which is a control-plane component.

**3. Does the scheduler start containers?**

No. It selects and binds the Pod to a node. The kubelet on that node works with the container runtime to start the containers.

**4. What is a node label?**

A label is a key-value pair attached to a Kubernetes object. Node labels are used to classify nodes and control workload placement.

**5. What is nodeSelector?**

It is a simple scheduling mechanism that restricts a Pod to nodes matching specified labels.

**6. What is node affinity?**

Node affinity is a more expressive scheduling mechanism that allows hard requirements or soft preferences for node placement.

**7. What is the difference between required and preferred node affinity?**

Required affinity is a hard constraint: a node must match. Preferred affinity is a soft preference: the scheduler tries to satisfy it but can choose another feasible node.

**8. What is a taint?**

A taint is applied to a node to repel Pods that do not have a matching toleration.

**9. What is a toleration?**

A toleration is a Pod specification that allows the Pod to be considered for scheduling on a node with a matching taint. It does not guarantee placement on that node.

**10. What is the difference between cordon and drain?**

Cordon marks a node unschedulable for new Pods. Drain evicts eligible existing Pods and also marks the node unschedulable.

### Intermediate

**11. Explain the three taint effects.**

`NoSchedule` blocks new non-tolerating Pods. `PreferNoSchedule` makes the scheduler avoid the node when possible. `NoExecute` blocks new non-tolerating Pods and can evict existing non-tolerating Pods.

**12. What is Pod affinity?**

Pod affinity is a scheduling rule that places a Pod near other Pods matching a label selector, within a specified topology domain.

**13. What is Pod anti-affinity?**

Pod anti-affinity places a Pod away from matching Pods. It is commonly used to spread application replicas across nodes or zones.

**14. What is topology spread?**

Topology spread constraints distribute matching Pods across topology domains, such as nodes or zones, while controlling the permitted difference in Pod counts.

**15. What is the difference between node affinity and Pod affinity?**

Node affinity matches node labels. Pod affinity matches other Pods and uses their topology to determine placement.

**16. What does `IgnoredDuringExecution` mean?**

The rule is evaluated during scheduling. If labels change after the Pod starts, the Pod is not automatically evicted merely because the original rule is no longer satisfied.

**17. What is Pod priority?**

Pod priority is a relative importance value that influences scheduling and possible preemption decisions when resources are constrained.

**18. What is preemption?**

Preemption is when the scheduler considers evicting lower-priority Pods to make room for a higher-priority Pod. It is not guaranteed to succeed.

**19. What is the difference between node capacity and allocatable resources?**

Capacity is the total resource amount reported by a node. Allocatable is the amount available for Pods after system reservations and other deductions.

**20. Why can a Pod remain Pending even when a node shows low CPU utilization?**

The scheduler evaluates resource requests against allocatable resources, not just current CPU utilization. A node may have insufficient unallocated requested capacity even when actual CPU usage is low.

### Advanced

**21. How would you schedule a workload only on GPU nodes?**

I would label the GPU nodes, add a required node affinity rule or nodeSelector to the workload, and optionally apply a dedicated taint to prevent unrelated workloads from using those nodes. The GPU workload would include the matching toleration.

**22. How would you distribute three application replicas across three worker nodes?**

I would use Pod anti-affinity or topology spread constraints with `kubernetes.io/hostname`. A hard rule can enforce separation, provided enough eligible nodes exist.

**23. What happens when a node is cordoned?**

The node becomes unschedulable for new ordinary Pods. Existing Pods continue running unless another action causes them to be evicted or terminated.

**24. What happens when a node is drained?**

Eligible Pods are evicted according to Kubernetes eviction and disruption rules. Workload controllers can create replacement Pods on other eligible nodes. DaemonSet Pods are not removed by drain when using `--ignore-daemonsets`.

**25. What is a PodDisruptionBudget?**

A PodDisruptionBudget defines the permitted level of voluntary disruption for a group of Pods, usually through a minimum available count or maximum unavailable count. It can protect availability during operations such as drain.

**26. Why might drain fail even when the node is healthy?**

Possible reasons include a restrictive PodDisruptionBudget, unmanaged Pods, local ephemeral data, DaemonSet-managed Pods, or other eviction restrictions. I would inspect the drain error and affected workload before choosing a workaround.

**27. What happens if a Pod specifies `nodeName`?**

It bypasses normal scheduler node selection and directly specifies the node assignment. The target kubelet handles the Pod, so normal scheduling constraints and resource-fit decisions are not applied in the usual way.

**28. How would you troubleshoot a Pod stuck in Pending?**

I would run `kubectl describe pod` and inspect scheduling events. Then I would check CPU and memory requests, node allocatable resources, labels, taints, affinity, topology spread, volume constraints and node scheduling status.

**29. How would you safely perform maintenance on a production worker node?**

I would check workload redundancy and disruption budgets, cordon the node, drain eligible workloads, perform maintenance, verify node and application health, and finally uncordon the node. I would also confirm that persistent storage and zone constraints allow workloads to recover elsewhere.

**30. Can tolerations force a Pod to run on a specific node?**

No. A toleration only permits the Pod to tolerate a matching taint. To select a particular node or node group, combine tolerations with nodeSelector or node affinity.

## 18. Command Cheat Sheet

| Task | Command |
|---|---|
| List nodes | `kubectl get nodes` |
| Show node details | `kubectl describe node NODE` |
| Show labels | `kubectl get nodes --show-labels` |
| Add label | `kubectl label node NODE key=value` |
| Remove label | `kubectl label node NODE key-` |
| Add taint | `kubectl taint node NODE key=value:NoSchedule` |
| Remove taint | `kubectl taint node NODE key=value:NoSchedule-` |
| Cordon | `kubectl cordon NODE` |
| Drain | `kubectl drain NODE --ignore-daemonsets` |
| Uncordon | `kubectl uncordon NODE` |
| Show Pod node | `kubectl get pods -o wide -A` |
| Show Pod events | `kubectl describe pod POD -n NS` |
| Show cluster events | `kubectl get events -A --sort-by=.lastTimestamp` |
| Show node metrics | `kubectl top nodes` |
| Show Pod metrics | `kubectl top pods -A` |

## 19. Completion Checklist

- [ ] Understand the role of kube-scheduler.
- [ ] Understand filtering, scoring and binding.
- [ ] Create and inspect node labels.
- [ ] Schedule a Pod using nodeSelector.
- [ ] Configure required and preferred node affinity.
- [ ] Understand Pod affinity and anti-affinity.
- [ ] Apply taints and configure tolerations.
- [ ] Understand NoSchedule, PreferNoSchedule and NoExecute.
- [ ] Configure topology spread constraints.
- [ ] Understand PriorityClass and preemption.
- [ ] Understand node capacity and allocatable resources.
- [ ] Perform cordon, drain and uncordon.
- [ ] Inspect node conditions.
- [ ] Troubleshoot Pods stuck in Pending.
- [ ] Understand production node maintenance procedures.

## 20. Key Takeaways

- The kube-scheduler selects nodes for unscheduled Pods.
- Node labels and nodeSelector provide basic placement control.
- Node affinity supports advanced node selection.
- Pod affinity and anti-affinity control placement relative to other Pods.
- Taints repel Pods; tolerations allow Pods to tolerate those taints.
- Topology spread constraints distribute workloads across nodes or zones.
- Priority and preemption influence scheduling under resource pressure.
- Cordon, drain and uncordon are essential node maintenance operations.
- Scheduling failures should be investigated through Pod events and node conditions.

## Next Module

**Module 18 – Kubernetes RBAC and Security**

Topics: Authentication vs authorization, ServiceAccounts, Roles, ClusterRoles, RoleBindings, ClusterRoleBindings, least privilege, security contexts, Pod security standards and practical access-control labs.