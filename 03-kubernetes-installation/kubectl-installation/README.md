# kubectl Installation

## 1. Introduction

kubectl is the official command-line tool used to communicate with the Kubernetes API Server.

It allows administrators and developers to:

- Create Kubernetes resources.
- Deploy applications.
- Manage Pods and Deployments.
- Inspect cluster information.
- View application logs.
- Troubleshoot workloads.
- Manage cluster configurations.

kubectl is required on the machine from which you want to administer your Kubernetes cluster.

## 2. kubectl Architecture

```text
       Administrator
             |
           kubectl
             |
         kubeconfig
             |
        API Server
             |
      Kubernetes Cluster
```

kubectl uses the kubeconfig file to identify the cluster, credentials and context.

Default kubeconfig location:

```bash
~/.kube/config
```

## 3. Install kubectl on macOS

Using Homebrew:

```bash
brew install kubectl
```

Verify:

```bash
kubectl version --client
```

Check binary location:

```bash
which kubectl
```

## 4. Install kubectl on Amazon Linux 2023

Add the official Kubernetes RPM repository.

```bash
sudo tee /etc/yum.repos.d/kubernetes.repo <<EOF
[kubernetes]
name=Kubernetes
baseurl=https://pkgs.k8s.io/core:/stable:/v1.37/rpm/
enabled=1
gpgcheck=1
gpgkey=https://pkgs.k8s.io/core:/stable:/v1.37/rpm/repodata/repomd.xml.key
exclude=kubectl
EOF
```

Install:

```bash
sudo dnf install -y kubectl \
--disableexcludes=kubernetes
```

Verify:

```bash
kubectl version --client
```

## 5. Install kubectl on Ubuntu

Download the latest stable version:

```bash
curl -LO \
"https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
```

Install:

```bash
chmod +x kubectl

sudo mv kubectl /usr/local/bin/
```

Verify:

```bash
kubectl version --client
```

For ARM64 Linux, replace `amd64` in the download URL with `arm64`.

## 6. Configure kubectl

kubectl uses a kubeconfig file to connect to a Kubernetes cluster.

Default location:

```bash
~/.kube/config
```

Create directory:

```bash
mkdir -p ~/.kube
```

For a kubeadm cluster, copy the administrator configuration on the Control Plane:

```bash
sudo cp /etc/kubernetes/admin.conf \
~/.kube/config

sudo chown $(id -u):$(id -g) \
~/.kube/config
```

For a remote administrator machine, securely transfer an appropriately authorized kubeconfig file instead.

**Security note:** Do not distribute `/etc/kubernetes/admin.conf` casually. It grants powerful administrative access.

## 7. Important kubectl Commands

### Cluster Information

```bash
kubectl cluster-info

kubectl version

kubectl get nodes

kubectl get namespaces
```

### Pod Management

```bash
kubectl get pods

kubectl get pods -A

kubectl get pods -o wide

kubectl describe pod <pod-name>

kubectl logs <pod-name>

kubectl delete pod <pod-name>
```

### Deployment Management

```bash
kubectl get deployments

kubectl describe deployment <deployment-name>

kubectl scale deployment nginx --replicas=3

kubectl rollout status deployment/nginx

kubectl rollout history deployment/nginx

kubectl rollout undo deployment/nginx
```

### Service Management

```bash
kubectl get services

kubectl describe service <service-name>

kubectl get endpointslices
```

### YAML Management

```bash
kubectl apply -f deployment.yaml

kubectl get -f deployment.yaml

kubectl delete -f deployment.yaml

kubectl explain deployment

kubectl explain pod.spec
```

### Container Access

```bash
kubectl exec -it <pod-name> -- /bin/sh
```

### Logs

```bash
kubectl logs <pod-name>

kubectl logs -f <pod-name>

kubectl logs <pod-name> -c <container-name>
```

## 8. Kubernetes Context Management

A context represents the combination of a cluster, user and optional namespace.

List contexts:

```bash
kubectl config get-contexts
```

Check current context:

```bash
kubectl config current-context
```

Switch context:

```bash
kubectl config use-context <context-name>
```

View configuration:

```bash
kubectl config view
```

View current context configuration:

```bash
kubectl config view --minify
```

## 9. Troubleshooting

### Error 1: kubectl command not found

Check:

```bash
which kubectl

echo $PATH
```

Ensure the kubectl binary is installed in a directory included in PATH.

### Error 2: Connection refused

Check:

```bash
kubectl cluster-info

kubectl config current-context
```

Verify that the API Server is running and the kubeconfig endpoint is correct.

### Error 3: Unauthorized

Check:

- kubeconfig credentials.
- User authentication.
- Certificate validity.
- RBAC permissions.

### Error 4: Wrong cluster context

```bash
kubectl config get-contexts

kubectl config use-context <context-name>
```

### Error 5: Version mismatch

```bash
kubectl version
```

Check the kubectl and API Server versions.

kubectl is supported within one minor version of the API Server.

## 10. Summary

- kubectl is the Kubernetes command-line interface.
- It communicates with the API Server.
- It uses kubeconfig for cluster access.
- It supports resource creation, modification and deletion.
- It provides commands for monitoring and troubleshooting.
- Contexts allow administrators to switch between clusters.

**Key takeaway:** kubectl is the primary CLI tool used to interact with and manage Kubernetes clusters.

## 11. Interview Questions

**Q1. What is kubectl?**

The command-line tool used to communicate with the Kubernetes API Server.

**Q2. What is kubeconfig?**

A configuration file containing cluster, user authentication and context information.

**Q3. What is the default kubeconfig location?**

```bash
~/.kube/config
```

**Q4. How do you check Kubernetes nodes?**

```bash
kubectl get nodes
```

**Q5. How do you view Pod logs?**

```bash
kubectl logs <pod-name>
```

**Q6. How do you execute a command inside a Pod?**

```bash
kubectl exec -it <pod-name> -- /bin/sh
```

**Q7. How do you switch Kubernetes clusters?**

```bash
kubectl config use-context <context-name>
```

**Q8. What is the difference between kubectl apply and kubectl create?**

`kubectl create` creates resources imperatively and generally fails if the resource already exists. `kubectl apply` manages resources declaratively using configuration manifests.

**Q9. How do you check the current Kubernetes context?**

```bash
kubectl config current-context
```

**Q10. Can kubectl manage multiple clusters?**

Yes. Multiple cluster configurations can be stored in kubeconfig and accessed through different contexts.

**End of kubectl Installation**