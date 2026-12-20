# 01 - Kubernetes Introduction

## 1. What is Kubernetes?

Kubernetes (also known as K8s) is an open-source container orchestration platform used to automate the deployment, scaling, management, and networking of containerized applications.

It was originally developed by Google and is now maintained by the Cloud Native Computing Foundation (CNCF).

Kubernetes helps organizations manage containerized applications across multiple servers (nodes) without manually managing each container.

### Why do we need Kubernetes?

Let's understand this with a practical example.

Imagine you have deployed a web application using Docker.

Initially, you have:
- 1 Application container
- 1 Database container
- 1 Web server container

Everything works perfectly.

However, as your application grows, you start facing challenges:

1. Your application receives thousands of requests.
2. You need multiple application containers to handle the traffic.
3. One of your containers crashes.
4. You need to deploy a new application version without downtime.
5. You need to distribute traffic across multiple containers.
6. You need to manage containers across multiple servers.

Docker can run containers, but managing hundreds or thousands of containers across multiple servers becomes complicated when done manually.

This is where Kubernetes comes into the picture.

Kubernetes automates these operations and provides a centralized platform to manage containerized workloads.

---

## 2. Docker vs Kubernetes

Docker and Kubernetes are not competitors. They solve different problems and are commonly used together.

| Docker | Kubernetes |
|---|---|
| Containerization platform and tooling | Container orchestration platform |
| Builds container images | Deploys and manages containerized workloads |
| Runs containers using Docker Engine | Manages Pods across cluster nodes |
| Provides container networking and storage features | Provides cluster-level networking and storage orchestration |
| Suitable for running individual containers | Suitable for managing large-scale applications |
| Provides Docker Compose for multi-container applications | Provides Deployments, Services, StatefulSets, etc. |

### Example

Suppose you have a Node.js application.

Using Docker:

```bash
docker build -t my-node-app .
docker run -d -p 3000:3000 my-node-app
```

The application runs inside a container.

Using Kubernetes:

You can deploy multiple replicas of the application, expose them through a Service, and automatically replace failed Pods.

```bash
kubectl create deployment my-node-app \
  --image=my-node-app:latest \
  --replicas=3

kubectl get deployments
kubectl get pods
```

Kubernetes manages the desired number of application replicas.

**Important:** Kubernetes does not require Docker Engine as its container runtime. Modern Kubernetes uses CRI-compatible runtimes such as containerd and CRI-O. Docker-built images can still run on Kubernetes because they follow the OCI image format.

---

## 3. What is Container Orchestration?

Container orchestration is the automated management of containerized applications.

It handles several operational activities:

- Container deployment
- Application scaling
- Load distribution
- Container recovery
- Application updates
- Networking
- Storage management
- Resource allocation

### Example: Without Kubernetes

Suppose you have three application servers.

You manually:
1. SSH into each server.
2. Pull the latest Docker image.
3. Stop the old container.
4. Start the new container.
5. Check whether the application is running.
6. Repeat the process on other servers.

This becomes difficult when you have 50 or 100 servers.

### Example: With Kubernetes

You define the desired application state.

For example:

```yaml
replicas: 3
```

Kubernetes continuously monitors the actual state and attempts to maintain the desired state.

If one Pod fails, Kubernetes attempts to create another Pod to maintain three replicas.

This process is known as **self-healing**.

---

## 4. Key Features of Kubernetes

### 4.1 Self-Healing

Kubernetes automatically attempts to recover failed workloads.

Example:
- You have three running Pods.
- One Pod crashes.
- Kubernetes detects that the desired replica count is not maintained.
- A replacement Pod is created.

### 4.2 Auto Scaling

Kubernetes can scale application workloads based on resource utilization or other configured metrics.

Example:

```bash
kubectl scale deployment nginx --replicas=5
```

This increases the desired replica count to five.

Kubernetes also supports Horizontal Pod Autoscaler (HPA) for automatic scaling.

### 4.3 Load Balancing

Kubernetes Services provide stable networking endpoints and distribute traffic across eligible backend Pods.

Supported Service types include:

- ClusterIP
- NodePort
- LoadBalancer

### 4.4 Rolling Updates

Kubernetes supports updating application versions gradually without replacing all application instances simultaneously.

Example:

```bash
kubectl set image deployment/nginx \
  nginx=nginx:1.27
```

### 4.5 Rollback

If a deployment update causes problems, you can roll back to a previous revision.

```bash
kubectl rollout undo deployment/nginx
```

### 4.6 Service Discovery

Kubernetes provides DNS-based service discovery so applications can communicate using Service names instead of hardcoded Pod IP addresses.

### 4.7 Storage Orchestration

Kubernetes supports persistent storage through:
- PersistentVolumes (PV)
- PersistentVolumeClaims (PVC)
- StorageClasses

### 4.8 Configuration Management

Kubernetes provides ConfigMaps and Secrets to manage application configuration and sensitive values separately from container images.

---

## 5. Kubernetes Use Cases

Kubernetes is commonly used in the following environments.

| Use Case | Description |
|---|---|
| Microservices | Manages multiple independent application services |
| E-commerce | Handles changing traffic and application scaling |
| CI/CD | Supports automated application deployment |
| Cloud-native applications | Runs containerized applications across cloud infrastructure |
| High availability | Helps maintain application availability through workload recovery |
| Dev/Test environments | Provides repeatable application environments |
| Batch processing | Manages scheduled and one-time workloads |

### Real-world example

Consider an e-commerce application with the following components:

- Frontend: React / Next.js
- Backend: Node.js / Python
- Database: MySQL / MongoDB
- Cache: Redis
- Reverse Proxy: Nginx

Each component can run as a separate containerized workload.

Kubernetes can manage the application Pods, internal communication, scaling, configuration, and deployment lifecycle.

---

## 6. Kubernetes Important Terminology

Before working with Kubernetes, understand these important terms.

| Term | Description |
|---|---|
| Cluster | A collection of machines managed by Kubernetes |
| Node | A machine participating in a Kubernetes cluster |
| Control Plane | Manages and controls the Kubernetes cluster |
| Worker Node | Runs application workloads |
| Pod | Smallest deployable unit in Kubernetes |
| Container | Application runtime environment inside a Pod |
| Deployment | Manages stateless application Pods and their updates |
| ReplicaSet | Maintains the desired number of Pod replicas |
| Service | Provides a stable network endpoint for Pods |
| Namespace | Provides logical separation of Kubernetes resources |
| ConfigMap | Stores non-sensitive configuration data |
| Secret | Stores sensitive configuration data |
| PersistentVolume | Represents storage available to the cluster |
| PersistentVolumeClaim | Requests storage resources |
| Ingress | Manages external HTTP/HTTPS routing into a cluster |
| kubectl | Command-line tool used to interact with Kubernetes |

We will explore each of these concepts in detail in the upcoming modules.

---

## 7. How Kubernetes Works - High-Level Overview

Kubernetes follows a declarative model.

Instead of manually instructing Kubernetes how to perform every operation, you define the desired state of your application.

For example:

```yaml
apiVersion: apps/v1
kind: Deployment

metadata:
  name: nginx-deployment

spec:
  replicas: 3

  selector:
    matchLabels:
      app: nginx

  template:
    metadata:
      labels:
        app: nginx

    spec:
      containers:
        - name: nginx
          image: nginx:1.27
          ports:
            - containerPort: 80
```

In this example, we are declaring that we want three Nginx application replicas.

Kubernetes continuously works to reconcile the actual state with the desired state.

### High-level workflow

1. Administrator writes a Kubernetes YAML manifest.
2. Administrator submits it using kubectl.
3. Kubernetes API Server receives the request.
4. Kubernetes stores the desired state in etcd.
5. Scheduler assigns Pods to suitable worker nodes.
6. Kubelet on the selected node ensures the assigned Pods run.
7. The container runtime starts the containers.
8. Kubernetes continuously monitors and reconciles the workload.

**Note:** This is a simplified overview. We will explore the complete architecture and component interactions in Module 02.

---

## 8. Kubernetes vs Docker Swarm

Both Kubernetes and Docker Swarm are container orchestration technologies.

| Feature | Kubernetes | Docker Swarm |
|---|---|---|
| Complexity | Higher | Relatively simple |
| Scalability | Designed for large-scale workloads | Suitable for smaller orchestration environments |
| Networking | Advanced networking ecosystem | Built-in overlay networking |
| Load balancing | Services and ingress integrations | Built-in service load balancing |
| Auto Scaling | HPA and other autoscaling mechanisms | No native equivalent to Kubernetes HPA |
| Ecosystem | Large cloud-native ecosystem | Smaller ecosystem |
| Learning curve | Steeper | Easier |

Kubernetes is widely adopted in modern cloud-native and enterprise environments.

---

## 9. When Should You Use Kubernetes?

Kubernetes is useful when:

- You operate multiple containerized applications.
- You need application scaling.
- You require automated workload recovery.
- You deploy applications across multiple servers.
- You need controlled application updates and rollbacks.
- You want standardized container orchestration across environments.

### When Kubernetes may not be necessary

Kubernetes is not always the best choice.

For example:

- A small static website.
- A single container application.
- A small application running on one VPS.
- A simple development environment.

In such situations, Docker or Docker Compose may be sufficient.

Kubernetes introduces additional infrastructure, maintenance, and operational complexity. Choose it based on actual application requirements.

---

## 10. Kubernetes Distribution and Managed Services

Kubernetes can be deployed in different environments.

### Local Kubernetes

| Tool | Purpose |
|---|---|
| Minikube | Runs a local Kubernetes cluster |
| kind | Runs Kubernetes clusters using containers |
| Docker Desktop | Provides an optional local Kubernetes environment |

### Self-Managed Kubernetes

| Tool | Purpose |
|---|---|
| kubeadm | Bootstraps Kubernetes clusters |
| kubelet | Runs on each node and manages assigned Pods |
| kubectl | Interacts with the Kubernetes API |

### Managed Kubernetes Services

| Provider | Service |
|---|---|
| AWS | Amazon EKS |
| Microsoft Azure | Azure Kubernetes Service (AKS) |
| Google Cloud | Google Kubernetes Engine (GKE) |
| DigitalOcean | DigitalOcean Kubernetes |

Managed services simplify some cluster management responsibilities, particularly control-plane operations, but worker nodes and application workloads still require administration.

---

## 11. Practical Learning Exercise

Before moving to the next module, understand the following example.

Imagine you are managing a production web application.

Requirements:

1. Run three replicas of the application.
2. Ensure failed application Pods are replaced.
3. Expose the application through a Kubernetes Service.
4. Update the application without taking down all replicas.
5. Monitor the application status.

Think about which Kubernetes features would solve each requirement.

We will implement these requirements practically in upcoming modules.

---

## 12. Summary

In this module, we covered:

- Kubernetes is an open-source container orchestration platform.
- It automates deployment, scaling, networking, and management of containerized applications.
- Docker builds and runs containers; Kubernetes orchestrates containerized workloads.
- Kubernetes uses a declarative configuration model.
- Self-healing helps maintain the desired number of application replicas.
- Kubernetes supports scaling, load balancing, rolling updates, and rollbacks.
- Pods are the smallest deployable units in Kubernetes.
- Kubernetes can be deployed locally, self-managed, or through managed cloud services.
- Kubernetes is particularly useful for complex and distributed application environments.

**Key takeaway:** Kubernetes helps automate the operational management of containerized applications across a cluster of machines.

---

## 13. Interview Questions

### Beginner-Level Questions

**Q1. What is Kubernetes?**

Kubernetes is an open-source container orchestration platform used to automate the deployment, scaling, and management of containerized applications.

**Q2. What is the difference between Docker and Kubernetes?**

Docker provides containerization tooling, while Kubernetes manages and orchestrates containerized workloads across a cluster.

**Q3. What is container orchestration?**

It is the automated management of container deployment, scaling, networking, availability, and lifecycle.

**Q4. What is a Kubernetes cluster?**

A Kubernetes cluster is a collection of control-plane and worker-node machines that run and manage containerized workloads.

**Q5. What is a Pod?**

A Pod is the smallest deployable unit in Kubernetes. It can contain one or more closely related containers that share networking and can share storage volumes.

**Q6. Is Kubernetes a container runtime?**

No. Kubernetes orchestrates workloads and uses a container runtime through the Container Runtime Interface (CRI).

**Q7. What is kubectl?**

kubectl is the command-line tool used to communicate with the Kubernetes API Server.

### Intermediate-Level Questions

**Q8. What is self-healing in Kubernetes?**

It is the ability of Kubernetes controllers and node agents to help maintain the desired workload state by replacing failed Pods and responding to node or workload failures.

**Q9. What is the desired state in Kubernetes?**

It is the configuration or state declared by an administrator, such as the number of replicas, container image, and resource requirements.

**Q10. What is the difference between a Deployment and a Pod?**

A Pod is the deployable workload unit, whereas a Deployment manages ReplicaSets and the lifecycle of replicated Pods.

**Q11. What is the difference between Kubernetes and Docker Swarm?**

Both provide container orchestration, but Kubernetes offers a broader ecosystem, advanced workload management, and extensive extensibility.

**Q12. Does Kubernetes require Docker Engine?**

No. Kubernetes requires a CRI-compatible container runtime, such as containerd or CRI-O. Docker-built OCI-compatible images can run on these runtimes.

**Q13. What is a rolling update?**

A rolling update gradually replaces existing application instances with new ones to minimize service disruption.

### Scenario-Based Questions

**Q14. You have three Pods running. Suddenly, one Pod crashes. What happens?**

If those Pods are managed by a Deployment or another suitable controller, Kubernetes detects the replica count mismatch and attempts to create a replacement Pod.

**Q15. Your application receives increased traffic. How can Kubernetes handle it?**

You can increase the number of replicas manually or configure Horizontal Pod Autoscaler (HPA) to scale based on configured metrics.

**Q16. Your application deployment fails after an update. How can you recover?**

You can inspect the rollout status and deployment history, then use:

```bash
kubectl rollout undo deployment/<deployment-name>
```

**Q17. Can Kubernetes run without a cloud provider?**

Yes. Kubernetes can run on local machines, virtual machines, bare-metal servers, and cloud infrastructure.

**Q18. Should every application be deployed on Kubernetes?**

No. Kubernetes adds operational complexity. For small applications, a simple VPS with Docker Compose may be sufficient.

---

## 14. Quick Revision

| Concept | Remember |
|---|---|
| Kubernetes | Container orchestration |
| Docker | Containerization tooling |
| Pod | Smallest deployable unit |
| Cluster | Collection of Kubernetes nodes |
| Control Plane | Cluster management |
| Worker Node | Runs workloads |
| Deployment | Manages application replicas |
| Service | Stable networking endpoint |
| kubectl | Kubernetes CLI |
| Self-Healing | Maintains desired workload state |
| HPA | Horizontal Pod Autoscaling |
| Minikube | Local Kubernetes environment |
| kubeadm | Cluster bootstrapping tool |
| EKS | AWS managed Kubernetes |
| AKS | Azure managed Kubernetes |
| GKE | Google managed Kubernetes |

**End of Module 01 - Kubernetes Introduction**