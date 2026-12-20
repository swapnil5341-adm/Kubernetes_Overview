# Module 20: Kubernetes Autoscaling

## 1. Introduction

Kubernetes Autoscaling automatically adjusts application or infrastructure capacity according to workload requirements.

In a production environment, application traffic is not always predictable.

For example:

- During normal hours, an application may need 2 Pods.
- During peak hours, it may need 10 Pods.
- During low-traffic hours, it may need only 1 Pod.

Manually changing replica counts every time traffic changes is inefficient.

Kubernetes provides autoscaling mechanisms to help manage these changes.

### Why do we need autoscaling?

Without autoscaling:

1. Too few Pods can cause high latency and application failures.
2. Too many Pods can waste CPU and memory.
3. Fixed worker-node capacity may prevent Pods from being scheduled.
4. Manual scaling requires continuous operational effort.

Autoscaling helps balance application availability, performance and infrastructure cost.

## 2. Types of Kubernetes Autoscaling

Kubernetes environments commonly use three major autoscaling approaches.

| Autoscaler | What it changes | Primary purpose |
|---|---|---|
| HPA | Number of Pod replicas | Scale application horizontally |
| VPA | Container CPU and memory resources | Adjust Pod resource sizing |
| Cluster Autoscaler | Number of worker nodes | Add or remove cluster capacity |

### Horizontal Pod Autoscaler (HPA)

HPA automatically adjusts the number of replicas in a workload such as a Deployment or StatefulSet.

Example:

```text
                 HPA
                  |
          Monitors CPU usage
                  |
          +-------+-------+
          |               |
       Current          Target
       2 Pods           60% CPU
          |
          v
      Traffic increases
          |
          v
      Scale to 5 Pods
```

### Vertical Pod Autoscaler (VPA)

VPA adjusts or recommends the CPU and memory requests and limits of containers.

Example:

```text
Before VPA:

CPU Request:    100m
Memory Request: 128Mi

After recommendation:

CPU Request:    500m
Memory Request: 512Mi
```

VPA can operate in different modes, including recommendation-only and modes that apply resource changes.

### Cluster Autoscaler

Cluster Autoscaler adjusts the number of worker nodes in a cluster.

Example:

```text
           Kubernetes Cluster
                   |
            Worker Nodes
                   |
        +----------+----------+
        |          |          |
      Node 1     Node 2     Node 3
        |
     Pods cannot be scheduled
        |
        v
  Cluster Autoscaler detects
  unschedulable Pods
        |
        v
    Adds another node
```

The new node provides additional capacity for pending Pods.

Cluster Autoscaler is commonly integrated with cloud providers and their node groups or autoscaling groups.

## 3. Horizontal Pod Autoscaler (HPA)

HPA is a Kubernetes controller that automatically adjusts the number of replicas based on observed metrics.

It can scale workloads based on:

- CPU utilization.
- Memory utilization.
- Custom metrics.
- External metrics.

HPA is commonly used with Deployments.

### HPA architecture

```text
                HPA Controller
                      |
                      v
               Metrics API
                      |
                      v
                Metrics Server
                      |
                      v
                 Pod Metrics
                      |
                      v
              Calculate Desired
                  Replicas
                      |
                      v
               Update Deployment
                      |
                      v
               ReplicaSet Scales
                      |
                      v
                More or Fewer Pods
```

The HPA controller periodically evaluates metrics and updates the target workload's scale.

The default HPA synchronization period is commonly 15 seconds, controlled by the controller-manager configuration.

## 4. Metrics Server

Metrics Server collects resource usage metrics from Kubernetes nodes and Pods and exposes them through the Kubernetes Metrics API.

HPA can use these metrics to calculate the required replica count.

### Why do we need Metrics Server?

Without an available metrics API, resource-based HPA cannot obtain the measurements it needs.

For example:

```bash
kubectl top pods
```

If Metrics Server is unavailable, you may see:

```text
error: Metrics API not available
```

This is also the same issue you encountered earlier when trying `kubectl top pods` and `kubectl top nodes`.

### Check Metrics Server

```bash
kubectl get deployment metrics-server -n kube-system

kubectl get apiservices | grep metrics

kubectl top nodes

kubectl top pods -A
```

Expected APIService:

```text
v1beta1.metrics.k8s.io
```

### Install Metrics Server

For a compatible cluster, the upstream project provides an installation manifest:

```bash
kubectl apply -f \
https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

Verify:

```bash
kubectl rollout status deployment/metrics-server -n kube-system

kubectl top nodes
kubectl top pods -A
```

**Important:** The latest release may have different Kubernetes and runtime requirements. Review the Metrics Server compatibility matrix before deploying it.

Some self-managed kubeadm environments need additional kubelet certificate or address configuration. Do not automatically add `--kubelet-insecure-tls` in production; it weakens TLS verification.

Official project: https://github.com/kubernetes-sigs/metrics-server

## 5. How HPA Calculates Replicas

HPA uses a calculation to estimate the desired number of replicas.

For a basic utilization metric:

\[
DesiredReplicas =
\left\lceil
CurrentReplicas \times
\frac{CurrentMetric}{TargetMetric}
\right\rceil
\]

Example:

```text
Current replicas: 2
Current CPU utilization: 90%
Target CPU utilization: 60%
```

Calculation:

\[
\left\lceil 2 \times \frac{90}{60} \right\rceil
=
3
\]

HPA calculates that 3 replicas are required.

Another example:

```text
Current replicas: 5
Current CPU utilization: 30%
Target CPU utilization: 60%
```

Calculation:

\[
\left\lceil 5 \times \frac{30}{60} \right\rceil
=
3
\]

HPA calculates that 3 replicas are required.

This is a simplified calculation. Actual HPA decisions also account for missing metrics, tolerance, stabilization windows, scaling policies and configured minimum/maximum replicas.

## 6. CPU-Based HPA

CPU-based scaling is one of the most common HPA configurations.

Example:

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: nginx-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: nginx-deployment

  minReplicas: 2
  maxReplicas: 10

  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 60
```

Explanation:

- `scaleTargetRef`: Identifies the workload to scale.
- `minReplicas`: Minimum replica count.
- `maxReplicas`: Maximum replica count.
- `metrics`: Defines the metric used for scaling.
- `averageUtilization`: Target average CPU utilization as a percentage of CPU requests.

### Why are CPU requests important?

When using CPU utilization as a percentage, HPA needs CPU resource requests to calculate utilization.

Example:

```yaml
resources:
  requests:
    cpu: 200m
  limits:
    cpu: 500m
```

If a container uses 100m CPU:

\[
CPU\ Utilization = \frac{100m}{200m} \times 100
\]

Result:

```text
50%
```

If you do not define CPU requests for the relevant containers, utilization-based CPU scaling may not work as expected.

## 7. Memory-Based HPA

HPA can also scale workloads based on memory utilization.

Example:

```yaml
metrics:
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 70
```

This tells HPA to target average memory utilization of 70% of the requested memory.

Important:

Memory scaling is different from CPU scaling.

CPU utilization can fall when more Pods are added and traffic is distributed.

Memory usage may not fall simply because more replicas are created. For example, each replica may maintain its own memory cache.

Therefore, memory-based scaling should be tested against the application's actual behavior.

## 8. HPA with Multiple Metrics

HPA supports multiple metrics.

Example:

```yaml
metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 60

  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 70
```

When multiple metrics are configured, HPA calculates a desired replica count for each metric and generally chooses the largest recommendation.

This helps avoid under-scaling when one metric indicates greater demand than another.

## 9. HPA Scaling Behavior

Kubernetes HPA supports configurable scaling behavior through the `behavior` field.

It controls how quickly a workload scales up or down.

Example:

```yaml
behavior:
  scaleUp:
    stabilizationWindowSeconds: 0
    policies:
      - type: Pods
        value: 4
        periodSeconds: 60

  scaleDown:
    stabilizationWindowSeconds: 300
    policies:
      - type: Percent
        value: 50
        periodSeconds: 60
```

Explanation:

### Scale up

```yaml
scaleUp:
  stabilizationWindowSeconds: 0
```

No additional scale-up stabilization delay is configured.

```yaml
policies:
  - type: Pods
    value: 4
    periodSeconds: 60
```

The scaling policy permits an increase of up to 4 Pods over the specified 60-second period.

### Scale down

```yaml
scaleDown:
  stabilizationWindowSeconds: 300
```

HPA uses a five-minute stabilization window for scale-down decisions.

This helps avoid rapidly removing Pods when metrics temporarily decrease.

### Scaling policy types

| Type | Meaning |
|---|---|
| Pods | Change replica count by a fixed number |
| Percent | Change replica count by a percentage |

The `selectPolicy` field can also control how multiple scaling policies are selected.

## 10. HPA Commands

Create an HPA:

```bash
kubectl autoscale deployment nginx-deployment \
  --cpu-percent=60 \
  --min=2 \
  --max=10
```

List HPAs:

```bash
kubectl get hpa
```

Describe an HPA:

```bash
kubectl describe hpa nginx-deployment
```

Watch scaling:

```bash
kubectl get hpa -w
```

Delete an HPA:

```bash
kubectl delete hpa nginx-deployment
```

Remember that imperative `kubectl autoscale` creates an HPA configuration. It does not install Metrics Server.

## 11. Vertical Pod Autoscaler (VPA)

VPA automatically recommends or adjusts CPU and memory resources for containers.

It is useful when resource requests and limits are difficult to estimate.

Example:

```text
Initial configuration:

CPU Request:    100m
Memory Request: 128Mi

Observed application usage:

CPU:            400m
Memory:         450Mi

VPA Recommendation:

CPU Request:    500m
Memory Request: 512Mi
```

The exact recommendations depend on the VPA recommender's observations and configuration.

### VPA architecture

```text
              VPA Components
                    |
          +---------+---------+
          |         |         |
          v         v         v
      Recommender  Updater  Admission
                              Controller
          |         |         |
          v         v         v
       Calculate  Evict or  Apply resource
       resources  update    recommendations
```

### VPA components

**1. Recommender**

Monitors resource usage and calculates CPU and memory recommendations.

**2. Updater**

Identifies Pods that need resource updates and may evict them so they can be recreated with updated resources.

**3. Admission Controller**

Applies recommended resource values when new Pods are created.

### VPA update modes

| Mode | Behavior |
|---|---|
| Off | Only provides recommendations |
| Initial | Applies recommendations when a Pod is created |
| Recreate | Can evict and recreate Pods when recommendations change |
| InPlaceOrRecreate | Attempts in-place resource updates where supported, otherwise may recreate |

In-place updates depend on Kubernetes version and feature support.

### VPA vs HPA

| Feature | HPA | VPA |
|---|---|---|
| Main purpose | Scale Pod count | Adjust Pod resources |
| Changes | Replicas | CPU/memory requests and potentially limits |
| Typical use | Handle traffic increases | Right-size containers |
| Metrics | CPU, memory, custom and external metrics | Historical resource usage and recommendations |
| Pod replacement | Normally no replacement just for replica scaling | Some update modes can recreate Pods |

Avoid independently configuring HPA and VPA to control the same CPU or memory resource signal without understanding the interaction. They can make conflicting scaling decisions.

A common approach is to use HPA for CPU utilization and VPA in recommendation-only mode for resource sizing.

## 12. Cluster Autoscaler

Cluster Autoscaler adjusts the number of nodes in a cluster based on scheduling demand and node utilization.

It is particularly useful when Pods cannot be scheduled because there is insufficient cluster capacity.

### How does it work?

Example:

```text
Cluster has 2 worker nodes

Node 1:
CPU capacity: 4 cores
Used: 3.8 cores

Node 2:
CPU capacity: 4 cores
Used: 3.9 cores

New Pods need to be scheduled.

Scheduler:
Cannot schedule Pods due to insufficient resources.

Cluster Autoscaler:
Detects eligible unschedulable Pods.

Cloud Provider:
Creates another worker node.

Scheduler:
Schedules Pods on the new node.
```

### Important Cluster Autoscaler concepts

**Scale up**

Cluster Autoscaler may increase the node count when Pods remain unschedulable and adding a node would make them schedulable.

**Scale down**

Cluster Autoscaler may remove underutilized nodes if their workloads can be safely moved elsewhere.

It considers factors such as:

- Pod resource requests.
- Scheduling constraints.
- Pod disruption budgets.
- Local storage and other eviction restrictions.
- Node group limits.
- Node utilization and configured scale-down behavior.

### Cluster Autoscaler vs HPA

| Feature | HPA | Cluster Autoscaler |
|---|---|---|
| Scales | Pods | Worker nodes |
| Trigger | Workload metrics | Scheduling demand and node utilization |
| Main purpose | Application capacity | Infrastructure capacity |
| Requires | Metrics source for resource-based HPA | Infrastructure/provider integration |

They can work together:

```text
Traffic increases
       |
       v
HPA increases replicas
       |
       v
Some Pods cannot be scheduled
       |
       v
Cluster Autoscaler adds nodes
       |
       v
New Pods get scheduled
```

### Important

Cluster Autoscaler is not a universal built-in node scaling feature that can be enabled with a generic Kubernetes YAML file.

Its configuration depends on the infrastructure provider, node groups and deployment model.

For example, AWS EKS managed node groups, self-managed Auto Scaling Groups and other cloud providers require provider-specific configuration.

## 13. KEDA – Kubernetes Event-Driven Autoscaling

KEDA stands for Kubernetes Event-driven Autoscaling.

It enables scaling based on external event sources and metrics.

Examples:

- RabbitMQ queue length.
- Kafka consumer lag.
- Redis list length.
- Cloud queue messages.
- HTTP traffic through supported integrations.

Example scenario:

```text
        Message Queue
              |
         1,000 messages
              |
              v
             KEDA
              |
              v
       Kubernetes HPA
              |
              v
        Worker Deployment
              |
              v
        More worker Pods
```

KEDA is useful for event-driven workloads that may need to scale based on queue depth rather than CPU utilization.

KEDA can also support scaling workloads down to zero when the chosen scaler and configuration support it.

Official documentation:

https://keda.sh/docs/

## 14. Custom Metrics and External Metrics

HPA supports more than CPU and memory.

### Custom metrics

Custom metrics are application-related metrics.

Examples:

- HTTP requests per second.
- Requests waiting in a queue.
- Active connections.
- Application-specific workload measurements.

### External metrics

External metrics come from systems outside the Kubernetes cluster or from external monitoring sources.

Examples:

- Cloud queue depth.
- External service request count.
- Message backlog.

HPA commonly accesses these through metrics APIs:

```text
Resource Metrics API
        |
        v
 CPU and Memory

Custom Metrics API
        |
        v
 Application Metrics

External Metrics API
        |
        v
 External Metrics
```

Metrics Server provides resource metrics; it does not by itself provide a complete custom-metrics or external-metrics adapter.

Prometheus Adapter is one option for exposing Prometheus metrics through Kubernetes custom or external metrics APIs.

## 15. HPA and VPA Best Practices

1. Define realistic CPU and memory requests.
2. Configure sensible minimum and maximum replica counts.
3. Monitor actual scaling behavior.
4. Use stabilization windows to avoid unnecessary scale-down fluctuations.
5. Ensure application readiness and startup behavior are suitable for scaling.
6. Understand application startup time before selecting scaling policies.
7. Use VPA recommendations to improve resource sizing.
8. Avoid conflicting HPA and VPA configurations.
9. Monitor node capacity when HPA increases replicas.
10. Ensure Cluster Autoscaler or sufficient node capacity can accommodate additional Pods.
11. Use PodDisruptionBudgets for applications that need controlled voluntary disruptions.
12. Test scaling under realistic load.
13. Remember that scaling cannot fix every performance bottleneck.
14. Monitor database connections, external dependencies and downstream service capacity.

## 16. Common Autoscaling Problems and Troubleshooting

### Problem 1: HPA shows `<unknown>` for CPU

Possible causes:

- Metrics Server is not installed.
- Metrics API is unavailable.
- CPU requests are missing.
- Metrics are not yet available for the Pods.

Commands:

```bash
kubectl get hpa -A
kubectl describe hpa HPA_NAME -n NAMESPACE
kubectl top pods -n NAMESPACE
kubectl get apiservices
```

### Problem 2: HPA is not scaling up

Check:

- Current metric values.
- HPA minimum and maximum replicas.
- CPU requests.
- Whether the metric target has been exceeded.
- HPA events and conditions.
- Whether the workload supports the Scale subresource.

```bash
kubectl describe hpa HPA_NAME -n NAMESPACE
```

### Problem 3: HPA scales up, but new Pods remain Pending

Possible reasons:

- Worker-node capacity is insufficient.
- Node selectors or affinity prevent scheduling.
- Taints and tolerations do not match.
- PVC topology or storage constraints prevent scheduling.
- Resource requests are too large for available nodes.

Commands:

```bash
kubectl get pods -n NAMESPACE
kubectl describe pod POD_NAME -n NAMESPACE
kubectl get nodes
kubectl describe nodes
```

### Problem 4: Cluster Autoscaler does not add nodes

Possible reasons:

- Node group maximum size reached.
- Cloud provider permissions are insufficient.
- Pod scheduling constraints cannot be satisfied by available node groups.
- Cluster Autoscaler is not correctly integrated with the provider.
- The Pod is unschedulable for a reason that adding a node would not solve.

### Problem 5: VPA keeps restarting Pods

Possible reason:

- VPA is using an update mode that evicts and recreates Pods when applying recommendations.

Review the VPA mode and application availability requirements.

### Problem 6: HPA keeps scaling up and down

Possible reasons:

- Rapid metric fluctuations.
- Target utilization is too aggressive.
- Insufficient stabilization.
- Workload startup and readiness delays.

Review the HPA `behavior` configuration.

## 17. Practical Lab Overview

This module contains practical exercises for:

1. Deploying an Nginx workload.
2. Exposing the Deployment using a Service.
3. Installing and verifying Metrics Server.
4. Creating an HPA using CPU utilization.
5. Generating load and observing scale-up.
6. Observing scale-down after load stops.
7. Creating an HPA with advanced scaling behavior.
8. Exploring memory-based scaling.
9. Installing and testing VPA in a separate environment.
10. Understanding how Cluster Autoscaler works with a cloud node group.

The HPA practical can run on a suitable practice cluster with Metrics Server installed.

VPA and Cluster Autoscaler are optional exercises requiring their own infrastructure and components.

## 18. Interview Questions and Answers

### Beginner

**1. What is Kubernetes autoscaling?**

Kubernetes autoscaling automatically adjusts application replicas, container resources or cluster node capacity according to workload requirements.

**2. What are the three major Kubernetes autoscaling mechanisms?**

HPA adjusts Pod replicas, VPA adjusts or recommends container resources, and Cluster Autoscaler adjusts the number of worker nodes.

**3. What is HPA?**

Horizontal Pod Autoscaler is a Kubernetes controller that automatically adjusts the number of replicas of a workload based on observed metrics.

**4. What is VPA?**

Vertical Pod Autoscaler recommends or adjusts CPU and memory resources for containers based on observed resource usage.

**5. What is Cluster Autoscaler?**

Cluster Autoscaler adjusts the number of cluster nodes based on scheduling demand and node utilization, subject to infrastructure and provider configuration.

**6. What is Metrics Server?**

Metrics Server collects resource usage metrics from nodes and Pods and exposes them through the Kubernetes Metrics API.

**7. Does HPA work without Metrics Server?**

Resource-based CPU and memory HPA generally needs a working resource metrics API, commonly provided by Metrics Server. HPA using custom or external metrics requires the appropriate metrics API adapters instead.

**8. What is the difference between horizontal and vertical scaling?**

Horizontal scaling increases or decreases the number of application instances. Vertical scaling changes the CPU and memory resources allocated to an instance.

**9. What is the purpose of `minReplicas` and `maxReplicas`?**

They define the minimum and maximum replica counts that HPA is allowed to maintain.

**10. Why are CPU requests important for CPU-based HPA?**

HPA calculates CPU utilization relative to the requested CPU resources. Without CPU requests, utilization-based scaling cannot be calculated correctly for the affected containers.

### Intermediate

**11. How does HPA calculate the desired replica count?**

For a basic utilization metric, it uses:

\[
Desired = \left\lceil Current \times
\frac{Observed}{Target} \right\rceil
\]

The controller also applies tolerance, stabilization and other scaling rules.

**12. What is the difference between HPA and Cluster Autoscaler?**

HPA scales the number of Pods. Cluster Autoscaler scales the number of worker nodes. They can work together when application replicas increase beyond available cluster capacity.

**13. Can HPA scale based on memory?**

Yes. HPA supports memory resource metrics, provided the metrics API is available and the workload has suitable resource requests.

**14. Can HPA use multiple metrics?**

Yes. It can use multiple resource, custom and external metrics. When several metrics produce recommendations, HPA generally chooses the largest desired replica count.

**15. What is HPA stabilization?**

Stabilization reduces rapid scaling fluctuations. For example, a scale-down stabilization window helps prevent Pods from being removed immediately after a short-lived decrease in demand.

**16. What is the difference between the Pods and Percent scaling policies?**

Pods changes replica count by a fixed number. Percent changes replica count by a specified percentage over a defined period.

**17. What happens if HPA reaches `maxReplicas`?**

HPA cannot scale beyond its configured maximum even if the metric remains above target. The application may remain overloaded.

**18. What is VPA Recommender?**

It analyzes resource usage and produces recommended CPU and memory requests and limits.

**19. What is VPA Updater?**

It identifies Pods that need resource updates and, depending on configuration and capabilities, can evict them so they are recreated with updated resource recommendations.

**20. Can HPA and VPA be used together?**

Yes, but their resource signals must be coordinated. A common approach is HPA based on CPU utilization with VPA in recommendation-only mode. Using both to control the same resource signal can produce conflicting behavior.

### Advanced

**21. How does Cluster Autoscaler detect that a new node is required?**

It observes Pods that the scheduler cannot place because of insufficient capacity or other eligible scheduling constraints. It evaluates whether adding a node from a configured node group would make those Pods schedulable.

**22. Why might HPA create additional replicas but Pods remain Pending?**

The cluster may lack node capacity, or scheduling constraints such as affinity, taints, tolerations, topology or storage requirements may prevent placement. Cluster Autoscaler can help only if a suitable node can be provisioned.

**23. What is the difference between resource metrics, custom metrics and external metrics?**

Resource metrics describe CPU and memory usage. Custom metrics describe application-specific measurements. External metrics come from external systems or monitoring sources.

**24. What is KEDA?**

KEDA is a Kubernetes event-driven autoscaling component that scales workloads based on external event sources such as message queues, streams and other supported integrations.

**25. What is the role of the Metrics API in HPA?**

The Metrics API provides resource or other metric measurements that the HPA controller uses to calculate the desired replica count.

**26. Why can memory-based HPA be less effective than CPU-based HPA for some applications?**

Adding replicas does not necessarily reduce memory usage in existing Pods. Each replica may maintain its own cache or workload state, so memory consumption may remain high even after scaling.

**27. Why might HPA show unknown metrics?**

Metrics Server may be unavailable, the Metrics API may not be registered, resource requests may be missing, or metrics may not yet be available.

**28. What is a PodDisruptionBudget and why is it relevant to autoscaling?**

A PodDisruptionBudget defines how many replicas must remain available during voluntary disruptions. It can affect node scale-down because Cluster Autoscaler must consider whether moving or removing workloads would violate disruption constraints.

**29. How do you prevent HPA from scaling too aggressively?**

Use sensible targets, minimum and maximum replicas, stabilization windows and scaling policies. Also account for application startup time, readiness and downstream capacity.

**30. How would you design autoscaling for a production application?**

I would use HPA for workload replica scaling, realistic CPU and memory requests, appropriate scaling behavior, and Cluster Autoscaler or another node-capacity mechanism. I would monitor application latency, error rates, resource saturation and downstream services. I would use VPA recommendations to right-size resources and test the entire scaling process under realistic load.

## 19. Command Cheat Sheet

| Task | Command |
|---|---|
| List HPA | `kubectl get hpa -A` |
| Describe HPA | `kubectl describe hpa NAME -n NS` |
| Create HPA | `kubectl autoscale deployment NAME --cpu-percent=60 --min=2 --max=10` |
| Delete HPA | `kubectl delete hpa NAME -n NS` |
| View Pod metrics | `kubectl top pods -A` |
| View node metrics | `kubectl top nodes` |
| Check Metrics API | `kubectl get apiservices` |
| List VPA resources | `kubectl get vpa -A` |
| Describe VPA | `kubectl describe vpa NAME -n NS` |
| Watch HPA | `kubectl get hpa -w` |
| Watch Pods | `kubectl get pods -w` |
| Check events | `kubectl get events -n NS --sort-by=.metadata.creationTimestamp` |

## 20. Completion Checklist

- [ ] Understand Kubernetes autoscaling.
- [ ] Understand HPA, VPA and Cluster Autoscaler.
- [ ] Understand Metrics Server.
- [ ] Install and verify Metrics Server.
- [ ] Create an HPA using CPU utilization.
- [ ] Generate load and observe scaling.
- [ ] Observe HPA scale-down.
- [ ] Understand memory-based HPA.
- [ ] Configure advanced HPA behavior.
- [ ] Understand VPA components and modes.
- [ ] Understand Cluster Autoscaler architecture.
- [ ] Understand custom and external metrics.
- [ ] Understand KEDA and event-driven scaling.
- [ ] Troubleshoot Pending Pods and HPA metric failures.
- [ ] Understand production autoscaling best practices.

## 21. Key Takeaways

1. HPA changes the number of Pods.
2. VPA adjusts or recommends CPU and memory resources.
3. Cluster Autoscaler changes worker-node capacity.
4. Resource-based HPA needs a working Metrics API.
5. CPU utilization is calculated relative to CPU requests.
6. HPA can use multiple metrics.
7. Scaling behavior controls how quickly replicas change.
8. HPA and Cluster Autoscaler complement each other.
9. VPA update modes may cause Pod recreation.
10. Autoscaling must be tested with realistic workload patterns.

## Next Module: Kubernetes Helm Package Manager

Module 21 will cover:

- What Helm is and why it is used.
- Helm architecture and components.
- Helm repositories.
- Helm charts and chart structure.
- Chart.yaml, values.yaml and templates.
- Installing and upgrading applications.
- Helm releases and revisions.
- Rollbacks and history.
- Creating a custom Helm chart.
- Helm templating.
- Helm dependency management.
- Helm in production and CI/CD.