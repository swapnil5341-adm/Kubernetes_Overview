# Minikube Installation

## 1. Introduction

Minikube is a tool that allows developers and administrators to run Kubernetes locally.

It creates a local Kubernetes cluster on a laptop or virtual machine.

Minikube supports different drivers:

- Docker
- Podman
- KVM
- VirtualBox
- Hyper-V
- VMware

It is useful for learning Kubernetes, testing YAML manifests and developing applications.

## 2. Minikube Architecture

```text
          Local Machine
                |
             kubectl
                |
             Minikube
                |
       +------------------+
       | Kubernetes Node  |
       |                  |
       | API Server       |
       | Scheduler        |
       | Controller       |
       | etcd             |
       |                  |
       | Pods             |
       | Services         |
       +------------------+
```

Minikube can run a single-node cluster or a multi-node local cluster.

## 3. Prerequisites

- 2 CPUs or more.
- At least 2 GB free RAM.
- 20 GB free disk space.
- Internet connectivity.
- A supported container or virtualization driver.

## 4. Install Minikube on macOS

For an Apple Silicon Mac:

### Step 1: Install Homebrew (if not already installed)

```bash
brew --version
```

### Step 2: Install Minikube

```bash
brew install minikube
```

### Step 3: Install kubectl

```bash
brew install kubectl
```

### Step 4: Verify installations

```bash
minikube version

kubectl version --client
```

### Step 5: Start Minikube

If Docker Desktop or a Docker-compatible runtime is running:

```bash
minikube start --driver=docker
```

If you use OrbStack, make sure its Docker-compatible runtime and CLI are active.

### Step 6: Check cluster status

```bash
minikube status
```

### Step 7: Check Kubernetes nodes

```bash
kubectl get nodes
```

## 5. Install Minikube on Linux

For x86-64 Linux:

Download the latest stable binary:

```bash
curl -LO https://github.com/kubernetes/minikube/releases/latest/download/minikube-linux-amd64
```

Install:

```bash
sudo install minikube-linux-amd64 \
/usr/local/bin/minikube
```

Install kubectl separately using the Kubernetes installation guide.

Start Minikube:

```bash
minikube start --driver=docker
```

For ARM64 Linux, download the corresponding `minikube-linux-arm64` binary instead.

## 6. Important Minikube Commands

### Start cluster

```bash
minikube start
```

### Stop cluster

```bash
minikube stop
```

### Delete cluster

```bash
minikube delete
```

### Check status

```bash
minikube status
```

### Check cluster nodes

```bash
kubectl get nodes
```

### Open Kubernetes dashboard

```bash
minikube dashboard
```

### Check cluster IP

```bash
minikube ip
```

### SSH into Minikube node

```bash
minikube ssh
```

### Check Minikube profiles

```bash
minikube profile list
```

### Start a multi-node cluster

```bash
minikube start \
--nodes=3 \
--driver=docker
```

### Check nodes

```bash
kubectl get nodes -o wide
```

## 7. Deploy a Test Application

Create an Nginx Deployment:

```bash
kubectl create deployment nginx \
--image=nginx:latest
```

Check Pods:

```bash
kubectl get pods
```

Expose the Deployment:

```bash
kubectl expose deployment nginx \
--type=NodePort \
--port=80
```

Check Services:

```bash
kubectl get svc
```

Open the application:

```bash
minikube service nginx
```

This command opens the exposed service using the local environment's supported access method.

## 8. Minikube Addons

Minikube supports optional addons.

List addons:

```bash
minikube addons list
```

Enable dashboard:

```bash
minikube addons enable dashboard
```

Enable metrics-server:

```bash
minikube addons enable metrics-server
```

Enable ingress:

```bash
minikube addons enable ingress
```

Disable an addon:

```bash
minikube addons disable ingress
```

## 9. Troubleshooting

### Error 1: Docker driver not found

Check:

```bash
docker version
docker info
```

Ensure the Docker-compatible daemon is running.

### Error 2: Minikube fails to start

Check:

```bash
minikube logs
```

Try:

```bash
minikube delete

minikube start --driver=docker
```

### Error 3: Not enough memory

Allocate more memory to your container or virtualization environment.

For example:

```bash
minikube start \
--cpus=2 \
--memory=4096 \
--driver=docker
```

### Error 4: kubectl cannot connect

Check:

```bash
minikube status

kubectl config current-context

kubectl cluster-info
```

Make sure the current context is `minikube`.

## 10. Summary

- Minikube runs Kubernetes locally.
- It supports different container and virtualization drivers.
- It is useful for development and testing.
- It supports multi-node local clusters.
- It provides addons such as dashboard, metrics-server and ingress.

## 11. Interview Questions

**Q1. What is Minikube?**

A tool used to run local Kubernetes clusters.

**Q2. Can Minikube run multiple nodes?**

Yes, Minikube supports multi-node local clusters.

**Q3. What is a Minikube driver?**

A driver determines the underlying environment used to run the Kubernetes node.

**Q4. What is the difference between Minikube and kubeadm?**

Minikube is designed for local development and learning, whereas kubeadm bootstraps self-managed clusters.

**Q5. How do you access the Minikube dashboard?**

```bash
minikube dashboard
```

**Q6. How do you check Minikube status?**

```bash
minikube status
```

**Q7. How do you delete a Minikube cluster?**

```bash
minikube delete
```

**End of Minikube Installation**