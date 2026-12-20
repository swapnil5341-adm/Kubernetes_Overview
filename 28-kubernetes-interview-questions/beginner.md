# Beginner Kubernetes Interview Questions

This file covers Kubernetes fundamentals, architecture, core objects, and basic commands.

## 1. What is Kubernetes?

**Answer:**

Kubernetes is an open-source container orchestration platform used to deploy, manage, scale, and maintain containerized applications.

It automates tasks such as:

- Container scheduling.
- Application scaling.
- Service discovery and load balancing.
- Self-healing.
- Rolling updates and rollbacks.
- Configuration and secret management.

For example, instead of manually starting five application containers on different servers, Kubernetes can maintain five desired Pod replicas automatically.

## 2. Why do we need Kubernetes?

**Answer:**

Managing containers manually becomes difficult as applications grow.

Kubernetes helps solve:

- Container scheduling across multiple nodes.
- Automatic recovery when containers fail.
- Scaling based on demand.
- Internal service communication.
- Application deployment and updates.
- Resource allocation and workload isolation.

Docker runs containers, while Kubernetes orchestrates containerized workloads across a cluster.

## 3. What is a Kubernetes cluster?

**Answer:**

A Kubernetes cluster is a collection of machines called nodes that work together to run containerized applications.

It consists of:

1. Control plane – manages cluster state and decisions.
2. Worker nodes – run application workloads.

The control plane manages the cluster, while worker nodes execute Pods.

## 4. What is the difference between the control plane and worker node?

**Answer:**

The control plane manages the cluster, while worker nodes execute application workloads.

Control plane components include:

- kube-apiserver.
- etcd.
- kube-scheduler.
- kube-controller-manager.
- cloud-controller-manager, when applicable.

Worker node components include:

- kubelet.
- Container runtime.
- kube-proxy, where deployed.

## 5. What is a Pod?

**Answer:**

A Pod is the smallest deployable unit in Kubernetes.

A Pod can contain one or multiple containers that share:

- Network namespace and Pod IP.
- Port space.
- Volumes attached to the Pod.

Containers in the same Pod can communicate using `localhost`.

In most application deployments, one main application container per Pod is the common pattern.

## 6. Can a Pod contain multiple containers?

**Answer:**

Yes. A Pod can contain multiple tightly coupled containers.

Common patterns include:

- Sidecar: provides supporting functionality such as log shipping.
- Ambassador: handles communication through a proxy.
- Adapter: transforms output into a required format.

For example, an application container and a log-collection sidecar may share a volume.

## 7. What is a Node?

**Answer:**

A Node is a physical or virtual machine that runs Kubernetes workloads.

A node provides:

- CPU and memory.
- Container runtime.
- kubelet.
- Networking.
- Storage connectivity.

Nodes are registered with and managed by the Kubernetes control plane.

## 8. What is kubelet?

**Answer:**

kubelet is the node-level agent that ensures containers described in assigned Pod specifications are running.

Its responsibilities include:

- Communicating with the API server.
- Managing Pod lifecycle through the container runtime.
- Executing configured health probes.
- Reporting node and Pod status.

kubelet does not independently schedule Pods.

## 9. What is kube-proxy?

**Answer:**

kube-proxy implements Service networking on nodes in many Kubernetes installations.

It watches Service and EndpointSlice information and configures network forwarding rules, commonly using iptables or IPVS where supported.

Some Kubernetes networking implementations replace kube-proxy with their own data plane, so kube-proxy is not mandatory in every cluster.

## 10. What is etcd?

**Answer:**

etcd is a distributed key-value store used by Kubernetes to persist cluster state.

It stores information such as:

- Kubernetes objects.
- Configuration.
- Secrets.
- Resource metadata.
- Cluster state.

etcd is critical to the control plane. Backups and access controls are important for production clusters.

## 11. What is kube-apiserver?

**Answer:**

kube-apiserver is the central API entry point for Kubernetes.

Users and components communicate with the API server to create, retrieve, update, and delete Kubernetes resources.

It handles authentication, authorization, admission control, validation, and persistence of accepted changes.

## 12. What is kube-scheduler?

**Answer:**

The scheduler selects a suitable node for a newly created, unscheduled Pod.

It evaluates factors such as:

- Available resources.
- Node selectors.
- Affinity and anti-affinity.
- Taints and tolerations.
- Pod topology constraints.
- Scheduling policies.

The scheduler assigns a node; kubelet on that node then works to start the Pod.

## 13. What is a ReplicaSet?

**Answer:**

A ReplicaSet ensures that a specified number of Pod replicas are running.

For example, if the desired replica count is three and one Pod is deleted, the ReplicaSet creates another Pod to restore the desired count.

Deployments usually manage ReplicaSets for application rollout and rollback.

## 14. What is a Deployment?

**Answer:**

A Deployment manages stateless application Pods through ReplicaSets.

It supports:

- Scaling.
- Rolling updates.
- Rollbacks.
- Declarative updates.
- Replica management.

Example:

```bash
kubectl create deployment nginx --image=nginx:stable
kubectl scale deployment nginx --replicas=3
kubectl get deployments
```

## 15. What is the difference between a Pod and a Deployment?

**Answer:**

A Pod is the actual execution unit containing containers.

A Deployment is a higher-level controller that manages the desired number and versions of Pods.

A standalone Pod does not automatically recreate itself if deleted. A Deployment manages replacement Pods through its ReplicaSet.

## 16. What is a Kubernetes Service?

**Answer:**

A Service provides a stable network endpoint for accessing a group of Pods.

Pod IP addresses can change when Pods are recreated. A Service provides a stable virtual IP and DNS name.

It selects Pods using labels and selectors and routes traffic to eligible endpoints.

## 17. Explain the types of Kubernetes Services.

**Answer:**

Common Service types are:

- **ClusterIP:** Exposes a Service internally within the cluster.
- **NodePort:** Exposes a Service through a port on cluster nodes.
- **LoadBalancer:** Requests an external load balancer through a supported integration.
- **ExternalName:** Maps a Service name to an external DNS name using a CNAME.

ClusterIP is the default Service type.

## 18. What is a Namespace?

**Answer:**

A Namespace provides a logical partition within a Kubernetes cluster.

It helps organize and isolate resources.

Examples:

```bash
kubectl create namespace development
kubectl create namespace production
kubectl get namespaces
kubectl get pods -n development
```

Namespaces are useful for access control, resource quotas, and organizing environments, but they do not provide complete security isolation by themselves.

## 19. What are labels and selectors?

**Answer:**

Labels are key-value pairs attached to Kubernetes objects.

Selectors identify objects based on their labels.

Example:

```yaml
metadata:
  labels:
    app: nginx
    environment: production
```

A Service can select these Pods using:

```yaml
selector:
  app: nginx
```

Selectors connect Services and controllers to the resources they manage.

## 20. What is a ConfigMap?

**Answer:**

A ConfigMap stores non-confidential configuration data as key-value pairs.

It can provide configuration to Pods through environment variables, command arguments, or mounted files.

Example:

```bash
kubectl create configmap app-config \
  --from-literal=APP_ENV=production
```

ConfigMaps should not contain passwords or sensitive credentials.

## 21. What is a Secret?

**Answer:**

A Secret stores sensitive configuration such as passwords, tokens, and certificates.

Kubernetes Secret values are commonly represented using Base64 encoding. Base64 is not encryption.

For production, configure encryption at rest, restrict RBAC access, and consider external secret-management systems.

## 22. What is the difference between ConfigMap and Secret?

**Answer:**

ConfigMaps store non-sensitive configuration, while Secrets are intended for sensitive data.

Both can be consumed through environment variables or mounted volumes.

Secrets require additional security controls because their contents may include credentials. Neither should be treated as automatically secure simply because it is stored in Kubernetes.

## 23. What is the difference between `kubectl apply` and `kubectl create`?

**Answer:**

`kubectl create` creates resources and generally fails if the resource already exists.

`kubectl apply` applies a declarative configuration and is designed for repeated updates.

Example:

```bash
kubectl create -f deployment.yaml
kubectl apply -f deployment.yaml
```

For Git-managed infrastructure, declarative apply workflows are commonly preferred.

## 24. How do you list all Pods in a cluster?

**Answer:**

```bash
kubectl get pods -A
```

To list Pods in a specific namespace:

```bash
kubectl get pods -n production
```

For additional node and IP details:

```bash
kubectl get pods -A -o wide
```

## 25. How do you check the logs of a Pod?

**Answer:**

```bash
kubectl logs <pod-name>
```

For a specific container in a multi-container Pod:

```bash
kubectl logs <pod-name> -c <container-name>
```

For logs from the previous crashed container:

```bash
kubectl logs <pod-name> --previous
```

## 26. What is the difference between `describe` and `logs`?

**Answer:**

`kubectl describe` provides resource details, status, conditions, and events.

`kubectl logs` shows output written by a container to stdout and stderr.

Example:

```bash
kubectl describe pod nginx
kubectl logs nginx
```

Use `describe` to investigate scheduling and lifecycle events; use logs to investigate application behavior.

## 27. What are Kubernetes manifests?

**Answer:**

A manifest is a YAML or JSON file that describes the desired configuration of a Kubernetes resource.

Common fields include:

- `apiVersion`: API version.
- `kind`: Resource type.
- `metadata`: Name, namespace, labels, and annotations.
- `spec`: Desired configuration.

Example:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx
spec:
  containers:
    - name: nginx
      image: nginx:stable
```

## 28. What is the difference between `spec` and `status`?

**Answer:**

`spec` represents the desired configuration of an object.

`status` represents its observed state.

For example, a Deployment may specify three replicas in `spec`, while its status shows that only two are currently available.

Kubernetes controllers continuously work to reconcile observed state with desired state.

## 29. What is self-healing in Kubernetes?

**Answer:**

Self-healing is Kubernetes' ability to restore workloads toward their desired state.

Examples:

- Restarting containers according to restart policy and probe behavior.
- Recreating Pods managed by controllers.
- Replacing Pods after node failures when appropriate.
- Maintaining the requested replica count.

Self-healing does not guarantee application correctness or prevent every outage.

## 30. What is the difference between Docker and Kubernetes?

**Answer:**

Docker is a platform and tool ecosystem for building and running containers.

Kubernetes is an orchestration system for managing containerized workloads across a cluster.

Docker-compatible images can run in Kubernetes through a supported container runtime. Kubernetes does not require Docker Engine; modern clusters commonly use containerd or CRI-O.

## 31. What is a container runtime?

**Answer:**

A container runtime is responsible for running containers.

Examples include:

- containerd.
- CRI-O.

Kubernetes communicates with compatible runtimes through the Container Runtime Interface (CRI).

## 32. What is a rolling update?

**Answer:**

A rolling update gradually replaces old application Pods with new ones.

It helps deploy a new version without terminating every old Pod simultaneously.

Deployment strategy settings such as `maxSurge` and `maxUnavailable` control the rollout behavior.

## 33. How do you scale a Deployment?

**Answer:**

Use:

```bash
kubectl scale deployment nginx --replicas=5
```

Verify:

```bash
kubectl get deployment nginx
kubectl get pods -o wide
```

This manually changes the desired replica count. HPA can automate scaling based on metrics.

## 34. What is the difference between `kubectl get` and `kubectl describe`?

**Answer:**

`kubectl get` displays a resource summary.

`kubectl describe` displays detailed information, including conditions, configuration, and events.

For troubleshooting, it is common to start with `get` and then inspect the affected resource using `describe`.

## 35. What is a Kubernetes control loop?

**Answer:**

A control loop continuously compares the desired state with the observed state and takes action to reduce the difference.

For example, a Deployment controller sees that three replicas are desired but only two exist, so it works to create another replica.

This reconciliation process is fundamental to Kubernetes automation.