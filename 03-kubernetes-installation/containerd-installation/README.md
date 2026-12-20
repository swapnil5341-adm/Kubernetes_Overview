# containerd Installation

## 1. Introduction

containerd is an industry-standard container runtime used to manage the complete container lifecycle.

It is widely used with Kubernetes because it implements the Container Runtime Interface (CRI).

Kubernetes communicates with containerd through kubelet and CRI.

### containerd Architecture

```text
       Kubernetes
            |
         kubelet
            |
           CRI
            |
        containerd
            |
           runc
            |
        Containers
```

## 2. Docker vs containerd

| Docker Engine | containerd |
|---|---|
| Containerization platform | Container runtime |
| Provides Docker CLI and daemon | Provides container lifecycle management |
| Supports Docker Compose | Does not provide Docker Compose |
| Builds images with BuildKit integration | Can pull and manage images |
| Not directly CRI-compatible | Implements CRI through its CRI plugin |

## 3. Install containerd on Amazon Linux 2023

### Step 1: Update packages

```bash
sudo dnf update -y
```

### Step 2: Install containerd

```bash
sudo dnf install -y containerd
```

Amazon Linux 2023 provides containerd packages in its repositories.

### Step 3: Check version

```bash
containerd --version
```

### Step 4: Generate default configuration

Create the configuration directory:

```bash
sudo mkdir -p /etc/containerd
```

Generate the default configuration:

```bash
containerd config default | \
sudo tee /etc/containerd/config.toml
```

### Step 5: Configure systemd cgroup driver

Kubernetes and the container runtime should use compatible cgroup drivers.

For our kubeadm setup, we will use the systemd cgroup driver.

First identify your containerd major version:

```bash
containerd --version
```

Open the configuration:

```bash
sudo vi /etc/containerd/config.toml
```

For containerd 1.x, find:

```toml
[plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runc.options]
  SystemdCgroup = false
```

Change it to:

```toml
[plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runc.options]
  SystemdCgroup = true
```

For containerd 2.x, use the corresponding section:

```toml
[plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc.options]
  SystemdCgroup = true
```

**Important:** Edit the correct section for your installed containerd version. Do not add both configuration sections blindly.

### Step 6: Restart containerd

```bash
sudo systemctl restart containerd
```

### Step 7: Enable containerd

```bash
sudo systemctl enable containerd
```

### Step 8: Verify service

```bash
sudo systemctl status containerd
```

### Step 9: Verify CRI plugin

```bash
sudo ctr plugins ls | grep cri
```

The CRI plugin should be in the `ok` state.

## 4. Install crictl

crictl is a command-line utility used to inspect and debug CRI-compatible container runtimes.

Download a compatible release of cri-tools:

```bash
CRICTL_VERSION="v1.37.0"
ARCH="amd64"

curl -L \
"https://github.com/kubernetes-sigs/cri-tools/releases/download/${CRICTL_VERSION}/crictl-${CRICTL_VERSION}-linux-${ARCH}.tar.gz" \
-o crictl.tar.gz
```

Install:

```bash
sudo tar -C /usr/local/bin -xzf crictl.tar.gz
```

Configure the runtime endpoint:

```bash
sudo crictl config \
--set runtime-endpoint=unix:///run/containerd/containerd.sock
```

Verify:

```bash
sudo crictl info
```

**Note:** Select a cri-tools release compatible with the Kubernetes version you're installing.

## 5. Important containerd Commands

| Command | Description |
|---|---|
| containerd --version | Check version |
| ctr version | Check containerd version |
| ctr images ls | List images |
| ctr containers ls | List containers |
| ctr tasks ls | List running tasks |
| ctr namespaces ls | List namespaces |
| crictl info | Display runtime information |
| crictl ps -a | List containers |
| crictl images | List images |
| crictl pods | List Pod sandboxes |
| crictl logs CONTAINER | View container logs |

## 6. Troubleshooting

### Error 1: containerd service not running

```bash
sudo systemctl status containerd

sudo journalctl -u containerd -n 100
```

### Error 2: CRI plugin unavailable

```bash
sudo ctr plugins ls
```

Check the containerd configuration for disabled CRI plugins and configuration errors.

### Error 3: Cgroup driver mismatch

Verify that containerd uses systemd cgroups and kubelet uses the systemd cgroup driver.

### Error 4: crictl cannot connect

Check:

```bash
sudo ls -l /run/containerd/containerd.sock

sudo crictl info
```

Verify the configured CRI endpoint.

## 7. Summary

- containerd is a container runtime.
- Kubernetes communicates with containerd using CRI.
- runc is commonly used to create and execute containers.
- systemd cgroup configuration is important for kubeadm clusters.
- crictl is used to inspect containers and runtime information.

## 8. Interview Questions

**Q1. What is containerd?**

An industry-standard container runtime responsible for managing container lifecycle operations.

**Q2. What is CRI?**

Container Runtime Interface, which allows kubelet to communicate with compatible container runtimes.

**Q3. What is runc?**

A low-level container runtime that creates and runs containers according to OCI specifications.

**Q4. What is crictl?**

A CLI tool used to inspect and debug CRI-compatible container runtimes.

**Q5. What is the systemd cgroup driver?**

It manages resource control groups using systemd and should be configured consistently between kubelet and the runtime.

**Q6. What is the difference between ctr and crictl?**

ctr is a containerd-native CLI, whereas crictl communicates through CRI.

**Q7. Can Kubernetes use containerd without Docker Engine?**

Yes. containerd can directly serve as the Kubernetes container runtime.

**End of containerd Installation**