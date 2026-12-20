# kubeadm Installation

## 1. Introduction

kubeadm is an official Kubernetes tool used to bootstrap and manage self-managed Kubernetes clusters.

It helps administrators:

- Initialize the Control Plane.
- Join Worker Nodes.
- Configure cluster certificates.
- Generate bootstrap tokens.
- Upgrade Kubernetes clusters.
- Reset cluster configuration.

Unlike Minikube, kubeadm is designed for installing Kubernetes on Linux machines and virtual machines.

## 2. kubeadm Architecture

```text
               Administrator
                     |
                   kubectl
                     |
               Control Plane
                     |
          +----------+----------+
          |                     |
       Worker-1              Worker-2
          |                     |
        kubelet               kubelet
          |                     |
       containerd             containerd
          |                     |
         Pods                  Pods
```

## 3. Prerequisites

For a kubeadm cluster, prepare the following:

- Linux machines.
- 2 CPUs or more for Control Plane nodes.
- At least 2 GB RAM per machine.
- Compatible container runtime.
- Network connectivity between nodes.
- Unique hostnames and machine identifiers.
- Required firewall and security group rules.
- Swap disabled by default unless explicitly configured otherwise.

For our practical, we will use:

| Component | Configuration |
|---|---|
| Cloud | AWS EC2 |
| OS | Amazon Linux 2023 |
| Runtime | containerd |
| Cluster tool | kubeadm |
| CLI | kubectl |
| Node agent | kubelet |
| Networking | Flannel |
| Architecture | Single-node learning cluster |

**Important:** Amazon Linux 2023 is a Red Hat-family distribution, but it is not explicitly listed as a separately certified Kubernetes distribution in the upstream kubeadm instructions. Validate package, kernel and runtime compatibility on your EC2 image before using this as a production design.

## 4. Prepare the Linux Machine

Connect to your EC2 instance:

```bash
ssh -i my-key.pem ec2-user@<EC2-PUBLIC-IP>
```

### Step 1: Update the system

```bash
sudo dnf update -y
```

### Step 2: Check OS version

```bash
cat /etc/os-release
```

### Step 3: Check kernel version

```bash
uname -r
```

### Step 4: Set hostname

For Control Plane:

```bash
sudo hostnamectl set-hostname k8s-master
```

For Worker Node:

```bash
sudo hostnamectl set-hostname k8s-worker1
```

Verify:

```bash
hostnamectl
```

For multiple nodes, ensure each node has a unique hostname, MAC address and product UUID.

### Step 5: Check available memory

```bash
free -h
```

### Step 6: Check CPU

```bash
nproc
```

### Step 7: Check disk space

```bash
df -h
```

## 5. Configure Swap

By default, kubelet fails to start when it detects swap unless swap behavior is explicitly configured.

For our basic kubeadm lab, we will disable swap.

Temporarily disable:

```bash
sudo swapoff -a
```

Check:

```bash
free -h
```

Make the change persistent by editing:

```bash
sudo vi /etc/fstab
```

Comment out the active swap entry, if present.

Verify after reboot or immediately:

```bash
swapon --show
```

No output means no active swap devices are enabled.

## 6. Configure Kernel Modules

Kubernetes networking requires certain Linux kernel capabilities.

Load required modules:

```bash
sudo modprobe overlay

sudo modprobe br_netfilter
```

Make the configuration persistent:

```bash
sudo tee /etc/modules-load.d/k8s.conf <<EOF
overlay
br_netfilter
EOF
```

Verify:

```bash
lsmod | grep overlay

lsmod | grep br_netfilter
```

## 7. Configure Network Parameters

Create a sysctl configuration:

```bash
sudo tee /etc/sysctl.d/k8s.conf <<EOF
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF
```

Apply:

```bash
sudo sysctl --system
```

Verify:

```bash
sysctl net.ipv4.ip_forward

sysctl net.bridge.bridge-nf-call-iptables
```

Expected:

```text
net.ipv4.ip_forward = 1
net.bridge.bridge-nf-call-iptables = 1
```

## 8. Install containerd

Install:

```bash
sudo dnf install -y containerd
```

Check version:

```bash
containerd --version
```

Generate configuration:

```bash
sudo mkdir -p /etc/containerd

containerd config default | \
sudo tee /etc/containerd/config.toml
```

Configure systemd cgroup driver.

For containerd 1.x:

```toml
[plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runc.options]
  SystemdCgroup = true
```

For containerd 2.x:

```toml
[plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc.options]
  SystemdCgroup = true
```

Edit:

```bash
sudo vi /etc/containerd/config.toml
```

Update the correct configuration section for your installed version.

Start and enable:

```bash
sudo systemctl enable --now containerd
```

Restart:

```bash
sudo systemctl restart containerd
```

Check:

```bash
sudo systemctl status containerd
```

## 9. Install kubeadm, kubelet and kubectl

We will use the official Kubernetes RPM repository.

The following example uses Kubernetes v1.37. Change the minor version in the repository URL if you want another supported Kubernetes release.

### Step 1: Create Kubernetes repository

```bash
sudo tee /etc/yum.repos.d/kubernetes.repo <<EOF
[kubernetes]
name=Kubernetes
baseurl=https://pkgs.k8s.io/core:/stable:/v1.37/rpm/
enabled=1
gpgcheck=1
gpgkey=https://pkgs.k8s.io/core:/stable:/v1.37/rpm/repodata/repomd.xml.key
exclude=kubelet kubeadm kubectl cri-tools kubernetes-cni
EOF
```

### Step 2: Install packages

```bash
sudo dnf install -y \
kubelet \
kubeadm \
kubectl \
--disableexcludes=kubernetes
```

### Step 3: Verify installation

```bash
kubeadm version

kubelet --version

kubectl version --client
```

### Step 4: Enable kubelet

```bash
sudo systemctl enable --now kubelet
```

**Note:** Before cluster initialization, kubelet may repeatedly restart because it does not yet have a complete cluster configuration. This is expected during kubeadm installation.

## 10. Install crictl

Install the crictl binary from a cri-tools release compatible with your Kubernetes version.

Example for an x86-64 system:

```bash
CRICTL_VERSION="v1.37.0"
ARCH="amd64"

curl -L \
"https://github.com/kubernetes-sigs/cri-tools/releases/download/${CRICTL_VERSION}/crictl-${CRICTL_VERSION}-linux-${ARCH}.tar.gz" \
-o crictl.tar.gz

sudo tar -C /usr/local/bin -xzf crictl.tar.gz
```

Configure:

```bash
sudo crictl config \
--set runtime-endpoint=unix:///run/containerd/containerd.sock
```

Verify:

```bash
sudo crictl info
```

## 11. Configure AWS Security Groups

If you are using EC2, configure communication between your Kubernetes nodes.

Important ports:

| Port | Protocol | Purpose |
|---|---|---|
| 6443 | TCP | Kubernetes API Server |
| 2379-2380 | TCP | etcd communication |
| 10250 | TCP | Kubelet API |
| 10259 | TCP | Scheduler secure endpoint |
| 10257 | TCP | Controller Manager secure endpoint |
| 30000-32767 | TCP | NodePort Services, if required |

Security recommendations:

- Allow SSH (22) only from your trusted administrator IP.
- Allow API Server access only from trusted administrator and cluster node networks.
- Allow kubelet communication only within trusted cluster networks.
- Keep etcd ports private and restricted to etcd members.
- Open CNI-specific ports only as required by your networking plugin.
- Do not expose all Kubernetes ports to 0.0.0.0/0.

For a single-node cluster, no inter-node firewall rules are needed, but administrative access to the API Server must still be considered.

## 12. Initialize the Kubernetes Control Plane

Now we will initialize the Kubernetes cluster.

For this practical, we will use Flannel as the CNI plugin.

Flannel's default Pod network CIDR is:

```text
10.244.0.0/16
```

Make sure it does not overlap with your VPC or other host networks.

Initialize:

```bash
sudo kubeadm init \
--pod-network-cidr=10.244.0.0/16 \
--cri-socket=unix:///run/containerd/containerd.sock
```

If your EC2 machine has multiple network interfaces, specify its private IP using:

```bash
--apiserver-advertise-address=<EC2-PRIVATE-IP>
```

### Expected result

The command should eventually display:

```text
Your Kubernetes control-plane has initialized successfully!
```

It will also provide commands to configure kubectl and join additional nodes.

**Important:** Save the generated `kubeadm join` command securely. Its bootstrap token is sensitive.

## 13. Configure kubectl Access

Run the following as your normal Linux user:

```bash
mkdir -p $HOME/.kube

sudo cp -i /etc/kubernetes/admin.conf \
$HOME/.kube/config

sudo chown $(id -u):$(id -g) \
$HOME/.kube/config
```

Verify:

```bash
kubectl cluster-info

kubectl get nodes
```

## 14. Install a CNI Network Plugin

Kubernetes needs a Pod network plugin for Pod-to-Pod communication.

Install Flannel:

```bash
kubectl apply -f \
https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
```

Check system Pods:

```bash
kubectl get pods -n kube-system
```

Check nodes:

```bash
kubectl get nodes
```

Wait until the node becomes Ready.

**Important:** The Flannel manifest must use a Pod CIDR compatible with the CIDR supplied during `kubeadm init`.

## 15. Allow Workloads on a Single Control Plane Node

In a standard kubeadm cluster, the Control Plane node is tainted to prevent ordinary application Pods from running there.

If you are running a single-node learning cluster, remove the taint:

```bash
kubectl taint nodes --all \
node-role.kubernetes.io/control-plane-
```

Verify:

```bash
kubectl describe node k8s-master
```

This is for a single-node lab only. Keep the Control Plane scheduling restriction in a normal multi-node environment unless there is a deliberate reason to change it.

## 16. Verify the Kubernetes Cluster

Check nodes:

```bash
kubectl get nodes -o wide
```

Check all system Pods:

```bash
kubectl get pods -n kube-system
```

Check cluster information:

```bash
kubectl cluster-info
```

Check API resources:

```bash
kubectl api-resources
```

Check runtime:

```bash
sudo crictl info
```

Check kubelet:

```bash
sudo systemctl status kubelet
```

## 17. Join a Worker Node

For a multi-node cluster, repeat the Linux preparation, runtime installation and Kubernetes package installation steps on each Worker Node.

On the Control Plane, generate a new join command:

```bash
kubeadm token create --print-join-command
```

Example output:

```bash
kubeadm join <CONTROL-PLANE-PRIVATE-IP>:6443 \
--token <TOKEN> \
--discovery-token-ca-cert-hash sha256:<HASH>
```

Run the generated command with sudo on the Worker Node.

For example:

```bash
sudo kubeadm join <CONTROL-PLANE-PRIVATE-IP>:6443 \
--token <TOKEN> \
--discovery-token-ca-cert-hash sha256:<HASH>
```

Verify from the Control Plane:

```bash
kubectl get nodes -o wide
```

The Worker Node should eventually show `Ready`.

## 18. Test the Cluster

Create a test Deployment:

```bash
kubectl create deployment nginx \
--image=nginx:latest \
--replicas=3
```

Check:

```bash
kubectl get deployments

kubectl get pods -o wide
```

Expose the application:

```bash
kubectl expose deployment nginx \
--type=NodePort \
--port=80
```

Verify:

```bash
kubectl get svc
```

Test from inside the cluster or using the appropriate NodePort access configuration.

## 19. Reset a Kubernetes Cluster

If you want to reset a kubeadm node:

```bash
sudo kubeadm reset -f
```

This performs a best-effort cleanup of kubeadm-managed state.

It does not necessarily remove all CNI configuration, user kubeconfig files, runtime images or every piece of networking state.

Do not execute this on an existing cluster unless you intend to remove that node's cluster configuration.

## 20. Troubleshooting

### Error 1: kubeadm init fails

Check:

```bash
sudo systemctl status containerd

sudo systemctl status kubelet

sudo crictl info
```

### Error 2: Node NotReady

Check:

```bash
kubectl describe node <node-name>

kubectl get pods -n kube-system
```

Check whether the CNI plugin is running.

### Error 3: Swap enabled

```bash
sudo swapoff -a

swapon --show
```

### Error 4: containerd runtime error

```bash
sudo journalctl -u containerd -n 100
```

### Error 5: kubelet error

```bash
sudo journalctl -u kubelet -f
```

### Error 6: Worker node cannot join

Check connectivity:

```bash
nc -zv <CONTROL-PLANE-PRIVATE-IP> 6443
```

Check the join token and certificate hash.

### Error 7: CoreDNS Pods remain Pending

Check:

```bash
kubectl get pods -n kube-system

kubectl describe pods -n kube-system
```

A common reason is that the Pod network plugin has not been installed or is not working correctly.

## 21. Summary

- kubeadm bootstraps self-managed Kubernetes clusters.
- containerd provides the container runtime.
- kubelet manages Pods on individual nodes.
- kubectl manages Kubernetes resources.
- Swap should be disabled by default or configured according to supported kubelet swap behavior.
- Kernel networking parameters must be configured.
- The Control Plane is initialized using kubeadm init.
- Worker Nodes join through kubeadm join.
- A CNI plugin is required for Pod networking.
- A single-node lab may require removing the Control Plane taint.

**Key takeaway:** kubeadm provides the foundation for installing and managing a self-hosted Kubernetes cluster on Linux infrastructure.

## 22. Interview Questions

**Q1. What is kubeadm?**

An official Kubernetes tool used to bootstrap and manage self-managed clusters.

**Q2. What is the difference between kubeadm and kubectl?**

kubeadm bootstraps and manages cluster setup, whereas kubectl manages Kubernetes resources through the API Server.

**Q3. Why do we need containerd?**

Kubernetes requires a compatible container runtime to execute containers.

**Q4. Why is swap disabled during kubeadm installation?**

By default, kubelet fails to start when swap is detected unless supported swap behavior is explicitly configured.

**Q5. What is kubeadm init?**

It initializes the Kubernetes Control Plane.

**Q6. What is kubeadm join?**

It allows an additional machine to join an existing Kubernetes cluster.

**Q7. What is the purpose of the Pod network CIDR?**

It defines the IP address range allocated for Pods.

**Q8. Why is a CNI plugin required?**

It provides the networking functionality required for Pod communication.

**Q9. What happens if the CNI plugin is not installed?**

Pods may not get functional networking and CoreDNS commonly remains Pending.

**Q10. What is the purpose of kubeadm reset?**

It performs a best-effort cleanup of kubeadm-managed cluster configuration on a node.

**Q11. How do you generate a Worker Node join command?**

```bash
kubeadm token create --print-join-command
```

**Q12. Why should the API Server port be restricted?**

It is a sensitive cluster management endpoint and should only be accessible to authorized administrators and cluster components.

**End of kubeadm Installation**