# 06 - Kubernetes Pods

## Overview

A Pod is the smallest deployable unit in Kubernetes.

A Pod represents one or more containers that are deployed together on the same worker node.

Containers inside a Pod share:
- The same network namespace.
- The same Pod IP address.
- The same port space.
- Configured shared volumes.
- The same lifecycle boundary for Pod scheduling.

In most Kubernetes applications, a Pod contains one application container. However, Kubernetes also supports multiple containers inside a single Pod.

### What we will learn

- Pod architecture.
- Pod lifecycle and phases.
- Pod creation and deletion.
- Single-container and multi-container Pods.
- Init containers.
- Environment variables.
- Resource requests and limits.
- Liveness, readiness, and startup probes.
- Pod volumes and shared storage.
- Node selectors.
- Pod logs and troubleshooting.
- Common Pod failure states.

---

## 1. What is a Pod?

A Pod is an abstraction that groups one or more containers.

For example, suppose we want to deploy an Nginx web server.

Instead of directly deploying a container, Kubernetes creates a Pod that runs the Nginx container.

```text
Kubernetes Cluster
       |
       |
    Worker Node
       |
       |
    Nginx Pod
       |
       |
  Nginx Container
       |
       |
    Port 80
```

### Container vs Pod

| Container | Pod |
|---|---|
| Runs an application | Hosts one or more containers |
| Managed by a container runtime | Managed by Kubernetes |
| Has its own container filesystem | Can have shared Pod volumes |
| Has a container-specific network view | Containers share Pod networking |
| Cannot independently be scheduled by Kubernetes | Scheduled onto a worker node |

### Important concepts

1. A Pod is scheduled onto one worker node.
2. Containers in the same Pod share the Pod's IP address.
3. Containers communicate using `localhost`.
4. Containers can share volumes.
5. Kubernetes generally replaces failed Pods rather than repairing them in place.
6. Deployments and StatefulSets manage Pods in production environments.

---

## 2. Pod Architecture

A Pod contains one or more application containers and can also include init containers and infrastructure managed by the container runtime.

Example:

```text
                 Kubernetes Pod
              ___________________
             |                   |
             |   Pod IP Address  |
             |                   |
             |  _______________  |
             | |               | |
             | | Nginx         | |
             | | Container     | |
             | |_______________| |
             |                   |
             |  _______________  |
             | |               | |
             | | Sidecar       | |
             | | Container     | |
             | |_______________| |
             |                   |
             |  Shared Volume    |
             |___________________|
```

### Pause / Sandbox Container

Container runtimes commonly create a Pod sandbox to hold the Pod's shared namespaces and networking context.

This is sometimes associated with the pause container.

It provides the infrastructure needed for application containers to share the Pod's network namespace.

You can inspect containers through your container runtime tools, such as `crictl`, if your cluster uses containerd.

---

## 3. Creating a Basic Pod

Create a file named `pod-basic.yaml`.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx-basic
  labels:
    app: nginx
spec:
  containers:
    - name: nginx
      image: nginx:stable
      ports:
        - containerPort: 80
```

Apply the manifest:

```bash
kubectl apply -f manifests/pod-basic.yaml
```

Check Pod status:

```bash
kubectl get pods
kubectl get pods -o wide
```

Get detailed information:

```bash
kubectl describe pod nginx-basic
```

Check Pod YAML:

```bash
kubectl get pod nginx-basic -o yaml
```

Delete the Pod:

```bash
kubectl delete pod nginx-basic
```

### Create a Pod using imperative command

```bash
kubectl run nginx-test --image=nginx:stable
```

Generate a YAML manifest without creating the resource:

```bash
kubectl run nginx-test --image=nginx:stable --dry-run=client -o yaml
```

---

## 4. Pod Lifecycle

A Pod goes through different lifecycle phases during its existence.

### Pod lifecycle phases

| Phase | Description |
|---|---|
| Pending | Pod accepted, but not all containers are ready to run |
| Running | Pod is bound to a node and at least one container is running or starting |
| Succeeded | All containers completed successfully |
| Failed | All containers terminated and at least one failed |
| Unknown | Pod state cannot be determined |

### Lifecycle flow

```text
          Pod Created
               |
               v
            Pending
               |
               v
            Running
             /   \
            /     \
           v       v
       Succeeded  Failed
```

Important: `CrashLoopBackOff`, `ImagePullBackOff`, and `ContainerCreating` are not Pod phases. They are statuses or waiting reasons shown in container status information.

### Check Pod phase

```bash
kubectl get pod nginx-basic -o jsonpath='{.status.phase}'
```

Check container state:

```bash
kubectl get pod nginx-basic -o jsonpath='{.status.containerStatuses[*].state}'
```

### Pod restart policy

Kubernetes supports three Pod restart policies:

| Policy | Description |
|---|---|
| Always | Restart containers when they terminate |
| OnFailure | Restart containers when they exit with a failure |
| Never | Do not automatically restart terminated containers |

Example:

```yaml
spec:
  restartPolicy: Always
```

Important:
- `Always` is the default.
- `OnFailure` restarts containers only after unsuccessful termination.
- `Never` does not automatically restart a terminated container.
- A Deployment only supports the `Always` restart policy for its Pods.

---

## 5. Multi-Container Pods

A Pod can contain multiple containers.

Containers in the same Pod share:
- Network namespace.
- Pod IP address.
- Localhost communication.
- Volumes explicitly mounted by the containers.

### Example use case

Imagine we have:
- Main application container.
- Logging sidecar container.

The application writes logs to a shared volume. The sidecar reads those logs and processes them.

```text
               Kubernetes Pod
          ________________________
         |                        |
         |  Application Container |
         |           |            |
         |           v            |
         |      Shared Volume     |
         |           ^            |
         |           |            |
         |  Logging Sidecar       |
         |  Container             |
         |________________________|
```

### Example YAML

File: `manifests/pod-multi-container.yaml`

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: multi-container-pod
spec:
  containers:
    - name: nginx
      image: nginx:stable
      ports:
        - containerPort: 80
      volumeMounts:
        - name: shared-data
          mountPath: /usr/share/nginx/html

    - name: log-sidecar
      image: busybox:1.36
      command:
        - /bin/sh
        - -c
        - |
          while true; do
            date >> /shared/log.txt
            sleep 10
          done
      volumeMounts:
        - name: shared-data
          mountPath: /shared

  volumes:
    - name: shared-data
      emptyDir: {}
```

Apply:

```bash
kubectl apply -f manifests/pod-multi-container.yaml
```

Check both containers:

```bash
kubectl get pod multi-container-pod
```

View logs of the Nginx container:

```bash
kubectl logs multi-container-pod -c nginx
```

View logs of the sidecar:

```bash
kubectl logs multi-container-pod -c log-sidecar
```

Execute a command inside a particular container:

```bash
kubectl exec -it multi-container-pod -c nginx -- /bin/sh
```

Check the shared volume from the sidecar:

```bash
kubectl exec multi-container-pod -c log-sidecar -- cat /shared/log.txt
```

**Important:** Multiple containers in a Pod are not automatically isolated from each other at the network level. They share the same network namespace, so avoid assigning the same listening port to multiple containers.

---

## 6. Init Containers

Init containers run before the main application containers.

They are useful for:
- Waiting for a database or external dependency.
- Performing initialization tasks.
- Downloading initial configuration.
- Preparing shared files.
- Running setup scripts.

Init containers run sequentially. Each must complete successfully before the next init container starts.

### Architecture

```text
        Pod Created
             |
             v
       Init Container 1
             |
             v
       Init Container 2
             |
             v
     Application Container
             |
             v
          Running
```

### Example YAML

File: `manifests/pod-init-container.yaml`

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: init-container-pod
spec:
  initContainers:
    - name: init-setup
      image: busybox:1.36
      command:
        - /bin/sh
        - -c
        - |
          echo "Initializing application..."
          sleep 10
          echo "Initialization complete"
          touch /work/ready.txt
      volumeMounts:
        - name: workdir
          mountPath: /work

  containers:
    - name: nginx
      image: nginx:stable
      volumeMounts:
        - name: workdir
          mountPath: /usr/share/nginx/html

  volumes:
    - name: workdir
      emptyDir: {}
```

Apply:

```bash
kubectl apply -f manifests/pod-init-container.yaml
```

Check init container status:

```bash
kubectl describe pod init-container-pod
```

Check init container logs:

```bash
kubectl logs init-container-pod -c init-setup
```

Verify the file from the application container:

```bash
kubectl exec init-container-pod -- ls -l /usr/share/nginx/html/
```

### Init Container vs Sidecar

| Init Container | Sidecar Container |
|---|---|
| Runs before application containers | Runs alongside application containers |
| Usually completes and exits | Usually continues running |
| Performs initialization | Supports the main application |
| Runs in sequence | Runs concurrently with app containers |

---

## 7. Environment Variables in Pods

Environment variables allow us to pass configuration to containers.

Example:

```yaml
env:
  - name: APP_ENV
    value: production

  - name: APP_PORT
    value: "8080"
```

### Complete example

File: `manifests/pod-env.yaml`

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: env-demo-pod
spec:
  containers:
    - name: nginx
      image: nginx:stable
      env:
        - name: APP_ENV
          value: development

        - name: APP_VERSION
          value: "1.0"

        - name: APP_PORT
          value: "8080"
```

Apply:

```bash
kubectl apply -f manifests/pod-env.yaml
```

Verify:

```bash
kubectl exec env-demo-pod -- printenv APP_ENV
kubectl exec env-demo-pod -- printenv APP_VERSION
kubectl exec env-demo-pod -- printenv APP_PORT
```

### Environment variables from ConfigMap

You can also inject configuration using ConfigMaps.

Example:

```yaml
envFrom:
  - configMapRef:
      name: app-config
```

### Environment variables from Secret

Sensitive values can be injected from Secrets.

```yaml
env:
  - name: DB_PASSWORD
    valueFrom:
      secretKeyRef:
        name: db-secret
        key: password
```

Remember that Kubernetes Secrets are not automatically encrypted in etcd by default. Configure encryption at rest and appropriate access controls.

---

## 8. Resource Requests and Limits

Kubernetes allows us to define CPU and memory requirements for containers.

### Resource Requests

Requests define the resources Kubernetes uses when scheduling a Pod.

For example:

```yaml
requests:
  cpu: "100m"
  memory: "128Mi"
```

This means the container requests:
- 100 millicores of CPU.
- 128 MiB of memory.

### Resource Limits

Limits define the maximum resource usage enforced for a container.

```yaml
limits:
  cpu: "500m"
  memory: "256Mi"
```

This means:
- CPU usage is limited to 500 millicores.
- Memory usage is limited to 256 MiB.

### CPU units

| Value | Meaning |
|---|---|
| 1 | 1 CPU core |
| 500m | 0.5 CPU core |
| 250m | 0.25 CPU core |
| 100m | 0.1 CPU core |

### Memory units

| Value | Meaning |
|---|---|
| 128Mi | 128 Mebibytes |
| 256Mi | 256 Mebibytes |
| 1Gi | 1 Gibibyte |
| 2Gi | 2 Gibibytes |

### Example YAML

File: `manifests/pod-resource-limits.yaml`

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: resource-demo-pod
spec:
  containers:
    - name: nginx
      image: nginx:stable
      resources:
        requests:
          cpu: "100m"
          memory: "128Mi"
        limits:
          cpu: "500m"
          memory: "256Mi"
```

Apply:

```bash
kubectl apply -f manifests/pod-resource-limits.yaml
```

Verify:

```bash
kubectl describe pod resource-demo-pod
kubectl get pod resource-demo-pod -o yaml
```

### What happens when limits are exceeded?

**CPU limit exceeded:**
- CPU is throttled.
- Container generally continues running.

**Memory limit exceeded:**
- The container may be terminated by the kernel due to an out-of-memory condition.
- Kubernetes may report `OOMKilled`.
- Restart behavior depends on the Pod restart policy and controller.

### Common Pod resource issues

| Status | Meaning |
|---|---|
| OOMKilled | Container terminated due to memory pressure |
| Pending | Pod may not fit on available nodes |
| CPU throttling | Container is constrained by its CPU limit |

---

## 9. Kubernetes Probes

Probes are health checks used by Kubernetes to determine the health and availability of containers.

There are three main types:

1. Liveness Probe.
2. Readiness Probe.
3. Startup Probe.

### Liveness Probe

Checks whether the application is still functioning.

If the liveness probe repeatedly fails, Kubernetes restarts the container.

Example:

```yaml
livenessProbe:
  httpGet:
    path: /
    port: 80
  initialDelaySeconds: 10
  periodSeconds: 10
```

### Readiness Probe

Checks whether the application is ready to receive traffic.

If readiness fails:
- The container is not necessarily restarted.
- The Pod is marked not ready.
- The Pod is removed from normal Service endpoint selection while it is unready.

Example:

```yaml
readinessProbe:
  httpGet:
    path: /
    port: 80
  initialDelaySeconds: 5
  periodSeconds: 5
```

### Startup Probe

Used for applications that need additional time to start.

Until the startup probe succeeds, Kubernetes does not run the configured liveness and readiness probes for that container.

Example:

```yaml
startupProbe:
  httpGet:
    path: /
    port: 80
  failureThreshold: 30
  periodSeconds: 10
```

### Probe comparison

| Probe | Purpose | What happens on failure? |
|---|---|---|
| Liveness | Checks whether the container should be restarted | Container is restarted after the configured failure threshold |
| Readiness | Checks whether the container can receive traffic | Pod becomes unready |
| Startup | Checks whether startup has completed | Container is restarted after the configured failure threshold |

### Supported probe methods

- HTTP GET
- TCP Socket
- Exec command
- gRPC (where supported by the Kubernetes version and configuration)

### Example YAML

File: `manifests/pod-probes.yaml`

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: probe-demo-pod
spec:
  containers:
    - name: nginx
      image: nginx:stable
      ports:
        - containerPort: 80

      startupProbe:
        httpGet:
          path: /
          port: 80
        failureThreshold: 30
        periodSeconds: 5

      livenessProbe:
        httpGet:
          path: /
          port: 80
        periodSeconds: 10
        failureThreshold: 3

      readinessProbe:
        httpGet:
          path: /
          port: 80
        periodSeconds: 5
        failureThreshold: 3
```

Apply:

```bash
kubectl apply -f manifests/pod-probes.yaml
```

Check:

```bash
kubectl describe pod probe-demo-pod
kubectl get pods
```

---

## 10. Pod Volumes

Containers have their own writable container filesystem. Data stored only in that filesystem can be lost when the container is replaced.

Kubernetes volumes provide storage that can be mounted into containers.

### Common volume types

| Volume | Description |
|---|---|
| emptyDir | Temporary storage associated with a Pod |
| hostPath | Mounts a path from the node filesystem |
| configMap | Exposes ConfigMap data as files |
| secret | Exposes Secret data as files |
| persistentVolumeClaim | Mounts storage requested through a PVC |

### emptyDir

An `emptyDir` volume is created when a Pod is assigned to a node.

It exists for the lifetime of the Pod and can be shared by its containers.

If the Pod is removed from the node, the `emptyDir` data is deleted.

### Example YAML

File: `manifests/pod-volume.yaml`

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: volume-demo-pod
spec:
  containers:
    - name: writer
      image: busybox:1.36
      command:
        - /bin/sh
        - -c
        - |
          while true; do
            date >> /data/output.txt
            sleep 10
          done
      volumeMounts:
        - name: shared-storage
          mountPath: /data

    - name: reader
      image: busybox:1.36
      command:
        - /bin/sh
        - -c
        - |
          while true; do
            cat /data/output.txt
            sleep 15
          done
      volumeMounts:
        - name: shared-storage
          mountPath: /data

  volumes:
    - name: shared-storage
      emptyDir: {}
```

Apply:

```bash
kubectl apply -f manifests/pod-volume.yaml
```

Check the reader logs:

```bash
kubectl logs volume-demo-pod -c reader
```

Inspect the shared file:

```bash
kubectl exec volume-demo-pod -c reader -- cat /data/output.txt
```

### Important

`emptyDir` is not persistent storage. For data that must survive Pod replacement, use a PersistentVolumeClaim or another suitable persistent storage mechanism.

---

## 11. Node Selector

A Node Selector allows you to schedule a Pod onto a node that has a specific label.

### Step 1: Check nodes

```bash
kubectl get nodes --show-labels
```

### Step 2: Add a label

```bash
kubectl label nodes <node-name> disktype=ssd
```

### Step 3: Create Pod YAML

File: `manifests/pod-node-selector.yaml`

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: node-selector-pod
spec:
  nodeSelector:
    disktype: ssd

  containers:
    - name: nginx
      image: nginx:stable
      ports:
        - containerPort: 80
```

### Step 4: Apply

```bash
kubectl apply -f manifests/pod-node-selector.yaml
```

### Step 5: Verify

```bash
kubectl get pods -o wide
```

The Pod should be scheduled on a node with the label `disktype=ssd`.

If no eligible node exists, the Pod remains Pending.

Remove the label when finished:

```bash
kubectl label nodes <node-name> disktype-
```

---

## 12. Pod Logs and Debugging

Logs are one of the most important tools for troubleshooting Kubernetes workloads.

### View Pod logs

```bash
kubectl logs nginx-basic
```

### Follow logs in real time

```bash
kubectl logs -f nginx-basic
```

### View logs from a specific container

```bash
kubectl logs multi-container-pod -c nginx
```

### View previous container logs

Useful when a container has restarted:

```bash
kubectl logs <pod-name> --previous
```

### Execute commands inside a Pod

```bash
kubectl exec -it nginx-basic -- /bin/sh
```

For a multi-container Pod:

```bash
kubectl exec -it multi-container-pod -c nginx -- /bin/sh
```

### Describe a Pod

```bash
kubectl describe pod <pod-name>
```

### Check events

```bash
kubectl get events --sort-by=.metadata.creationTimestamp
```

### Check resource usage

```bash
kubectl top pods
kubectl top nodes
```

These metrics commands require the Metrics Server or another compatible metrics provider.

---

## 13. Common Pod States and Errors

| State / Error | Meaning | Troubleshooting |
|---|---|---|
| Pending | Pod has not started running | Check scheduling events and resource availability |
| ContainerCreating | Container is being prepared | Check image pulls, volumes, and runtime |
| ImagePullBackOff | Image pull repeatedly failed | Check image name, tag, credentials, and registry |
| ErrImagePull | Image pull failed | Inspect Pod events |
| CrashLoopBackOff | Container repeatedly exits and restarts | Check current and previous logs |
| OOMKilled | Container exceeded available memory | Review memory usage and limits |
| CreateContainerConfigError | Container configuration could not be prepared | Check ConfigMaps, Secrets, and references |
| Evicted | Kubelet evicted the Pod | Check node memory, disk, and ephemeral storage pressure |

### Troubleshooting workflow

```bash
# 1. Check Pod status
kubectl get pods -o wide

# 2. Describe Pod
kubectl describe pod <pod-name>

# 3. Check logs
kubectl logs <pod-name>

# 4. Check previous logs
kubectl logs <pod-name> --previous

# 5. Check namespace events
kubectl get events --sort-by=.metadata.creationTimestamp

# 6. Check node resources
kubectl describe node <node-name>
```

---

## 14. CrashLoopBackOff Practical

Create a Pod with a command that exits unsuccessfully.

File: `manifests/pod-crashloop.yaml`

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: crashloop-demo
spec:
  containers:
    - name: failing-container
      image: busybox:1.36
      command:
        - /bin/sh
        - -c
        - |
          echo "Application started"
          echo "Simulating failure"
          exit 1
```

Apply:

```bash
kubectl apply -f manifests/pod-crashloop.yaml
```

Watch:

```bash
kubectl get pods -w
```

Inspect:

```bash
kubectl describe pod crashloop-demo
kubectl logs crashloop-demo
kubectl logs crashloop-demo --previous
```

You should observe the container repeatedly terminating and being restarted according to the Pod restart policy.

Clean up:

```bash
kubectl delete -f manifests/pod-crashloop.yaml
```

---

## 15. Important Pod Commands Cheat Sheet

```bash
# Create Pod
kubectl run nginx --image=nginx:stable

# Create Pod using YAML
kubectl apply -f pod.yaml

# List Pods
kubectl get pods

# List Pods across namespaces
kubectl get pods -A

# Get detailed Pod information
kubectl describe pod <pod-name>

# Get Pod IP and node
kubectl get pods -o wide

# View Pod YAML
kubectl get pod <pod-name> -o yaml

# View Pod logs
kubectl logs <pod-name>

# Follow logs
kubectl logs -f <pod-name>

# Previous container logs
kubectl logs <pod-name> --previous

# Execute command inside Pod
kubectl exec -it <pod-name> -- /bin/sh

# Execute command in a specific container
kubectl exec -it <pod-name> -c <container-name> -- /bin/sh

# Copy file into Pod
kubectl cp local.txt <pod-name>:/tmp/local.txt

# Copy file from Pod
kubectl cp <pod-name>:/tmp/output.txt ./output.txt

# Delete Pod
kubectl delete pod <pod-name>

# Watch Pod status
kubectl get pods -w

# Check resource usage
kubectl top pods
```

---

## 16. Hands-on Practice

Complete these exercises:

1. Create a basic Nginx Pod.
2. Create a multi-container Pod with a shared `emptyDir` volume.
3. Execute commands inside individual containers.
4. Create a Pod with an init container.
5. Pass environment variables to a container.
6. Configure CPU and memory requests and limits.
7. Configure liveness and readiness probes.
8. Create a Pod using an `emptyDir` volume.
9. Add a node label and schedule a Pod using `nodeSelector`.
10. Intentionally create a CrashLoopBackOff condition and troubleshoot it.
11. Delete all test Pods after completing the exercises.

### Suggested practice order

```text
1. pod-basic.yaml
2. pod-multi-container.yaml
3. pod-init-container.yaml
4. pod-env.yaml
5. pod-resource-limits.yaml
6. pod-probes.yaml
7. pod-volume.yaml
8. pod-node-selector.yaml
9. pod-crashloop.yaml
```

---

## 17. Kubernetes Pod Interview Questions

1. What is a Pod in Kubernetes?
2. Why does Kubernetes use Pods instead of deploying containers directly?
3. Can a Pod contain multiple containers?
4. Do containers inside the same Pod share an IP address?
5. How do containers communicate inside the same Pod?
6. What is the purpose of the pause container?
7. What are the different Pod lifecycle phases?
8. What is the difference between Pending and Running?
9. What is CrashLoopBackOff?
10. What is ImagePullBackOff?
11. What is the difference between a Pod and a Deployment?
12. What is an init container?
13. What is a sidecar container?
14. What is the difference between init containers and sidecar containers?
15. What is an emptyDir volume?
16. Does emptyDir survive Pod deletion?
17. What is the difference between resource requests and limits?
18. What happens when a container exceeds its CPU limit?
19. What happens when a container exceeds its memory limit?
20. What is OOMKilled?
21. What is a liveness probe?
22. What is a readiness probe?
23. What is a startup probe?
24. What happens when a readiness probe fails?
25. What happens when a liveness probe fails?
26. How do you view logs of a particular container in a multi-container Pod?
27. How do you view logs from a previously terminated container?
28. What is a nodeSelector?
29. How do you schedule a Pod on a particular node?
30. How do you troubleshoot a Pod stuck in Pending state?

---

## Key Takeaways

- A Pod is the smallest deployable unit in Kubernetes.
- One Pod can contain one or multiple containers.
- Containers in the same Pod share networking and can share volumes.
- Init containers run before application containers.
- Resource requests influence scheduling; limits constrain resource consumption.
- Liveness, readiness, and startup probes serve different purposes.
- `emptyDir` is temporary storage tied to the Pod's lifetime.
- `kubectl describe`, `kubectl logs`, and `kubectl get events` are essential troubleshooting tools.
- Deployments are generally preferred over manually managing standalone Pods for stateless applications.