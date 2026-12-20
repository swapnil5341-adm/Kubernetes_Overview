# 03 - Kubernetes Installation

## 1. Introduction

In this module, we will learn how to install the tools required to run Kubernetes clusters in different environments.

We will cover:

1. Docker Engine installation
2. containerd installation
3. Minikube installation
4. kind installation
5. kubeadm installation
6. kubectl installation

The objective is to understand both local Kubernetes installation and self-managed cluster installation.

## 2. Installation Methods

Kubernetes can be installed using different approaches depending on the environment and requirements.

| Method | Description | Use Case |
|---|---|---|
| Minikube | Creates a local Kubernetes cluster | Learning and development |
| kind | Creates Kubernetes clusters using containers as nodes | Local development and CI/CD |
| kubeadm | Bootstraps a self-managed Kubernetes cluster | Cluster administration and production-like labs |
| EKS | AWS managed Kubernetes service | AWS production workloads |
| AKS | Azure managed Kubernetes service | Azure workloads |
| GKE | Google managed Kubernetes service | Google Cloud workloads |

## 3. Installation Components

| Component | Required On | Purpose |
|---|---|---|
| Docker Engine | Optional local container environment | Build and run containers |
| containerd | Kubernetes nodes using containerd | Run Kubernetes containers |
| kubeadm | Control Plane and Worker Nodes | Bootstrap and join clusters |
| kubelet | Control Plane and Worker Nodes | Manage assigned Pods |
| kubectl | Administrator machine | Manage Kubernetes resources |
| Minikube | Local machine | Create local clusters |
| kind | Local machine | Create container-based clusters |

## 4. System Requirements

### 4.1 Local Kubernetes using Minikube

Minimum requirements for basic Minikube usage:

- 2 CPUs
- 2 GB free memory
- 20 GB free disk space
- Internet connection
- Docker, Podman, or another supported driver

For multi-node clusters and additional workloads, allocate more resources.

### 4.2 Kubernetes using kubeadm

Minimum requirements for each machine:

- Linux operating system with compatible kernel and system requirements.
- 2 GB RAM or more.
- 2 CPUs or more for Control Plane nodes.
- Network connectivity between all nodes.
- Unique hostname, MAC address and product UUID.
- Compatible container runtime.
- Required network ports.
- Swap disabled by default unless configured otherwise.

For practical labs, 4 GB RAM or more per node is preferable.

## 5. Recommended Learning Environments

### Environment 1: Local Mac

Install:

- Docker Desktop or an existing Docker-compatible runtime.
- kubectl.
- Minikube.
- kind.

Practice:

- Creating local clusters.
- Deploying applications.
- Working with Pods and Deployments.
- Testing Kubernetes manifests.
- Learning Services and Networking.

### Environment 2: AWS EC2

Install:

- containerd.
- kubeadm.
- kubelet.
- kubectl.
- A CNI networking plugin.

Practice:

- Creating a self-managed Kubernetes cluster.
- Initializing the Control Plane.
- Joining Worker Nodes.
- Configuring cluster networking.
- Managing nodes and workloads.

**Resource note:** A t3.small EC2 instance has 2 vCPUs and 2 GiB RAM. It meets the stated basic kubeadm minimum but is resource-constrained. A t3.medium with 4 GiB RAM is preferable for a single-node learning cluster.

## 6. Installation Order

For a local environment:

1. Install Docker-compatible runtime.
2. Install kubectl.
3. Install Minikube.
4. Start the Minikube cluster.
5. Install kind.
6. Create and test a kind cluster.

For a self-managed kubeadm cluster:

1. Prepare Linux machines.
2. Configure kernel modules and networking.
3. Disable swap or configure supported swap behavior.
4. Install containerd.
5. Configure containerd.
6. Install kubeadm, kubelet and kubectl.
7. Initialize the Control Plane.
8. Install a CNI networking plugin.
9. Join Worker Nodes.
10. Verify cluster health.

## 7. Installation Directory Reference

| Directory | Documentation |
|---|---|
| docker-installation | Docker Engine setup |
| containerd-installation | Kubernetes container runtime setup |
| minikube-installation | Local Kubernetes installation |
| kind-installation | Kubernetes in Docker |
| kubeadm-installation | Self-managed cluster setup |
| kubectl-installation | Kubernetes CLI installation |

## 8. Important Notes

- Docker Engine is not mandatory for a kubeadm cluster.
- Kubernetes requires a CRI-compatible container runtime.
- containerd is the runtime used in our kubeadm practical.
- kubeadm does not automatically install a CNI network plugin.
- A cluster without a working Pod network will not become fully functional.
- Keep kubeadm, kubelet and Kubernetes component versions compatible.
- Do not expose Kubernetes management ports to the public internet.
- Always check the official documentation before installing a new Kubernetes minor release.

## 9. Summary

In this module, we will learn multiple Kubernetes installation methods.

- Minikube is useful for local Kubernetes learning.
- kind is useful for container-based Kubernetes environments.
- kubeadm is useful for self-managed cluster administration.
- containerd provides container execution for Kubernetes.
- kubectl is used to interact with the Kubernetes API Server.
- Docker Engine is useful for container development but is not a mandatory Kubernetes runtime.

**Key takeaway:** Choose the installation method based on your environment. Use Minikube or kind for local practice and kubeadm for understanding actual cluster administration.

## 10. Interview Questions

**Q1. What are the different ways to install Kubernetes?**

Minikube, kind, kubeadm and managed Kubernetes services such as EKS, AKS and GKE.

**Q2. What is the difference between Minikube and kubeadm?**

Minikube creates local learning clusters, while kubeadm bootstraps self-managed Kubernetes clusters on Linux machines.

**Q3. Does kubeadm install a container runtime?**

No. A compatible container runtime must be installed and configured separately.

**Q4. Is Docker mandatory for Kubernetes?**

No. Kubernetes uses CRI-compatible runtimes such as containerd and CRI-O.

**Q5. Why is a CNI plugin required?**

It provides Pod networking and enables communication between Pods and across nodes.

**Q6. What is the purpose of kubelet?**

It manages the lifecycle of Pods assigned to a node.

**Q7. Can Minikube run on macOS?**

Yes. Minikube supports macOS, Linux and Windows.

**Q8. What is the difference between kind and Minikube?**

kind runs Kubernetes nodes as containers, while Minikube supports multiple drivers, including container and virtual-machine drivers.

**End of Module 03 - Kubernetes Installation**