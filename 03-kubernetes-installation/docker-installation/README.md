# Docker Engine Installation

## 1. Introduction

Docker Engine is a containerization platform that allows developers and administrators to build, run and manage containers.

It consists of:

- Docker CLI
- Docker Daemon (dockerd)
- Docker REST API
- Container runtime components
- Docker image and container management

Docker is useful for building application images that can later be deployed on Kubernetes.

## 2. Docker Architecture

```text
       Docker CLI
           |
           | Docker API
           v
      Docker Daemon
         dockerd
           |
       containerd
           |
          runc
           |
       Containers
```

Docker CLI communicates with Docker Daemon, which manages container lifecycle operations.

## 3. Install Docker on macOS

For macOS, Docker Desktop is one option. An existing Docker-compatible environment such as OrbStack can also provide the Docker CLI and daemon functionality.

### Option A: Docker Desktop

Download Docker Desktop:

https://www.docker.com/products/docker-desktop/

For Apple Silicon:

1. Download the Apple Silicon version.
2. Open the downloaded installer.
3. Install Docker Desktop.
4. Launch Docker Desktop.
5. Wait until the Docker Engine is running.

Verify installation:

```bash
docker --version
docker version
docker info
```

Test Docker:

```bash
docker run hello-world
```

### Option B: Homebrew

```bash
brew install --cask docker
```

Launch Docker Desktop:

```bash
open -a Docker
```

Verify:

```bash
docker run hello-world
```

**Note:** Installing the CLI or Docker Desktop package alone does not mean the Docker daemon is running. Start the Docker Desktop application or your alternative container environment.

## 4. Install Docker on Amazon Linux 2023

Connect to your EC2 instance:

```bash
ssh -i my-key.pem ec2-user@<EC2-PUBLIC-IP>
```

### Step 1: Update packages

```bash
sudo dnf update -y
```

### Step 2: Install Docker

```bash
sudo dnf install -y docker
```

### Step 3: Start Docker

```bash
sudo systemctl start docker
```

### Step 4: Enable Docker at boot

```bash
sudo systemctl enable docker
```

### Step 5: Check Docker service

```bash
sudo systemctl status docker
```

### Step 6: Run a test container

```bash
sudo docker run hello-world
```

If successful, Docker will download the test image, run it and display a success message.

### Step 7: Allow ec2-user to run Docker commands

```bash
sudo usermod -aG docker ec2-user
```

Refresh group membership by logging out and reconnecting, or run:

```bash
newgrp docker
```

Verify:

```bash
docker ps
```

**Security note:** Membership in the Docker group effectively grants root-level privileges on the host. Only grant it to trusted users.

## 5. Install Docker on Ubuntu

Update packages:

```bash
sudo apt update
```

Install prerequisites:

```bash
sudo apt install -y ca-certificates curl
```

Add Docker's official signing key:

```bash
sudo install -m 0755 -d /etc/apt/keyrings

sudo curl -fsSL \
https://download.docker.com/linux/ubuntu/gpg \
-o /etc/apt/keyrings/docker.asc

sudo chmod a+r /etc/apt/keyrings/docker.asc
```

Add Docker repository:

```bash
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
```

Update package index:

```bash
sudo apt update
```

Install Docker:

```bash
sudo apt install -y \
docker-ce \
docker-ce-cli \
containerd.io \
docker-buildx-plugin \
docker-compose-plugin
```

Verify:

```bash
sudo docker run hello-world
```

## 6. Important Docker Commands

| Command | Description |
|---|---|
| docker --version | Display Docker version |
| docker info | Display Docker configuration |
| docker ps | List running containers |
| docker ps -a | List all containers |
| docker images | List local images |
| docker pull nginx | Download Nginx image |
| docker run nginx | Run Nginx container |
| docker stop CONTAINER | Stop container |
| docker rm CONTAINER | Remove container |
| docker rmi IMAGE | Remove image |
| docker logs CONTAINER | View container logs |

## 7. Troubleshooting

### Error 1: Cannot connect to Docker daemon

Check Docker service:

```bash
sudo systemctl status docker
```

Start it:

```bash
sudo systemctl start docker
```

### Error 2: Permission denied

Try:

```bash
sudo docker ps
```

If you want non-root access, configure the Docker group and reconnect.

### Error 3: Docker command not found

Check:

```bash
which docker
docker --version
```

Verify Docker CLI installation and PATH configuration.

## 8. Summary

- Docker Engine is used to build and run containers.
- Docker CLI communicates with Docker Daemon.
- Amazon Linux 2023 supports Docker installation through DNF.
- Docker Desktop provides a convenient local development environment.
- Docker images can be deployed on Kubernetes using compatible runtimes.
- Docker Engine is not required as the Kubernetes runtime when using containerd.

## 9. Interview Questions

**Q1. What is Docker Engine?**

Docker Engine is a client-server containerization platform used to build, run and manage containers.

**Q2. What is dockerd?**

It is the Docker daemon responsible for managing Docker objects and handling Docker API requests.

**Q3. What is the difference between Docker CLI and Docker Daemon?**

Docker CLI sends commands to Docker Daemon, which performs container operations.

**Q4. Can Kubernetes run Docker containers?**

Yes. Kubernetes can run OCI-compatible images created using Docker through a supported CRI runtime.

**Q5. Is Docker Engine mandatory for Kubernetes?**

No.

**Q6. What is the purpose of the Docker group?**

It allows selected Linux users to communicate with Docker Daemon without using sudo, but it effectively grants root-equivalent access.

**Q7. How do you verify Docker installation?**

```bash
docker --version
docker info
docker run hello-world
```

**End of Docker Engine Installation**