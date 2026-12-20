# kind Installation

## 1. Introduction

kind stands for Kubernetes IN Docker.

It is a tool used to run local Kubernetes clusters using Docker containers as Kubernetes nodes.

Instead of creating separate virtual machines, kind creates containers that behave as Kubernetes nodes.

It is commonly used for:
- Local Kubernetes development.
- Kubernetes testing.
- CI/CD pipelines.
- Testing Kubernetes manifests.
- Creating temporary clusters.

## 2. kind Architecture

```text
           Local Machine
                |
              Docker
                |
       +--------------------+
       | Docker Containers  |
       |                    |
       | Control Plane      |
       |                    |
       | Worker-1           |
       |                    |
       | Worker-2           |
       +--------------------+
                |
          Kubernetes
             Cluster
```

Each Docker container acts as a Kubernetes node.

## 3. Prerequisites

- Docker Engine or Podman.
- kubectl.
- Linux, macOS or Windows.
- Sufficient CPU and memory.

## 4. Install kind on macOS

For Apple Silicon:

```bash
brew install kind
```

Verify:

```bash
kind version
```

## 5. Install kind on Linux

For AMD64:

```bash
curl -Lo ./kind \
https://kind.sigs.k8s.io/dl/v0.33.0/kind-linux-amd64
```

For ARM64:

```bash
curl -Lo ./kind \
https://kind.sigs.k8s.io/dl/v0.33.0/kind-linux-arm64
```

Install:

```bash
chmod +x ./kind

sudo mv ./kind /usr/local/bin/kind
```

Verify:

```bash
kind version
```

Check the official release page before installation if a newer stable release is available.

## 6. Create a Single-Node Cluster

Create the default cluster:

```bash
kind create cluster
```

Check cluster:

```bash
kubectl cluster-info
```

Check nodes:

```bash
kubectl get nodes
```

## 7. Create a Multi-Node Cluster

Create a configuration file:

```bash
vi kind-config.yaml
```

Add:

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4

nodes:
  - role: control-plane

  - role: worker

  - role: worker
```

Create the cluster:

```bash
kind create cluster \
--name dev-cluster \
--config kind-config.yaml
```

Verify:

```bash
kubectl get nodes -o wide
```

You should see one control-plane node and two worker nodes.

## 8. Important kind Commands

| Command | Description |
|---|---|
| kind version | Check version |
| kind create cluster | Create cluster |
| kind get clusters | List clusters |
| kind get nodes | List cluster nodes |
| kind delete cluster | Delete default cluster |
| kind delete cluster --name dev-cluster | Delete named cluster |
| kind export kubeconfig | Export cluster kubeconfig |
| kind load docker-image IMAGE | Load local image into cluster |

## 9. Deploy an Application

Create Deployment:

```bash
kubectl create deployment nginx \
--image=nginx:latest
```

Check Pods:

```bash
kubectl get pods
```

Expose application:

```bash
kubectl expose deployment nginx \
--type=NodePort \
--port=80
```

Check Service:

```bash
kubectl get svc
```

**Note:** A NodePort Service does not automatically make the application accessible from your host machine. You may need to configure kind port mappings or use port forwarding.

Example:

```bash
kubectl port-forward service/nginx 8080:80
```

Access:

```text
http://localhost:8080
```

## 10. Load Local Docker Images into kind

Sometimes you build an application image locally and want to deploy it without pushing it to a public registry.

Build the image:

```bash
docker build -t my-app:v1 .
```

Load it into kind:

```bash
kind load docker-image my-app:v1
```

Use it in your Pod manifest:

```yaml
apiVersion: v1
kind: Pod

metadata:
  name: my-app

spec:
  containers:
    - name: my-app
      image: my-app:v1
      imagePullPolicy: IfNotPresent
```

Apply:

```bash
kubectl apply -f pod.yaml
```

## 11. Troubleshooting

### Error 1: Docker daemon unavailable

Check:

```bash
docker info
```

### Error 2: Cluster creation fails

Check Docker containers:

```bash
docker ps -a
```

Check kind clusters:

```bash
kind get clusters
```

### Error 3: Application image not found

Load your local image:

```bash
kind load docker-image my-app:v1
```

### Error 4: Wrong kubectl context

Check:

```bash
kubectl config get-contexts
```

Switch:

```bash
kubectl config use-context kind-dev-cluster
```

## 12. Summary

- kind means Kubernetes IN Docker.
- Each cluster node runs as a container.
- It supports single-node and multi-node clusters.
- It is commonly used in CI/CD and testing.
- It supports loading local Docker images into the cluster.

## 13. Interview Questions

**Q1. What is kind?**

A tool for creating Kubernetes clusters using containers as nodes.

**Q2. What is the difference between kind and Minikube?**

kind runs Kubernetes nodes as containers, whereas Minikube supports multiple drivers, including virtual-machine and container-based drivers.

**Q3. Can kind create multi-node clusters?**

Yes.

**Q4. Why is kind useful in CI/CD?**

It allows automated pipelines to create temporary Kubernetes clusters for testing deployments and manifests.

**Q5. How do you load a locally built Docker image into kind?**

```bash
kind load docker-image my-app:v1
```

**Q6. How do you list kind clusters?**

```bash
kind get clusters
```

**Q7. How do you delete a kind cluster?**

```bash
kind delete cluster
```

**End of kind Installation**