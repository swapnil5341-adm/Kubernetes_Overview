# 02 - Kubernetes Architecture

## 1. Introduction to Kubernetes Architecture

Kubernetes follows a distributed architecture consisting of multiple components that work together to manage containerized applications.

A Kubernetes cluster is divided into two major parts:

1. Control Plane
2. Worker Nodes

The Control Plane manages and controls the cluster, while Worker Nodes execute application workloads.

### High-Level Architecture

```text
                  Kubernetes Cluster
                         |
          +--------------+--------------+
          |                             |
     CONTROL PLANE                 WORKER NODES
          |                             |
    +-------------+              +-------------+
    | API Server  |              |   Kubelet   |
    +-------------+              +-------------+
    |    etcd     |              | Kube-Proxy  |
    +-------------+              +-------------+
    |  Scheduler  |              | Container   |
    +-------------+              | Runtime     |
    | Controller  |              +-------------+
    | Manager     |              |    Pods     |
    +-------------+              +-------------+
```

### Component Responsibilities

| Component | Responsibility |
|---|---|
| API Server | Entry point for Kubernetes API requests |
| etcd | Stores cluster state and configuration |
| Scheduler | Assigns Pods to suitable nodes |
| Controller Manager | Runs controllers to maintain desired state |
| Kubelet | Manages Pods on individual worker nodes |
| Kube-proxy | Implements Service networking rules, where used |
| Container Runtime | Runs containers |
 
---

## 2. Control Plane

The Control Plane is responsible for managing the overall Kubernetes cluster.

It makes decisions about:
- Which node should run a Pod.
- How many application replicas should run.
- Whether the cluster is maintaining the desired state.
- How cluster resources are managed.
- How API requests are processed.

The Control Plane consists of the following major components:

1. kube-apiserver
2. etcd
3. kube-scheduler
4. kube-controller-manager
5. cloud-controller-manager (optional)

### 2.1 kube-apiserver

The API Server is the central communication point of a Kubernetes cluster.

All requests to create, update, delete, or retrieve Kubernetes resources are processed through the API Server.

For example, when you execute:

```bash
kubectl get pods
```

The following happens:

1. kubectl sends an API request.
2. API Server receives the request.
3. API Server authenticates and authorizes the request.
4. It processes applicable admission controls.
5. It retrieves the requested information from the cluster's data store.
6. It returns the response to kubectl.

Similarly, when you execute:

```bash
kubectl apply -f deployment.yaml
```

The API Server processes the deployment creation or update request.

**Important responsibilities:**

- Exposes the Kubernetes REST API.
- Handles authentication.
- Handles authorization.
- Performs admission control.
- Validates API objects.
- Coordinates access to cluster state.

### 2.2 etcd

etcd is a distributed, consistent key-value database used by Kubernetes to store cluster state and configuration.

It stores information such as:

- Nodes
- Pods
- Deployments
- ConfigMaps
- Secrets
- Services
- Namespaces
- Cluster configuration and metadata

Example:

When you create a Deployment with three replicas, Kubernetes stores the relevant desired state in etcd through the API Server.

The Control Plane uses this information to coordinate cluster operations.

**Important points:**

- etcd is the primary backing store for Kubernetes cluster data.
- It uses the Raft consensus algorithm.
- It provides consistency across its members.
- It is critical for cluster operation.
- Regular backups are important.

Useful commands:

```bash
# Check etcd Pod
kubectl get pods -n kube-system | grep etcd

# View etcd Pod details
kubectl describe pod etcd-<control-plane-node> \
  -n kube-system
```

**Note:** In a kubeadm cluster, etcd commonly runs as a static Pod on the control-plane node. Managed Kubernetes providers generally manage the control-plane datastore themselves.

### 2.3 kube-scheduler

The Scheduler is responsible for selecting a suitable worker node for newly created Pods that have not yet been assigned to a node.

It evaluates several factors:

- Available CPU resources.
- Available memory.
- Node selectors.
- Node affinity and anti-affinity.
- Taints and tolerations.
- Scheduling constraints.

Example:

Suppose your cluster has three worker nodes:

| Node | Available CPU | Available Memory |
|---|---:|---:|
| Worker-1 | 2 CPU | 4 GB |
| Worker-2 | 4 CPU | 8 GB |
| Worker-3 | 1 CPU | 2 GB |

You deploy an application requiring:

```yaml
resources:
  requests:
    cpu: "1"
    memory: "2Gi"
```

The Scheduler evaluates the available resources and other scheduling constraints before selecting an eligible node.

**Important:** The Scheduler selects a node. It does not directly start containers.

Useful command:

```bash
kubectl describe pod <pod-name>
```

Check the Events section to understand scheduling decisions and failures.

### 2.4 kube-controller-manager

The Controller Manager runs multiple controllers that continuously monitor cluster state.

A controller compares:

- Desired state
- Actual state

If the actual state does not match the desired state, the controller takes corrective action.

Example:

You create a Deployment with three replicas.

```yaml
spec:
  replicas: 3
```

Suppose one Pod crashes.

The relevant controllers detect that the desired number of replicas is not maintained and work to restore it.

Common controllers include:

| Controller | Responsibility |
|---|---|
| Node Controller | Monitors node health |
| Deployment Controller | Manages Deployment state |
| ReplicaSet Controller | Maintains desired Pod replicas |
| Job Controller | Manages Jobs |
| Namespace Controller | Handles namespace lifecycle |
| Service Account Controller | Manages ServiceAccount-related resources |

**Key concept:** Controllers implement Kubernetes reconciliation loops.

### 2.5 cloud-controller-manager

The Cloud Controller Manager integrates Kubernetes with supported cloud-provider infrastructure.

It is optional and primarily relevant when Kubernetes runs on cloud infrastructure.

Responsibilities may include:

- Managing cloud load balancers.
- Integrating cloud networking.
- Managing cloud-related node information.
- Integrating cloud storage and infrastructure services through supported controllers and integrations.

Example:

When you create a Service of type LoadBalancer on AWS EKS, cloud-provider integration can provision an external load balancer.

The exact implementation depends on the installed cloud integrations.

---

## 3. Worker Nodes

Worker Nodes are the machines responsible for running application workloads.

A Kubernetes cluster can have one or multiple Worker Nodes.

Each Worker Node typically contains:

1. kubelet
2. kube-proxy (where deployed)
3. Container Runtime
4. Pods

### 3.1 kubelet

Kubelet is an agent that runs on every Kubernetes node.

Its main responsibility is to ensure that Pods assigned to its node are running according to their specifications.

Responsibilities:

- Communicates with the API Server.
- Receives information about assigned workloads.
- Ensures required containers are running.
- Monitors Pod and container health.
- Reports node and Pod status.
- Coordinates with the container runtime through CRI.

Example:

When a Pod is assigned to Worker-1, kubelet on Worker-1 ensures that the Pod is created and its containers are running.

Useful commands:

```bash
# Check kubelet service
systemctl status kubelet

# Restart kubelet
sudo systemctl restart kubelet

# View kubelet logs
sudo journalctl -u kubelet -f

# Enable kubelet at boot
sudo systemctl enable kubelet
```

### 3.2 kube-proxy

Kube-proxy is a network component that implements Kubernetes Service networking behavior on nodes.

It uses mechanisms such as iptables or IPVS, depending on configuration and environment.

Responsibilities:

- Implements Service virtual IP forwarding.
- Helps route traffic to backend Pods.
- Supports Service networking behavior.

Example:

You have three Nginx Pods:

```text
nginx-pod-1
nginx-pod-2
nginx-pod-3
```

You create a ClusterIP Service.

The Service provides a stable virtual IP and DNS name.

Kube-proxy implements the node-level traffic forwarding rules that direct traffic towards eligible backend endpoints.

**Important:** kube-proxy is not mandatory in every Kubernetes networking implementation. Some CNI solutions can replace its Service proxy functionality.

Useful commands:

```bash
# Check kube-proxy Pods
kubectl get pods -n kube-system | grep kube-proxy

# Describe kube-proxy
kubectl describe pod <kube-proxy-pod> -n kube-system
```

### 3.3 Container Runtime

The Container Runtime is responsible for running containers on Kubernetes nodes.

Kubernetes communicates with the runtime through the Container Runtime Interface (CRI).

Common container runtimes include:

- containerd
- CRI-O

Responsibilities:

- Pull container images.
- Create containers.
- Start and stop containers.
- Manage container execution.
- Handle container lifecycle operations.

**Important:** Docker Engine is not directly used as the Kubernetes container runtime in modern Kubernetes. Kubernetes removed its built-in dockershim integration in version 1.24.

Docker-built images remain compatible with containerd and other OCI-compatible runtimes.

### 3.4 Pods

A Pod is the smallest deployable unit in Kubernetes.

A Pod can contain one or multiple containers that share networking and can share storage volumes.

Example:

```text
Worker Node
    |
    +---------------------+
    |                     |
    |      Pod-1          |
    |  +--------------+   |
    |  | Nginx        |   |
    |  +--------------+   |
    |                     |
    +---------------------+
    |
    +---------------------+
    |                     |
    |      Pod-2          |
    |  +--------------+   |
    |  | Node.js       |   |
    |  +--------------+   |
    |                     |
    +---------------------+
```

Each Pod receives its own network identity, and containers inside the same Pod share the Pod's network namespace.

---

## 4. Kubernetes Cluster Architecture - Complete View

```text
                    ADMINISTRATOR
                          |
                        kubectl
                          |
                          v
               +----------------------+
               |     CONTROL PLANE    |
               |                      |
               |   +--------------+   |
               |   | API Server   |   |
               |   +--------------+   |
               |          |           |
               |   +--------------+   |
               |   |     etcd     |   |
               |   +--------------+   |
               |                      |
               |   +--------------+   |
               |   |  Scheduler   |   |
               |   +--------------+   |
               |                      |
               |   +--------------+   |
               |   | Controller    |  |
               |   | Manager       |  |
               |   +--------------+   |
               +----------------------+
                          |
                  Cluster Communication
                          |
          +---------------+---------------+
          |                               |
          v                               v
    +-------------+                 +-------------+
    |  WORKER-1   |                 |  WORKER-2   |
    |             |                 |             |
    |  kubelet    |                 |  kubelet    |
    |  kube-proxy |                 |  kube-proxy |
    |  containerd |                 |  containerd |
    |             |                 |             |
    |  +-------+  |                 |  +-------+  |
    |  | Pod-1 |  |                 |  | Pod-3 |  |
    |  +-------+  |                 |  +-------+  |
    |             |                 |             |
    |  +-------+  |                 |  +-------+  |
    |  | Pod-2 |  |                 |  | Pod-4 |  |
    |  +-------+  |                 |  +-------+  |
    +-------------+                 +-------------+
```

Note: This is a logical architecture diagram. Actual component deployment and communication paths depend on the cluster distribution and networking implementation.

---

## 5. How Kubernetes Components Communicate

Let's understand the internal workflow when you deploy an application.

Suppose you execute:

```bash
kubectl apply -f nginx-deployment.yaml
```

The following operations happen:

### Step 1: kubectl sends the request

kubectl communicates with the Kubernetes API Server.

### Step 2: API Server processes the request

The API Server performs authentication, authorization, admission processing, and validation.

### Step 3: Desired state is stored

The Deployment configuration is persisted in etcd.

### Step 4: Controller Manager detects the Deployment

The Deployment Controller observes the new Deployment and creates the required ReplicaSet.

### Step 5: ReplicaSet Controller creates Pods

The ReplicaSet Controller creates the required number of Pod objects.

### Step 6: Scheduler selects a Worker Node

The Scheduler identifies an eligible node for each unscheduled Pod and records the scheduling decision through the API Server.

### Step 7: Kubelet receives the assignment

The kubelet on the selected Worker Node observes that the Pod has been assigned to its node.

### Step 8: Container Runtime starts the containers

Kubelet instructs the container runtime through CRI to pull images and create and start the containers.

### Step 9: Status is reported

Kubelet reports Pod and node status through the API Server.

### Step 10: Controllers continue monitoring

Kubernetes continues reconciling the actual state with the desired state.

**Important:** These components communicate through APIs and controllers. The workflow is asynchronous, not a single synchronous chain of operations.

---

## 6. Static Pods in Kubernetes

Static Pods are managed directly by kubelet using manifest files stored on the node.

Unlike normal Pods, they are not created by a Deployment or ReplicaSet controller.

In kubeadm clusters, several Control Plane components commonly run as static Pods.

Examples:

- kube-apiserver
- kube-controller-manager
- kube-scheduler
- etcd (when using stacked etcd)

Default manifest directory in kubeadm installations:

```bash
/etc/kubernetes/manifests/
```

Useful commands:

```bash
# List static Pod manifests
ls -l /etc/kubernetes/manifests/

# Check Control Plane Pods
kubectl get pods -n kube-system -o wide
```

**Important:** Static Pods are managed locally by kubelet. The API Server can show mirror Pod objects representing them, but those mirror objects do not manage the actual static Pods.

---

## 7. Control Plane vs Worker Node

| Feature | Control Plane | Worker Node |
|---|---|---|
| Main purpose | Manages the cluster | Runs application workloads |
| API Server | Yes | No |
| etcd | Usually on self-managed clusters | No |
| Scheduler | Yes | No |
| Controller Manager | Yes | No |
| kubelet | Yes | Yes |
| Container Runtime | Usually yes | Yes |
| kube-proxy | May be deployed | May be deployed |
| Application Pods | Possible, depending on scheduling configuration | Yes |

A control-plane node can also run application workloads if its scheduling restrictions are removed.

---

## 8. Important Kubernetes Architecture Ports

Understanding Kubernetes ports is important for cluster administration and troubleshooting.

| Component | Port | Protocol | Purpose |
|---|---:|---|---|
| kube-apiserver | 6443 | TCP | Kubernetes API |
| etcd | 2379 | TCP | Client communication |
| etcd | 2380 | TCP | Peer communication |
| kubelet | 10250 | TCP | Kubelet API |
| kube-scheduler | 10259 | TCP | Secure health and metrics endpoint |
| kube-controller-manager | 10257 | TCP | Secure health and metrics endpoint |
| kube-proxy | 10256 | TCP | Health and metrics endpoint, depending on configuration |

**Important:** These are common default ports. Actual ports and exposure depend on cluster configuration.

Useful command:

```bash
# Check listening ports
sudo ss -tulnp

# Check API Server port
sudo ss -tulnp | grep 6443
```

For firewall configuration, refer to the actual cluster topology and Kubernetes networking requirements.

---

## 9. Practical Lab - Explore Kubernetes Architecture

If you already have a running Kubernetes cluster, execute these commands to understand the architecture.

### 9.1 Check Cluster Information

```bash
kubectl cluster-info
```

### 9.2 Check Nodes

```bash
kubectl get nodes -o wide
```

### 9.3 Check System Pods

```bash
kubectl get pods -n kube-system -o wide
```

### 9.4 Check All Namespaces

```bash
kubectl get namespaces
```

### 9.5 Check API Resources

```bash
kubectl api-resources
```

### 9.6 Check API Server Version

```bash
kubectl version
```

### 9.7 Check Node Details

```bash
kubectl describe node <node-name>
```

### 9.8 Check kube-system Components

```bash
kubectl get all -n kube-system
```

Note: `kubectl get all` does not literally show every resource type in the namespace.

### 9.9 Check kubelet Service

Run this command directly on a Kubernetes node:

```bash
sudo systemctl status kubelet
```

### 9.10 Check Container Runtime

```bash
sudo crictl info
```

The `crictl` utility must be installed and configured to communicate with the runtime endpoint.

---

## 10. Common Kubernetes Architecture Troubleshooting

| Problem | Possible Cause | What to Check |
|---|---|---|
| kubectl connection refused | API Server unavailable or wrong endpoint | API Server and kubeconfig |
| Node NotReady | Kubelet or networking problem | kubelet logs and CNI |
| Pod Pending | Scheduling constraints or insufficient resources | Scheduler events |
| Pod stuck in ContainerCreating | Runtime, networking or volume problem | kubelet and Pod events |
| Control Plane unavailable | API Server or etcd problem | Control Plane logs and etcd health |
| ImagePullBackOff | Image name, registry or authentication issue | Pod events and image access |
| Service not reachable | Service, endpoints or networking problem | Service, EndpointSlices and CNI |
| kubelet not running | Configuration or runtime issue | systemctl and journalctl |

### Useful troubleshooting commands

```bash
# Check node status
kubectl get nodes

# Check system Pods
kubectl get pods -n kube-system

# Check Pod events
kubectl describe pod <pod-name>

# View kubelet logs
sudo journalctl -u kubelet -f

# Check container runtime
sudo systemctl status containerd

# Check Kubernetes services
kubectl get svc -A

# Check recent cluster events
kubectl get events -A --sort-by=.metadata.creationTimestamp
```

---

## 11. Summary

In this module, we covered the complete high-level Kubernetes architecture.

Important takeaways:

1. Kubernetes architecture consists of Control Plane and Worker Nodes.
2. API Server is the central entry point for Kubernetes API operations.
3. etcd stores Kubernetes cluster state and configuration.
4. Scheduler assigns unscheduled Pods to suitable nodes.
5. Controller Manager runs controllers that maintain desired state.
6. Kubelet manages Pods assigned to individual nodes.
7. Kube-proxy implements Service networking behavior where deployed.
8. Container Runtime executes containers.
9. Pods are the smallest deployable units in Kubernetes.
10. Static Pods are managed directly by kubelet.
11. Kubernetes components communicate through the API Server and their respective interfaces.
12. Understanding component responsibilities helps troubleshoot production clusters.

**Key takeaway:** The Control Plane manages the cluster, while Worker Nodes run application workloads. All major Kubernetes operations revolve around maintaining the desired state.

---

## 12. Interview Questions

### Beginner-Level Questions

**Q1. Explain Kubernetes architecture.**

Kubernetes consists of a Control Plane and Worker Nodes. The Control Plane manages the cluster, while Worker Nodes execute application workloads.

**Q2. What are the main components of the Control Plane?**

- kube-apiserver
- etcd
- kube-scheduler
- kube-controller-manager
- cloud-controller-manager (optional)

**Q3. What is the role of the API Server?**

It exposes the Kubernetes API and processes requests to create, update, retrieve, and delete Kubernetes resources.

**Q4. What is etcd?**

etcd is a consistent distributed key-value database used to store Kubernetes cluster state and configuration.

**Q5. What is the responsibility of kubelet?**

Kubelet ensures that Pods assigned to its node are running according to their specifications.

**Q6. What is the difference between kubelet and kube-proxy?**

Kubelet manages Pod lifecycle on a node, whereas kube-proxy implements Service networking behavior.

**Q7. What is the role of the Scheduler?**

It selects suitable Worker Nodes for unscheduled Pods based on available resources and scheduling constraints.

### Intermediate-Level Questions

**Q8. What happens when you execute kubectl apply?**

kubectl sends the request to API Server, which validates and persists the resource. Controllers then reconcile the desired state, and the Scheduler and kubelet coordinate Pod placement and execution.

**Q9. What happens if etcd goes down?**

The API Server may become unable to reliably read or persist cluster state. Existing containers may continue running, but cluster management operations can be severely affected.

**Q10. What is the difference between a static Pod and a normal Pod?**

A static Pod is managed directly by kubelet from a local manifest file, while a normal Pod is generally managed through Kubernetes API resources and controllers.

**Q11. Can a Control Plane node also run application workloads?**

Yes. It is possible to schedule workloads on a Control Plane node if its scheduling restrictions, such as the control-plane taint, are removed or appropriately configured.

**Q12. How does Kubernetes perform self-healing?**

Controllers monitor actual state and attempt to restore the desired state. Kubelet also manages container restarts according to Pod restart policies.

**Q13. What is the purpose of the Container Runtime Interface (CRI)?**

CRI provides the interface through which kubelet communicates with compatible container runtimes.

**Q14. Is kube-proxy mandatory?**

No. Some networking implementations provide Service proxy functionality without kube-proxy.

### Advanced and Scenario-Based Questions

**Q15. A Pod is stuck in Pending. Which component should you investigate first?**

Check Scheduler events and Pod conditions using:

```bash
kubectl describe pod <pod-name>
```

Possible reasons include insufficient CPU/memory, taints, affinity rules, or unbound storage claims.

**Q16. What happens when the API Server becomes unavailable?**

New API operations and control-plane management become unavailable. Existing workloads may continue running, but automated cluster management and reconciliation can be affected.

**Q17. How does kubelet communicate with the container runtime?**

Through the Container Runtime Interface (CRI), commonly using a Unix socket.

**Q18. Why is etcd backup important?**

It helps restore cluster state and configuration in case of data corruption, accidental deletion, or infrastructure failure.

**Q19. What is the difference between Scheduler and Controller Manager?**

Scheduler selects nodes for unscheduled Pods. Controller Manager runs controllers that continuously reconcile actual and desired states.

**Q20. How would you troubleshoot a Worker Node in NotReady status?**

Check:

```bash
kubectl describe node <node-name>

sudo systemctl status kubelet

sudo journalctl -u kubelet -n 100

sudo systemctl status containerd

kubectl get pods -n kube-system -o wide
```

Investigate kubelet, container runtime, CNI networking, resource pressure, and node connectivity.

**Q21. What happens if a Worker Node suddenly shuts down?**

The Control Plane detects the node's unhealthy status. Workload recovery depends on the controllers managing those Pods, node failure detection, storage constraints, and scheduling rules. Managed workloads can be recreated on healthy nodes when appropriate.

**Q22. How do Kubernetes components maintain communication?**

Components communicate using Kubernetes APIs and their respective interfaces. The API Server is the central coordination point for cluster state and resource operations.

---

## 13. Quick Revision - Architecture Components

| Component | One-line explanation |
|---|---|
| API Server | Entry point for Kubernetes API |
| etcd | Stores cluster state |
| Scheduler | Selects a node for Pods |
| Controller Manager | Runs reconciliation controllers |
| Cloud Controller Manager | Integrates cloud infrastructure |
| Kubelet | Manages Pods on nodes |
| Kube-proxy | Implements Service networking |
| Container Runtime | Runs containers |
| Pod | Smallest deployable unit |
| Static Pod | Locally managed by kubelet |
| CRI | Interface between kubelet and runtime |
| CNI | Container networking interface |

**End of Module 02 - Kubernetes Architecture**