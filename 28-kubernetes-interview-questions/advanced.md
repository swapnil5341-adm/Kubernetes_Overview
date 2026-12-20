# Advanced Kubernetes Interview Questions

This file covers Kubernetes internals, production operations, security, architecture, and real-world troubleshooting.

## 1. Explain the complete Kubernetes Pod creation workflow.

**Answer:**

When a user runs:

```bash
kubectl apply -f deployment.yaml
```

The following process occurs:

1. kubectl sends an API request to kube-apiserver.
2. The API server authenticates and authorizes the request.
3. Admission controllers may validate or modify the request.
4. The API server validates the resource and persists accepted state in etcd.
5. The Deployment controller observes the Deployment and creates a ReplicaSet.
6. The ReplicaSet controller creates Pod objects.
7. kube-scheduler detects unscheduled Pods and selects suitable nodes.
8. The scheduler records the binding through the API server.
9. kubelet on the selected node observes the assigned Pod.
10. kubelet works with the container runtime to create and start containers.
11. The networking plugin configures Pod networking.
12. kubelet reports Pod status back to the API server.

The Pod becomes Ready when its readiness requirements are satisfied.

## 2. Explain the Kubernetes control plane components in detail.

**Answer:**

The control plane manages the cluster's desired and observed state.

- **kube-apiserver:** Exposes the Kubernetes API.
- **etcd:** Stores persistent cluster state.
- **kube-scheduler:** Selects nodes for unscheduled Pods.
- **kube-controller-manager:** Runs controllers that reconcile resources.
- **cloud-controller-manager:** Integrates Kubernetes with cloud provider functionality when used.

These components work together to maintain the cluster.

## 3. What is the role of etcd in Kubernetes, and why is it critical?

**Answer:**

etcd is Kubernetes' distributed key-value store.

It persists the cluster's authoritative state, including resource definitions and configuration.

If etcd data is lost without a recoverable backup, the control plane can lose the information required to reconstruct the cluster's state.

Production clusters should have:

- Regular snapshots.
- Tested restore procedures.
- Restricted network access.
- Strong authentication and TLS.
- Monitoring of latency, disk usage, and cluster health.

## 4. How does the Kubernetes scheduler work internally?

**Answer:**

The scheduler uses a scheduling cycle to select a node for a Pod.

Its process broadly includes:

1. **Queueing:** Detects Pods that need scheduling.
2. **Filtering:** Excludes nodes that do not satisfy hard constraints.
3. **Scoring:** Ranks eligible nodes.
4. **Selection:** Chooses the highest-scoring node.
5. **Binding:** Records the selected node through the API server.

Filtering and scoring consider resource requests, affinity, taints, topology, and other scheduling constraints.

## 5. What is the Kubernetes reconciliation loop?

**Answer:**

A reconciliation loop compares desired state with actual state and takes corrective action.

For example:

- Desired replicas: 4.
- Actual replicas: 3.
- Deployment or ReplicaSet controller detects the difference.
- A replacement Pod is created.
- The controller continues observing until the desired state is approached.

Controllers are continuously operating rather than executing only once during deployment.

## 6. What is the difference between kubelet and kube-proxy?

**Answer:**

kubelet manages the lifecycle of Pods assigned to its node and communicates with the container runtime.

kube-proxy implements Service networking and forwarding behavior on nodes in many Kubernetes configurations.

kubelet is responsible for node-level workload management, while kube-proxy handles Service traffic implementation where deployed.

## 7. Explain the difference between containerd and Docker Engine in Kubernetes.

**Answer:**

Docker Engine historically provided container runtime functionality through Docker-specific integration.

Modern Kubernetes uses CRI-compatible runtimes such as containerd and CRI-O.

Docker Engine is not itself a CRI implementation. Historically, `dockershim` provided the integration layer, but it was removed from Kubernetes.

Images built with Docker tooling can still be used by Kubernetes if they follow supported image formats.

## 8. What happens if kube-apiserver becomes unavailable?

**Answer:**

Existing containers may continue running on worker nodes because kubelet and the container runtime can continue managing already-known workloads.

However, normal Kubernetes API operations become unavailable or degraded.

Examples:

- kubectl requests fail.
- Controllers cannot reliably reconcile state.
- Scheduling new Pods is affected.
- Control-plane coordination is disrupted.

In an HA control plane, other healthy API server instances can continue serving requests if the load balancer and dependencies are healthy.

## 9. What happens if etcd becomes unavailable?

**Answer:**

The API server cannot reliably read or persist cluster state in etcd.

As a result, resource operations and control-plane reconciliation are affected.

Existing workloads may continue running on nodes, but management operations are degraded.

Investigate etcd member health, quorum, disk latency, certificates, network connectivity, and API server errors.

## 10. What is an etcd quorum?

**Answer:**

Quorum is the minimum number of healthy members needed for a majority decision in an etcd cluster.

For an etcd cluster with N members:

\[
Quorum = \left\lfloor \frac{N}{2} \right\rfloor + 1
\]

Examples:

- 1 member: quorum 1.
- 3 members: quorum 2.
- 5 members: quorum 3.

An odd number of members is commonly used to balance fault tolerance and resource overhead.

## 11. How do you back up etcd?

**Answer:**

For a kubeadm-style cluster using etcd, an authenticated snapshot can be created using `etcdctl`.

Example:

```bash
sudo ETCDCTL_API=3 etcdctl snapshot save /backup/etcd.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key
```

Verify the snapshot using a compatible `etcdutl snapshot status` command.

The exact endpoint and certificate paths depend on the cluster configuration.

A backup is useful only if its integrity and restore procedure are tested.

## 12. What is the difference between CNI, CSI, and CRI?

**Answer:**

These interfaces allow Kubernetes to integrate with infrastructure implementations.

- CNI handles container network integration.
- CSI handles storage integration.
- CRI handles container runtime integration.

Examples include CNI-based network plugins, CSI storage drivers, and CRI-compatible container runtimes.

## 13. Explain how Kubernetes networking works.

**Answer:**

Kubernetes networking provides:

- Pod-to-Pod communication.
- Pod-to-Service communication.
- External-to-Service access.
- DNS-based service discovery.

Every Pod receives an IP address through the cluster networking implementation.

Services provide stable virtual networking and DNS names, while the CNI plugin implements Pod networking.

Service forwarding may be implemented by kube-proxy or an alternative networking data plane.

## 14. What is CoreDNS?

**Answer:**

CoreDNS is a DNS server commonly deployed in Kubernetes clusters.

It provides internal service discovery.

For example, a Service named `backend` in the `production` namespace can be resolved using:

```text
backend.production.svc.cluster.local
```

Troubleshooting includes checking CoreDNS Pods, Service endpoints, DNS configuration, and network connectivity.

## 15. What are admission controllers?

**Answer:**

Admission controllers intercept API requests after authentication and authorization but before the object is persisted.

They can:

- Validate resource configurations.
- Mutate resource configurations.
- Enforce organizational policies.
- Reject unsafe or invalid requests.

Examples include built-in admission plugins and webhook-based admission controllers.

## 16. What is the difference between mutating and validating admission webhooks?

**Answer:**

A mutating admission webhook can modify an API request before persistence.

A validating admission webhook checks the final proposed object and can accept or reject it.

For example:

- Mutating webhook: injects a sidecar.
- Validating webhook: rejects a Pod that does not meet a required security policy.

## 17. What is a CustomResourceDefinition?

**Answer:**

A CustomResourceDefinition (CRD) extends the Kubernetes API with a new resource type.

For example, a platform team can define a custom resource named `Database`.

Users can then create custom objects:

```yaml
apiVersion: example.com/v1
kind: Database
metadata:
  name: application-db
spec:
  engine: mysql
  version: "8.0"
```

The CRD defines the schema and API behavior for the custom resource.

## 18. What is a Kubernetes Operator?

**Answer:**

An Operator is an application-specific controller that manages complex operational tasks through Kubernetes APIs.

It commonly combines:

- CRDs.
- Custom resources.
- Controllers.
- Reconciliation logic.

For example, a database Operator may automate database deployment, configuration, backups, and recovery.

## 19. What is the difference between a CRD and an Operator?

**Answer:**

A CRD defines a new Kubernetes API resource type.

An Operator provides controller logic that watches custom resources and manages the associated application lifecycle.

A CRD can exist without an Operator, but the custom resource will not automatically gain application-specific operational behavior unless a controller implements it.

## 20. How do you secure a Kubernetes cluster?

**Answer:**

Use multiple layers of security:

1. RBAC with least privilege.
2. NetworkPolicies.
3. Encryption at rest for Secrets.
4. TLS for control-plane communication.
5. Restricted API server access.
6. Pod Security Standards and admission policies.
7. Non-root containers where possible.
8. Read-only root filesystems where appropriate.
9. Image scanning and trusted registries.
10. Audit logging.
11. Regular upgrades and vulnerability management.
12. Restricted access to etcd and kubelet endpoints.

Security should be implemented across the control plane, nodes, workloads, networking, and supply chain.

## 21. What are Pod Security Standards?

**Answer:**

Pod Security Standards define security profiles for Pods:

- Privileged.
- Baseline.
- Restricted.

The built-in Pod Security Admission mechanism can enforce these standards at namespace level using labels.

PodSecurityPolicy is deprecated and removed from modern Kubernetes releases; it should not be used in new designs.

## 22. How do you prevent containers from running as root?

**Answer:**

Use a Pod or container security context.

Example:

```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 10001
  allowPrivilegeEscalation: false
  capabilities:
    drop:
      - ALL
  seccompProfile:
    type: RuntimeDefault
```

The container image must support the specified user and filesystem permissions.

## 23. How do you manage secrets securely in production?

**Answer:**

Use a combination of:

- Kubernetes Secrets.
- Encryption at rest.
- Strict RBAC.
- External secret managers.
- Secret rotation.
- Restricted access to environment variables and mounted files.
- Audit logging.

Integrations such as External Secrets Operator can synchronize values from external secret-management platforms.

Do not commit real credentials to Git repositories.

## 24. What is the difference between HPA and Cluster Autoscaler?

**Answer:**

HPA changes the number of Pods in a workload based on metrics.

Cluster Autoscaler changes the number of cluster nodes based on scheduling demand and node utilization.

For example:

1. Traffic increases.
2. HPA increases the requested Pod replicas.
3. New Pods cannot fit on existing nodes.
4. Cluster Autoscaler may add nodes.
5. Scheduler places the new Pods when capacity becomes available.

These systems solve different scaling problems.

## 25. How does Kubernetes handle node failure?

**Answer:**

The control plane detects that a node is no longer reporting healthy status.

The node can become NotReady, and workloads may be affected.

Depending on workload controllers and Pod tolerations, replacement Pods may be scheduled elsewhere.

The exact timing depends on node-monitoring settings, taints, tolerations, workload configuration, and available cluster capacity.

## 26. Explain Kubernetes high availability.

**Answer:**

A highly available Kubernetes cluster avoids relying on a single control-plane instance or infrastructure component.

Common design elements include:

- Multiple control-plane nodes.
- Load-balanced API server endpoints.
- Highly available etcd.
- Multiple worker nodes.
- Redundant networking and storage.
- Pod replicas distributed across failure domains.
- Monitoring and tested recovery procedures.

High availability must cover the application and its dependencies, not just the Kubernetes control plane.

## 27. How do you upgrade a Kubernetes cluster?

**Answer:**

A safe upgrade involves:

1. Review supported version skew and upgrade paths.
2. Read release notes.
3. Back up etcd.
4. Check API deprecations and workload compatibility.
5. Upgrade control-plane components using the supported process.
6. Upgrade worker nodes in a controlled sequence.
7. Validate cluster and application health.

For kubeadm clusters, use the kubeadm upgrade workflow and compatible package versions.

Avoid skipping unsupported minor-version upgrade steps.

## 28. What is the difference between `kubectl drain` and deleting a node?

**Answer:**

`kubectl drain` safely marks a node unschedulable and attempts to evict eligible workloads.

Deleting the Node API object removes the node's Kubernetes registration but does not itself perform a safe workload migration or shut down the underlying machine.

A node should be drained and its infrastructure handled according to the maintenance procedure.

## 29. What is a PDB and why is it important in production?

**Answer:**

A PodDisruptionBudget limits voluntary disruptions to an application's Pods.

For example:

```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: backend-pdb
spec:
  minAvailable: 2
  selector:
    matchLabels:
      app: backend
```

This requires at least two matching Pods to remain available during supported voluntary disruptions.

A PDB can block a drain operation if evicting a Pod would violate the budget.

It does not prevent involuntary failures or guarantee application availability.

## 30. How do you troubleshoot a Pod that is running but not receiving traffic?

**Answer:**

Use this sequence:

```bash
kubectl get pod -o wide
kubectl describe pod <pod-name>
kubectl get service <service-name>
kubectl describe service <service-name>
kubectl get endpointslices \
  -l kubernetes.io/service-name=<service-name>
```

Check:

1. Pod readiness.
2. Service selector.
3. Target port.
4. Application listening address.
5. NetworkPolicy.
6. DNS resolution.
7. Ingress configuration and controller.
8. CNI or node networking.

A Running Pod is not necessarily Ready or reachable.

## 31. A Pod is stuck in Pending. How do you troubleshoot it?

**Answer:**

Start with:

```bash
kubectl describe pod <pod-name>
kubectl get events --sort-by=.lastTimestamp
kubectl get nodes
kubectl describe nodes
kubectl get pvc -A
```

Check:

- Insufficient requested CPU or memory.
- Node selectors and affinity.
- Untolerated taints.
- Unbound PVCs.
- Storage provisioning.
- Pod topology constraints.
- Node availability.

Use the scheduler events to identify the actual scheduling failure.

## 32. A Pod is repeatedly getting OOMKilled. How do you troubleshoot it?

**Answer:**

Check:

```bash
kubectl describe pod <pod-name>
kubectl get pod <pod-name> -o yaml
kubectl top pod <pod-name>
```

Investigate:

- Container memory limit.
- Application memory consumption.
- Memory leaks.
- Workload spikes.
- JVM or runtime heap configuration.
- Sidecar memory usage.

Possible solutions include fixing the application leak, optimizing memory usage, and adjusting requests and limits based on measured consumption.

Do not increase memory limits without investigating the reason.

## 33. Your application is slow even though CPU usage is low. What would you investigate?

**Answer:**

Low CPU usage does not mean the application is healthy.

Investigate:

- Memory pressure.
- Disk I/O latency.
- Network latency.
- Database response time.
- Connection pool exhaustion.
- External API latency.
- Thread or worker exhaustion.
- CPU throttling.
- Application logs and traces.

Use metrics, logs, and distributed tracing to identify where requests are spending time.

## 34. How would you troubleshoot DNS failures inside Kubernetes?

**Answer:**

Start with:

```bash
kubectl get pods -n kube-system
kubectl get service -n kube-system
kubectl get endpointslices -n kube-system
```

Run DNS tests from a temporary Pod:

```bash
kubectl run dns-test \
  --image=busybox:stable \
  --restart=Never \
  --command -- sleep 3600

kubectl exec dns-test -- nslookup kubernetes.default
```

Investigate:

- CoreDNS health.
- DNS Service configuration.
- Pod resolver configuration.
- NetworkPolicy.
- CNI connectivity.
- DNS upstream configuration.

Clean up:

```bash
kubectl delete pod dns-test
```

## 35. How do you troubleshoot a PVC stuck in Pending?

**Answer:**

Check:

```bash
kubectl get pvc -A
kubectl describe pvc <pvc-name>
kubectl get pv
kubectl get storageclass
kubectl get pods -A
```

Investigate:

- Missing or incorrect StorageClass.
- Storage provisioner failure.
- Unsupported access mode.
- Insufficient capacity.
- Topology restrictions.
- Volume binding mode.

For `WaitForFirstConsumer`, a PVC may wait for a consuming Pod to be scheduled before provisioning or binding completes.

## 36. How would you deploy an application without downtime?

**Answer:**

Use a controlled deployment strategy:

1. Run multiple application replicas.
2. Configure readiness and startup probes correctly.
3. Use RollingUpdate with appropriate surge and unavailable settings.
4. Ensure the application handles SIGTERM and graceful shutdown.
5. Maintain sufficient capacity.
6. Use a PDB for voluntary disruptions where appropriate.
7. Monitor error rates and latency during rollout.

A rolling update alone does not guarantee zero downtime.

## 37. How would you design a production Kubernetes deployment for a microservices application?

**Answer:**

A production design should include:

- Separate Deployments for independent services.
- ClusterIP Services for internal communication.
- Ingress or Gateway API for external traffic.
- ConfigMaps and secure secret management.
- Resource requests and limits.
- Liveness, readiness, and startup probes.
- Horizontal autoscaling where appropriate.
- NetworkPolicies.
- RBAC and service accounts.
- Persistent storage for stateful components.
- Monitoring, logging, and tracing.
- CI/CD and GitOps.
- Backups and disaster recovery.

Database architecture should be designed separately rather than assuming a Deployment alone provides database high availability.

## 38. Explain how Argo CD works.

**Answer:**

Argo CD is a GitOps continuous delivery tool for Kubernetes.

It monitors Git repositories and compares the desired manifests with live cluster resources.

When differences are detected, it can display drift and, when configured, synchronize the cluster with Git.

Typical workflow:

1. Developer pushes application code.
2. CI builds and tests the application.
3. CI publishes the container image.
4. CI updates the GitOps repository.
5. Argo CD detects the change.
6. Argo CD applies the desired configuration.
7. The cluster reconciles toward the new state.

## 39. What is the difference between CI and CD in Kubernetes?

**Answer:**

Continuous Integration focuses on integrating, building, and testing code.

Continuous Delivery or Deployment automates the release and deployment process.

Example:

- Jenkins builds and tests an application image.
- The image is pushed to a registry.
- The GitOps repository is updated with the new image tag.
- Argo CD deploys the change to Kubernetes.

## 40. How do you manage Kubernetes configuration across dev, staging, and production?

**Answer:**

Use reusable base configurations with environment-specific overlays or values.

Common tools:

- Kustomize.
- Helm.
- GitOps repositories.

Keep environment-specific settings such as replica counts, resource limits, hostnames, and storage classes separate.

Secrets should be supplied through secure secret-management integrations rather than committed as plaintext values.

## 41. How would you perform disaster recovery for a Kubernetes cluster?

**Answer:**

A disaster recovery plan should include:

1. etcd backups for self-managed clusters.
2. Backups of persistent application data.
3. Version-controlled manifests and configuration.
4. Recovery procedures for control-plane components.
5. Storage and database restore procedures.
6. DNS and load-balancer recovery.
7. Documented recovery time and recovery point objectives.
8. Regular restore drills.

An etcd snapshot alone is not a complete application disaster recovery strategy because it does not necessarily back up external storage data.

## 42. What is the difference between a liveness probe failure and readiness probe failure?

**Answer:**

A liveness probe failure can cause Kubernetes to restart the container after the configured failure threshold is reached.

A readiness probe failure marks the Pod as not ready, removing it from eligible Service traffic.

A readiness check should indicate whether the application can serve requests. A liveness check should identify whether restarting the container is likely to help.

## 43. How would you handle a Kubernetes cluster with insufficient resources?

**Answer:**

Investigate:

```bash
kubectl top nodes
kubectl top pods -A
kubectl describe nodes
kubectl get pods -A
```

Then:

- Review resource requests and limits.
- Identify inefficient or unused workloads.
- Check Pod scheduling constraints.
- Scale workloads appropriately.
- Add node capacity if required.
- Use autoscaling where supported.
- Review workload priorities and quotas.

Do not simply lower requests without understanding actual application requirements.

## 44. How do you detect and handle configuration drift?

**Answer:**

Configuration drift occurs when live infrastructure differs from the intended configuration.

GitOps tools such as Argo CD can detect differences between Git and the cluster.

A good workflow is:

1. Keep desired configuration in Git.
2. Review all changes through pull requests.
3. Detect unexpected live changes.
4. Reconcile through the approved deployment process.
5. Restrict unauthorized manual changes using RBAC.

## 45. What is the difference between Kubernetes readiness and application availability?

**Answer:**

Readiness is a Pod-level signal indicating whether the Pod should receive Service traffic.

Application availability is a broader measure of whether users can successfully use the service.

A Pod can be Ready while the overall application is unavailable because of database failures, dependency outages, bad routing, or other problems.

Production monitoring should measure user-facing service health in addition to Pod readiness.

## 46. How would you troubleshoot a failed Kubernetes rollout?

**Answer:**

Run:

```bash
kubectl rollout status deployment/<deployment-name>
kubectl rollout history deployment/<deployment-name>
kubectl describe deployment <deployment-name>
kubectl get pods -o wide
kubectl get events --sort-by=.lastTimestamp
```

Inspect the new Pods and their logs.

Common causes:

- Invalid image.
- Failed readiness probes.
- Insufficient resources.
- Configuration errors.
- Image registry authentication failures.
- Scheduling constraints.

If necessary, roll back:

```bash
kubectl rollout undo deployment/<deployment-name>
```

Verify application health after rollback.

## 47. What is API version compatibility in Kubernetes?

**Answer:**

Kubernetes resources are exposed through versioned APIs such as `apps/v1` and `networking.k8s.io/v1`.

An API version can be deprecated and eventually removed.

Before upgrading a cluster, check:

- Deprecated API usage.
- Supported API versions.
- Custom resource compatibility.
- Helm chart compatibility.
- Operator compatibility.

Use supported API versions and validate manifests against the target cluster.

## 48. What is the difference between a Kubernetes Secret and an external secret manager?

**Answer:**

A Kubernetes Secret is stored as a Kubernetes API resource and can be mounted or exposed to workloads.

An external secret manager stores and manages credentials outside the cluster.

External systems can provide centralized rotation, access policies, auditing, and integration with cloud identities.

An integration controller can synchronize selected external values into Kubernetes Secrets when required.

## 49. What is a service mesh?

**Answer:**

A service mesh provides infrastructure for managing service-to-service communication.

Depending on the implementation, it can provide:

- Mutual TLS.
- Traffic management.
- Observability.
- Retries and timeouts.
- Traffic splitting.
- Policy enforcement.

Examples include Istio and Linkerd.

A service mesh adds operational complexity, so it should be introduced when its capabilities justify that complexity.

## 50. How would you explain Kubernetes architecture and troubleshooting in a real interview?

**Answer:**

Start with the control plane and worker-node architecture, then explain the workload lifecycle.

For a practical scenario, describe how you would investigate the problem systematically:

1. Identify the affected resource.
2. Inspect its current state.
3. Check events and logs.
4. Determine the failing layer.
5. Verify dependencies such as networking and storage.
6. Apply the smallest safe fix.
7. Validate recovery.
8. Add preventive monitoring or automation.

Use actual project examples whenever possible. Explain what you implemented, what failed, how you investigated it, and how you verified the fix.

---

## Final Advanced Interview Revision

Before attending a Kubernetes interview, make sure you can explain these topics without referring to notes:

- Pod creation lifecycle.
- Control plane components.
- etcd and quorum.
- Scheduler filtering and scoring.
- Reconciliation loops.
- CNI, CSI, and CRI.
- Service networking and DNS.
- Admission controllers.
- CRDs and Operators.
- RBAC and workload security.
- HPA and Cluster Autoscaler.
- Cluster upgrades and backups.
- GitOps with Argo CD.
- Production troubleshooting.
- Disaster recovery and high availability.

**Interview tip:** When asked a difficult question, explain the concept first, then describe the internal workflow, provide a practical example, and finish with the operational considerations. This demonstrates understanding rather than memorization.