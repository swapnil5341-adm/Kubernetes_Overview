# Module 23 – Kubernetes Troubleshooting

## 1. Learning Objectives

By the end of this module, you should be able to:

- Follow a structured troubleshooting methodology.
- Diagnose Pods stuck in Pending, ImagePullBackOff and CrashLoopBackOff.
- Troubleshoot Deployments and ReplicaSets.
- Diagnose Services with missing endpoints.
- Troubleshoot Pod-to-Pod and Pod-to-Service communication.
- Debug CoreDNS and DNS resolution.
- Troubleshoot PersistentVolumes and PersistentVolumeClaims.
- Diagnose scheduling and resource problems.
- Investigate node NotReady conditions.
- Debug kubelet and container runtime issues.
- Use `kubectl debug`, `crictl`, `journalctl` and Linux networking tools.
- Build a practical troubleshooting checklist for production incidents.

---

## 2. Kubernetes Troubleshooting Methodology

Do not randomly delete Pods or restart components when an application fails.

Use a systematic process.

### Troubleshooting flow

```text
Incident / Application Failure
             |
             v
     Identify the Symptom
             |
             v
     Check Cluster Health
             |
             v
     Identify the Failing Layer
             |
       +-----+------+
       |            |
       v            v
    Workload      Cluster
       |            |
       v            v
    Pod Logs     Node Status
    Events       Kubelet
    Probes       Container Runtime
    Resources    Control Plane
       |            |
       +-----+------+
             |
             v
     Find Root Cause
             |
             v
      Apply Correction
             |
             v
       Verify Recovery
             |
             v
    Document Root Cause
```

### Step 1: Check the cluster

```bash
kubectl cluster-info
kubectl get nodes -o wide
kubectl get pods -A
kubectl get namespaces
```

### Step 2: Check recent events

```bash
kubectl get events -A \
  --sort-by=.metadata.creationTimestamp
```

Events often reveal scheduling failures, image pull failures, probe failures and volume mount problems.

### Step 3: Inspect the failing resource

```bash
kubectl describe pod POD_NAME -n NAMESPACE
kubectl describe deployment DEPLOYMENT_NAME -n NAMESPACE
kubectl describe service SERVICE_NAME -n NAMESPACE
```

### Step 4: Check logs

```bash
kubectl logs POD_NAME -n NAMESPACE

kubectl logs POD_NAME -n NAMESPACE --previous

kubectl logs POD_NAME -n NAMESPACE -c CONTAINER_NAME
```

### Step 5: Verify the fix

```bash
kubectl get pods -n NAMESPACE -w
kubectl get events -n NAMESPACE
kubectl rollout status deployment/DEPLOYMENT_NAME -n NAMESPACE
```

**Important:** Always distinguish the symptom from the root cause. For example, `CrashLoopBackOff` is a restart/backoff state, not the underlying application error.

---

## 3. Essential Troubleshooting Commands

### Resource inspection

```bash
kubectl get all -A
kubectl get pods -A -o wide
kubectl get nodes -o wide
kubectl get deployments -A
kubectl get replicasets -A
kubectl get services -A
kubectl get endpointslices -A
```

### Detailed inspection

```bash
kubectl describe pod POD_NAME -n NAMESPACE
kubectl describe node NODE_NAME
kubectl describe deployment DEPLOYMENT_NAME -n NAMESPACE
kubectl describe service SERVICE_NAME -n NAMESPACE
```

### Logs

```bash
kubectl logs POD_NAME -n NAMESPACE
kubectl logs POD_NAME -n NAMESPACE --previous
kubectl logs POD_NAME -n NAMESPACE -c CONTAINER_NAME
kubectl logs -f POD_NAME -n NAMESPACE
kubectl logs deployment/DEPLOYMENT_NAME -n NAMESPACE
```

### YAML and JSON inspection

```bash
kubectl get pod POD_NAME -n NAMESPACE -o yaml

kubectl get deployment DEPLOYMENT_NAME \
  -n NAMESPACE -o yaml

kubectl get pod POD_NAME -n NAMESPACE -o json
```

### Resource usage

```bash
kubectl top nodes
kubectl top pods -A
kubectl top pods -n NAMESPACE --containers
```

These commands require a working Metrics API, commonly provided by Metrics Server.

### API resource discovery

```bash
kubectl api-resources
kubectl explain pod.spec
kubectl explain deployment.spec
kubectl explain service.spec
```

---

## 4. Troubleshooting Pod States

Pod status and container state are not the same thing. A Pod may show `Running` while one of its containers is unhealthy or restarting.

### 4.1 Pending

**Meaning:** The Pod has not yet been scheduled to a node, or it is waiting on a later startup operation such as volume setup.

Common causes:

- Insufficient CPU or memory.
- Node selector does not match any node.
- Node affinity cannot be satisfied.
- Untolerated taints.
- PersistentVolumeClaim not bound.
- Scheduling constraints conflict.

Check:

```bash
kubectl get pods -o wide

kubectl describe pod POD_NAME -n NAMESPACE

kubectl get nodes

kubectl describe nodes
```

Look for events such as:

```text
FailedScheduling
Insufficient cpu
Insufficient memory
node(s) had untolerated taint
persistentvolumeclaim not found
```

Possible fixes:

- Reduce resource requests if they are unnecessarily high.
- Add capacity to the cluster.
- Correct node selectors and affinity.
- Add appropriate tolerations when intended.
- Resolve PVC binding problems.

Do not lower resource requests without considering the application's actual requirements.

### 4.2 ImagePullBackOff

**Meaning:** Kubernetes cannot pull the container image and is retrying with backoff.

Common causes:

- Incorrect image name.
- Invalid tag.
- Private registry without valid credentials.
- Registry authentication failure.
- Registry unavailable.
- Network or DNS problem.

Check:

```bash
kubectl describe pod POD_NAME -n NAMESPACE
```

Example event:

```text
Failed to pull image "nginx:invalid-tag"
```

Verify image availability:

```bash
kubectl get pod POD_NAME -n NAMESPACE -o yaml
```

For a private registry, inspect the imagePullSecrets configuration:

```bash
kubectl get pod POD_NAME -n NAMESPACE \
  -o jsonpath='{.spec.imagePullSecrets}'
```

Check that the Secret exists in the same namespace:

```bash
kubectl get secrets -n NAMESPACE
```

Possible fixes:

- Correct the repository and tag.
- Push the image to the registry.
- Configure a valid image pull Secret.
- Fix registry connectivity or credentials.

### 4.3 ErrImagePull

This is the immediate image-pull failure. If Kubernetes retries and backs off, the displayed state commonly becomes `ImagePullBackOff`.

Investigate the actual `Failed to pull image` event to identify the reason.

### 4.4 CrashLoopBackOff

**Meaning:** A container repeatedly exits or is terminated, and Kubernetes delays subsequent restart attempts.

Common causes:

- Application crashes.
- Incorrect startup command.
- Missing environment variables.
- Invalid configuration.
- Missing mounted files.
- Database connection failures.
- Liveness or startup probe failures.
- OOM termination.

Check:

```bash
kubectl get pod POD_NAME -n NAMESPACE

kubectl describe pod POD_NAME -n NAMESPACE

kubectl logs POD_NAME -n NAMESPACE

kubectl logs POD_NAME -n NAMESPACE --previous
```

Inspect the last termination reason:

```bash
kubectl get pod POD_NAME -n NAMESPACE \
  -o jsonpath='{.status.containerStatuses[*].lastState.terminated.reason}'

echo
```

Inspect exit codes:

```bash
kubectl get pod POD_NAME -n NAMESPACE \
  -o jsonpath='{.status.containerStatuses[*].lastState.terminated.exitCode}'

echo
```

Common exit-code interpretations:

| Exit code | Common interpretation |
|---|---|
| 0 | Process exited successfully |
| 1 | Application error, often generic |
| 2 | Incorrect command or application-specific usage error |
| 126 | Command found but cannot be executed |
| 127 | Command not found |
| 137 | Process received SIGKILL; possible OOM termination |
| 139 | Segmentation fault |
| 143 | Process received SIGTERM |

Exit codes are clues, not definitive diagnoses. For example, exit code 137 alone does not prove an OOM kill. Check the termination reason and Pod events.

### 4.5 OOMKilled

**Meaning:** A container was terminated because it exceeded an applicable memory limit or was killed during memory pressure.

Check:

```bash
kubectl describe pod POD_NAME -n NAMESPACE

kubectl get pod POD_NAME -n NAMESPACE \
  -o jsonpath='{.status.containerStatuses[*].lastState.terminated.reason}'

kubectl top pod POD_NAME -n NAMESPACE --containers
```

Possible fixes:

- Investigate memory consumption.
- Fix memory leaks.
- Set realistic memory requests and limits.
- Optimize application behavior.
- Add node capacity if node memory pressure is involved.

Do not simply increase the memory limit without checking node capacity.

### 4.6 ContainerCreating

Common causes:

- Volume mount failures.
- CNI network setup failures.
- Image extraction delays.
- Container runtime issues.
- Secret or ConfigMap mount problems.

Check:

```bash
kubectl describe pod POD_NAME -n NAMESPACE

kubectl get events -n NAMESPACE \
  --sort-by=.metadata.creationTimestamp
```

### 4.7 Terminating

Common causes:

- Long-running termination grace period.
- Application does not exit after SIGTERM.
- PreStop hook taking too long.
- Finalizers blocking object deletion.
- Node or kubelet unavailable.

Inspect:

```bash
kubectl get pod POD_NAME -n NAMESPACE -o yaml
kubectl describe pod POD_NAME -n NAMESPACE
```

Check:

- `terminationGracePeriodSeconds`
- `preStop` lifecycle hook
- `metadata.finalizers`
- Node health

Avoid force-deleting Pods as a routine fix. Force deletion removes the API object without confirming that the process has stopped on the node.

---

## 5. Troubleshooting Deployments and ReplicaSets

A Deployment can exist while its Pods are unavailable.

Check:

```bash
kubectl get deployments -A
kubectl get replicasets -A
kubectl get pods -A
```

Inspect:

```bash
kubectl describe deployment DEPLOYMENT_NAME -n NAMESPACE
kubectl describe replicaset REPLICASET_NAME -n NAMESPACE
```

Check rollout:

```bash
kubectl rollout status deployment/DEPLOYMENT_NAME -n NAMESPACE

kubectl rollout history deployment/DEPLOYMENT_NAME -n NAMESPACE
```

Common causes:

- Invalid container image.
- Incorrect Pod template.
- Missing ConfigMap or Secret.
- Insufficient cluster resources.
- Readiness probe failure.
- Incorrect selector or labels.
- Admission policy rejection.

### Deployment has zero available replicas

Compare desired and available replicas:

```bash
kubectl get deployment DEPLOYMENT_NAME -n NAMESPACE
```

Inspect the Pods and events:

```bash
kubectl get pods -n NAMESPACE -o wide

kubectl describe deployment DEPLOYMENT_NAME -n NAMESPACE
```

### Rollback

If a rollout has introduced a bad Pod template:

```bash
kubectl rollout undo deployment/DEPLOYMENT_NAME \
  -n NAMESPACE
```

Verify:

```bash
kubectl rollout status deployment/DEPLOYMENT_NAME \
  -n NAMESPACE
```

Remember: a Deployment rollback does not automatically reverse database migrations or external changes.

---

## 6. Troubleshooting Services

A Service can exist and still fail to route traffic.

Use this sequence:

```text
Service Not Working
        |
        v
Check Service Configuration
        |
        v
Check Selector and Pod Labels
        |
        v
Check EndpointSlices
        |
        v
Check targetPort
        |
        v
Test Pod IP
        |
        v
Test Service ClusterIP
        |
        v
Test Service DNS
```

### Step 1: Inspect Service

```bash
kubectl get svc -n NAMESPACE

kubectl describe svc SERVICE_NAME -n NAMESPACE
```

### Step 2: Check selector

```bash
kubectl get svc SERVICE_NAME -n NAMESPACE \
  -o yaml

kubectl get pods -n NAMESPACE --show-labels
```

Make sure Service selectors match Pod labels.

### Step 3: Check EndpointSlices

```bash
kubectl get endpointslices \
  -n NAMESPACE \
  -l kubernetes.io/service-name=SERVICE_NAME
```

If there are no ready endpoints, investigate the selector, Pod readiness and target port.

### Step 4: Verify targetPort

Example:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-service
spec:
  selector:
    app: nginx
  ports:
    - port: 80
      targetPort: 8080
```

If the application listens on port 80 but the Service sends traffic to 8080, requests will fail.

### Step 5: Test connectivity

From a temporary debug Pod:

```bash
kubectl run network-test \
  --image=busybox:1.36 \
  --restart=Never \
  -- sleep 3600
```

Test Service DNS:

```bash
kubectl exec network-test -- \
  nslookup nginx-service.NAMESPACE.svc.cluster.local
```

Test the Service IP:

```bash
kubectl get svc nginx-service -n NAMESPACE
```

Then:

```bash
kubectl exec network-test -- \
  wget -qO- http://SERVICE_CLUSTER_IP:80
```

Use an appropriate client image if your test requires tools that BusyBox does not include.

### Common Service problems

| Symptom | Possible cause |
|---|---|
| Service has no endpoints | Selector mismatch or no ready Pods |
| DNS works, connection refused | Application not listening on target port |
| Service IP works, DNS fails | DNS or resolver issue |
| Pod IP works, Service IP fails | Service routing or proxy dataplane issue |
| Works within namespace only | Cross-namespace DNS name missing |

---

## 7. Troubleshooting Kubernetes DNS

Kubernetes normally uses CoreDNS to resolve Service and Pod DNS records.

Service DNS format:

```text
SERVICE_NAME.NAMESPACE.svc.cluster.local
```

Example:

```text
backend.default.svc.cluster.local
```

### Step 1: Check CoreDNS Pods

```bash
kubectl get pods -n kube-system -l k8s-app=kube-dns
```

### Step 2: Check CoreDNS Service

```bash
kubectl get svc -n kube-system
```

### Step 3: Check CoreDNS logs

```bash
kubectl logs -n kube-system \
  -l k8s-app=kube-dns
```

### Step 4: Check Pod DNS configuration

```bash
kubectl exec DNS_TEST_POD -- cat /etc/resolv.conf
```

Look for the configured nameserver and search domains.

### Step 5: Test DNS resolution

```bash
kubectl exec DNS_TEST_POD -- \
  nslookup kubernetes.default
```

Test a Service:

```bash
kubectl exec DNS_TEST_POD -- \
  nslookup backend.default.svc.cluster.local
```

### Common DNS problems

- CoreDNS Pods are not running.
- CoreDNS Service is unavailable.
- Incorrect Pod DNS policy.
- Network connectivity to the DNS Service is broken.
- Service name or namespace is incorrect.
- NetworkPolicy blocks DNS traffic.
- Custom upstream DNS configuration is incorrect.

Do not restart CoreDNS before checking its status, logs and connectivity.

---

## 8. Troubleshooting PersistentVolumes and PVCs

Storage problems commonly prevent Pods from starting.

Check:

```bash
kubectl get pv
kubectl get pvc -A
kubectl get storageclass
```

### PVC Pending

Common causes:

- No matching PV.
- No default StorageClass.
- Incorrect access mode.
- Requested storage capacity unavailable.
- Dynamic provisioner failure.
- WaitForFirstConsumer awaiting a scheduled consumer Pod.

Inspect:

```bash
kubectl describe pvc PVC_NAME -n NAMESPACE
```

Check StorageClass:

```bash
kubectl describe storageclass STORAGE_CLASS_NAME
```

### Pod stuck in ContainerCreating due to volume mount

Check:

```bash
kubectl describe pod POD_NAME -n NAMESPACE
kubectl describe pvc PVC_NAME -n NAMESPACE
kubectl describe pv PV_NAME
```

Common events:

```text
FailedMount
FailedAttachVolume
Multi-Attach error
MountVolume.SetUp failed
```

Possible causes:

- PVC is not bound.
- Storage backend is unavailable.
- Volume is attached to another node.
- Access mode is incompatible.
- Filesystem or mount configuration is invalid.
- CSI driver is unhealthy.

### Important AWS EBS consideration

EBS volumes are Availability Zone specific. A Pod may fail to schedule or attach storage if the volume is in a different Availability Zone from the selected node.

Check node and PV topology before changing scheduling constraints.

---

## 9. Troubleshooting Scheduling Problems

The Kubernetes Scheduler decides which eligible node should run a Pod.

A Pod may remain Pending if no node satisfies all scheduling constraints.

Check:

```bash
kubectl describe pod POD_NAME -n NAMESPACE

kubectl get nodes --show-labels

kubectl describe nodes
```

### Common causes

#### Insufficient CPU or memory

```text
0/2 nodes are available: Insufficient cpu.
```

Check:

```bash
kubectl describe nodes
kubectl top nodes
```

#### Node selector mismatch

Inspect:

```bash
kubectl get nodes --show-labels
```

Compare the node labels with:

```yaml
spec:
  nodeSelector:
    disktype: ssd
```

#### Taints and tolerations

Check:

```bash
kubectl describe node NODE_NAME
```

A node may have a taint that prevents Pods from scheduling unless they tolerate it.

#### Affinity and anti-affinity

Inspect:

```bash
kubectl get pod POD_NAME -n NAMESPACE -o yaml
```

Check:

- `nodeAffinity`
- `podAffinity`
- `podAntiAffinity`
- topology spread constraints

#### Node cordoned

Check:

```bash
kubectl get nodes
```

If a node is intentionally marked SchedulingDisabled, new Pods will not be scheduled there.

Only uncordon it when it is healthy and intended to accept workloads:

```bash
kubectl uncordon NODE_NAME
```

---

## 10. Troubleshooting Resource Problems

### Check CPU and memory

```bash
kubectl top nodes
kubectl top pods -A
```

### Inspect requests and limits

```bash
kubectl get pod POD_NAME -n NAMESPACE -o yaml
```

### Common symptoms

| Symptom | Possible issue |
|---|---|
| Pending | Insufficient requested CPU or memory |
| OOMKilled | Container exceeded memory allowance or was killed under memory pressure |
| CPU throttling | CPU limit is restrictive |
| Node MemoryPressure | Node memory is low |
| Node DiskPressure | Node storage is low |
| Evicted | Kubelet evicted a Pod due to node pressure or configured eviction behavior |

### Check node conditions

```bash
kubectl describe node NODE_NAME
```

Inspect:

- MemoryPressure
- DiskPressure
- PIDPressure
- Ready

### Check Linux disk and memory

On the affected node:

```bash
free -h
df -h
df -i
uptime
top
```

Check disk I/O if the node appears slow:

```bash
iostat -xz 1 5
```

`iostat` may require the `sysstat` package.

---

## 11. Troubleshooting Node NotReady

A Node can become NotReady if kubelet cannot report healthy status or the node experiences problems.

Check:

```bash
kubectl get nodes -o wide

kubectl describe node NODE_NAME
```

Look for:

- Kubelet stopped or unhealthy.
- Node network unavailable.
- Container runtime failure.
- Disk pressure.
- Memory pressure.
- Node unreachable.
- Certificate or API communication problems.

### On the affected node

For a systemd-based Linux node:

```bash
sudo systemctl status kubelet
sudo journalctl -u kubelet -n 100 --no-pager
```

Check container runtime:

```bash
sudo systemctl status containerd
sudo journalctl -u containerd -n 100 --no-pager
```

Check runtime sockets and containers:

```bash
sudo crictl info
sudo crictl ps -a
sudo crictl pods
```

If `crictl` is not configured, specify the correct runtime endpoint in its configuration. Do not assume every cluster uses the same socket.

### Check node connectivity

```bash
ip addr
ip route
ping -c 3 API_SERVER_IP
```

Use an appropriate network test; ICMP may be blocked even when TCP connectivity works.

### Possible fixes

- Restore node network connectivity.
- Resolve disk or memory pressure.
- Restart a failed service only after checking its logs and state.
- Correct runtime configuration.
- Resolve certificate or API connectivity issues.
- Replace or repair a failed node if recovery is not practical.

---

## 12. Troubleshooting kubelet and Container Runtime

Kubelet communicates with the API Server and manages Pods on each node.

The container runtime pulls images and runs containers.

### Check kubelet

```bash
sudo systemctl status kubelet

sudo journalctl -u kubelet \
  --since "30 minutes ago" \
  --no-pager
```

### Check containerd

```bash
sudo systemctl status containerd

sudo journalctl -u containerd \
  --since "30 minutes ago" \
  --no-pager
```

### Check runtime with crictl

```bash
sudo crictl info
sudo crictl ps -a
sudo crictl images
sudo crictl pods
```

### Common issues

- Runtime socket unavailable.
- Image pull failures.
- Cgroup driver mismatch.
- Runtime service stopped.
- Kubelet configuration incorrect.
- Certificate expiration.
- Node unable to contact API Server.

Do not restart kubelet or containerd blindly on production nodes. Understand the impact on workloads and follow your cluster's maintenance procedures.

---

## 13. Troubleshooting Control Plane Components

In kubeadm clusters, control-plane components commonly run as static Pods managed by kubelet.

Typical components:

- kube-apiserver
- kube-controller-manager
- kube-scheduler
- etcd

Check:

```bash
kubectl get pods -n kube-system -o wide
```

On a kubeadm control-plane node, inspect static Pod manifests:

```bash
sudo ls -l /etc/kubernetes/manifests/
```

Check containers through the runtime:

```bash
sudo crictl ps -a
```

Check kubelet logs:

```bash
sudo journalctl -u kubelet -n 200 --no-pager
```

If the API Server is unavailable, `kubectl` may not work. In that situation, inspect node services, runtime state, static Pod manifests and component logs directly from the control-plane node.

### etcd warning

etcd contains critical cluster state. Do not delete its data directory, manually edit its database or recreate it as a troubleshooting shortcut.

Before performing recovery operations:

- Understand whether the cluster is single-member or multi-member.
- Confirm backup and snapshot availability.
- Verify etcd health.
- Follow the documented recovery process for the specific cluster.

---

## 14. Advanced Debugging with kubectl debug

Sometimes an application image does not include a shell or troubleshooting tools.

`kubectl debug` can help create an ephemeral debugging container or a debugging copy, depending on the chosen command.

### Debug a running Pod with an ephemeral container

```bash
kubectl debug -it POD_NAME \
  -n NAMESPACE \
  --image=busybox:1.36 \
  --target=CONTAINER_NAME
```

This is useful when the application container lacks tools.

Ephemeral containers are intended for troubleshooting and are not restarted like normal application containers.

### Create a debugging copy of a Pod

```bash
kubectl debug POD_NAME \
  -n NAMESPACE \
  -it \
  --copy-to=debug-copy \
  --image=ubuntu:24.04
```

Use a suitable command or shell for the debug image and inspect the resulting Pod.

### Debug a node

```bash
kubectl debug node/NODE_NAME \
  -it \
  --image=ubuntu:24.04
```

Node debugging has security implications and may expose host namespaces or filesystem information depending on the debug profile and permissions. Use it only with appropriate authorization.

---

## 15. Real-World Troubleshooting Scenarios

### Scenario 1: Application is not accessible

Symptoms:

- Pod is Running.
- Service exists.
- Application is not responding.

Investigate:

```bash
kubectl get pods -o wide
kubectl get svc
kubectl get endpointslices
kubectl describe svc SERVICE_NAME
kubectl logs POD_NAME
```

Then test:

1. Application inside its container.
2. Pod IP and port.
3. Service ClusterIP.
4. Service DNS.
5. External exposure path, such as Ingress or LoadBalancer.

Do not assume that a Running Pod means the application is accepting requests.

### Scenario 2: Deployment update caused downtime

Investigate:

```bash
kubectl rollout history deployment/APP
kubectl rollout status deployment/APP
kubectl get pods -o wide
kubectl describe deployment APP
```

Check:

- Readiness probe.
- Rolling update configuration.
- New image.
- Startup duration.
- Application compatibility.
- Available capacity.

Rollback if appropriate:

```bash
kubectl rollout undo deployment/APP
```

### Scenario 3: Application cannot connect to database

Check:

```bash
kubectl get svc -n NAMESPACE
kubectl get endpointslices -n NAMESPACE
kubectl get pods -n NAMESPACE
```

From an application or debug Pod:

```bash
nslookup database-service.NAMESPACE.svc.cluster.local
```

Then test the database port with an available network utility.

Investigate:

- DNS.
- Service selector.
- Database Pod readiness.
- Credentials and Secrets.
- NetworkPolicies.
- Database listener and port.
- Database connection limits.

### Scenario 4: Pods are randomly evicted

Check:

```bash
kubectl get events -A --sort-by=.metadata.creationTimestamp
kubectl describe node NODE_NAME
kubectl get pods -A
```

On the node:

```bash
free -h
df -h
df -i
```

Investigate memory, ephemeral storage, inode and node pressure conditions.

### Scenario 5: A Pod works on one node but not another

Investigate:

- Node labels and taints.
- Node-specific network problems.
- CNI health.
- Node-local storage.
- Image availability.
- Runtime configuration.
- Security settings.
- Availability Zone or storage topology.

Useful commands:

```bash
kubectl get pod POD_NAME -o wide -n NAMESPACE
kubectl describe node NODE_NAME
kubectl get pods -n kube-system -o wide
```

---

## 16. Practical Lab 1 – Troubleshoot ImagePullBackOff

Create a Deployment using a deliberately invalid image tag.

```bash
kubectl create deployment bad-image \
  --image=nginx:invalid-tag
```

Inspect:

```bash
kubectl get pods
kubectl describe pods -l app=bad-image
```

Find the image pull error in the events.

Fix the image:

```bash
kubectl set image deployment/bad-image \
  nginx=nginx:stable
```

Verify:

```bash
kubectl rollout status deployment/bad-image
kubectl get pods
```

Cleanup:

```bash
kubectl delete deployment bad-image
```

---

## 17. Practical Lab 2 – Troubleshoot CrashLoopBackOff

Create a Pod whose command exits unsuccessfully:

```bash
kubectl run crash-test \
  --image=busybox:1.36 \
  --restart=Always \
  -- /bin/sh -c 'echo "Application started"; exit 1'
```

Inspect:

```bash
kubectl get pod crash-test -w
```

In another terminal:

```bash
kubectl describe pod crash-test
kubectl logs crash-test
kubectl logs crash-test --previous
```

Identify the application exit and restart behavior.

Cleanup:

```bash
kubectl delete pod crash-test
```

---

## 18. Practical Lab 3 – Troubleshoot a Service Selector

Create a Deployment:

```bash
kubectl create deployment nginx \
  --image=nginx \
  --replicas=2
```

Create a Service with an incorrect selector:

```bash
kubectl expose deployment nginx \
  --name=nginx-service \
  --port=80 \
  --target-port=80
```

Change the Service selector to a label that does not match:

```bash
kubectl patch service nginx-service \
  -p '{"spec":{"selector":{"app":"wrong-label"}}}'
```

Check:

```bash
kubectl get pods --show-labels
kubectl get svc nginx-service
kubectl get endpointslices \
  -l kubernetes.io/service-name=nginx-service
```

Identify the mismatch.

Fix it:

```bash
kubectl patch service nginx-service \
  -p '{"spec":{"selector":{"app":"nginx"}}}'
```

Verify:

```bash
kubectl get endpointslices \
  -l kubernetes.io/service-name=nginx-service
```

Cleanup:

```bash
kubectl delete service nginx-service
kubectl delete deployment nginx
```

---

## 19. Practical Lab 4 – Troubleshoot DNS

Create a temporary debug Pod:

```bash
kubectl run dns-test \
  --image=busybox:1.36 \
  --restart=Never \
  -- sleep 3600
```

Check:

```bash
kubectl exec dns-test -- cat /etc/resolv.conf

kubectl exec dns-test -- \
  nslookup kubernetes.default

kubectl get pods -n kube-system
kubectl get svc -n kube-system
```

Investigate CoreDNS if the lookup fails.

Cleanup:

```bash
kubectl delete pod dns-test
```

---

## 20. Practical Lab 5 – Troubleshoot PVC Binding

Create a PVC that requests a StorageClass that does not exist:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: wrong-storage-pvc
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: nonexistent-storage-class
  resources:
    requests:
      storage: 1Gi
```

Apply:

```bash
kubectl apply -f wrong-storage-pvc.yaml
```

Inspect:

```bash
kubectl get pvc
kubectl describe pvc wrong-storage-pvc
kubectl get storageclass
```

Identify the missing StorageClass or provisioner.

Cleanup:

```bash
kubectl delete pvc wrong-storage-pvc
```

This lab intentionally creates a PVC that cannot bind through the named class. It is a diagnostic exercise, not a production storage configuration.

---

## 21. Production Troubleshooting Checklist

### Cluster

- [ ] API Server is reachable.
- [ ] All expected nodes are Ready.
- [ ] CoreDNS is healthy.
- [ ] CNI components are healthy.
- [ ] Control-plane components are healthy.
- [ ] No unexpected cluster-wide warning events.

### Workloads

- [ ] Pods are in expected states.
- [ ] Containers are not repeatedly restarting.
- [ ] Images can be pulled.
- [ ] ConfigMaps and Secrets are available.
- [ ] Readiness and liveness probes are correct.
- [ ] Deployments have the desired available replicas.

### Networking

- [ ] Service selectors match Pod labels.
- [ ] EndpointSlices contain expected endpoints.
- [ ] Application listens on the expected port.
- [ ] DNS resolves correctly.
- [ ] NetworkPolicies permit required traffic.
- [ ] Ingress and external routing are healthy.

### Storage

- [ ] PVCs are Bound.
- [ ] PVs are healthy.
- [ ] CSI drivers are healthy.
- [ ] Volumes can attach and mount.
- [ ] Node and storage topology are compatible.

### Infrastructure

- [ ] CPU and memory capacity are sufficient.
- [ ] Nodes do not have critical disk pressure.
- [ ] Kubelet is healthy.
- [ ] Container runtime is healthy.
- [ ] Network routes and connectivity are correct.
- [ ] Monitoring and logging are operational.

---

## 22. Troubleshooting Command Cheat Sheet

| Requirement | Command |
|---|---|
| Cluster health | `kubectl cluster-info` |
| Node status | `kubectl get nodes -o wide` |
| All Pods | `kubectl get pods -A -o wide` |
| Events | `kubectl get events -A --sort-by=.metadata.creationTimestamp` |
| Pod details | `kubectl describe pod POD -n NS` |
| Pod logs | `kubectl logs POD -n NS` |
| Previous logs | `kubectl logs POD -n NS --previous` |
| Resource usage | `kubectl top pods -A` |
| Service endpoints | `kubectl get endpointslices -A` |
| DNS Pods | `kubectl get pods -n kube-system` |
| PVC status | `kubectl get pvc -A` |
| Node details | `kubectl describe node NODE` |
| Rollout status | `kubectl rollout status deployment/APP` |
| Rollback | `kubectl rollout undo deployment/APP` |
| Kubelet status | `systemctl status kubelet` |
| Kubelet logs | `journalctl -u kubelet -n 100` |
| Runtime status | `systemctl status containerd` |
| Runtime containers | `crictl ps -a` |
| Disk usage | `df -h` |
| Memory usage | `free -h` |
| Network routes | `ip route` |

---

## 23. Interview Questions and Answers

### Q1. What is the first step when troubleshooting a Kubernetes application?

First, identify the scope of the issue: one Pod, one application, a namespace, a node or the entire cluster. Then inspect resource status, events, logs and dependencies to isolate the failing layer.

### Q2. What is CrashLoopBackOff?

It is a container restart backoff state. The container repeatedly exits or fails, and Kubernetes delays subsequent restart attempts. Application errors, invalid configuration, OOM termination and failed probes are common causes.

### Q3. What is ImagePullBackOff?

It means Kubernetes cannot pull the requested container image and is retrying with increasing delays. Common causes include an invalid image tag, missing registry credentials or registry connectivity problems.

### Q4. What is the difference between ErrImagePull and ImagePullBackOff?

ErrImagePull represents an image pull failure. ImagePullBackOff indicates Kubernetes is retrying the failed pull after applying a backoff delay.

### Q5. Why does a Pod remain in Pending?

The Pod may be waiting for scheduling or another startup operation. Common reasons include insufficient resources, affinity or selector constraints, untolerated taints and unbound PVCs. `kubectl describe pod` and its events are the best starting points.

### Q6. How do you troubleshoot a CrashLoopBackOff Pod?

I inspect `kubectl describe pod`, current and previous container logs, termination reason, exit code, resource limits and probe configuration. I then isolate whether the problem is application-related, configuration-related or infrastructure-related.

### Q7. What does OOMKilled mean?

It indicates the container was terminated due to memory-related enforcement. I would inspect its memory limit, actual usage, node memory pressure and application behavior before deciding whether to optimize memory or adjust resource allocation.

### Q8. Does exit code 137 always mean OOMKilled?

No. Exit code 137 commonly indicates termination by SIGKILL. OOM is one possible cause, but the termination reason, Pod events and node state must be checked to confirm it.

### Q9. How do you check logs of a previously crashed container?

Use:

```bash
kubectl logs POD_NAME --previous -n NAMESPACE
```

This retrieves logs from the previous terminated container instance when those logs are still available.

### Q10. How do you troubleshoot a Service with no endpoints?

I check the Service selector, Pod labels, Pod readiness and EndpointSlices. I also verify that the Service's targetPort points to the port where the application is listening.

### Q11. What are EndpointSlices?

EndpointSlices represent network endpoints associated with Kubernetes Services. They provide a scalable way to track Service backends and are used by Kubernetes networking components.

### Q12. A Pod is Running but the application is not accessible. What do you check?

I check application logs, listening ports, readiness, Service selectors, EndpointSlices, targetPort, DNS, NetworkPolicies and the external routing path. Running only indicates the container is running; it does not prove the application is serving requests.

### Q13. How do you troubleshoot Kubernetes DNS?

I check CoreDNS Pods and Service, inspect CoreDNS logs, verify the test Pod's resolver configuration, and run `nslookup kubernetes.default` and a namespace-qualified Service lookup. If DNS fails, I investigate CoreDNS, networking and NetworkPolicies.

### Q14. What is the fully qualified DNS name of a Kubernetes Service?

The normal format is:

```text
SERVICE_NAME.NAMESPACE.svc.cluster.local
```

The cluster domain can be customized, so `cluster.local` is not universal.

### Q15. How do you troubleshoot a PVC stuck in Pending?

I inspect the PVC events, available PVs and StorageClasses. I verify capacity, access modes, selectors, provisioner health and the binding mode. With WaitForFirstConsumer, I also inspect whether a consuming Pod can be scheduled.

### Q16. Why might a Pod fail to mount an EBS volume?

Possible causes include CSI driver problems, attachment failures, an incompatible access mode, an unavailable volume or an Availability Zone mismatch between the EBS volume and the selected node.

### Q17. What causes a node to become NotReady?

Possible causes include kubelet failure, runtime problems, network connectivity issues, resource pressure, certificate problems or failure to communicate with the control plane. I inspect Node conditions, kubelet logs and runtime health.

### Q18. How do you troubleshoot kubelet?

I check `systemctl status kubelet`, inspect `journalctl -u kubelet`, verify its configuration and API Server connectivity, and examine the container runtime. I also inspect the Node conditions from the control plane.

### Q19. What is crictl?

`crictl` is a command-line tool for interacting with container runtimes that implement the Container Runtime Interface. It helps inspect containers, images and runtime state directly on a Kubernetes node.

### Q20. What is kubectl debug?

`kubectl debug` provides debugging capabilities such as ephemeral containers, Pod copies and node debugging sessions. It is particularly useful when the application container does not contain troubleshooting tools.

### Q21. What is the difference between kubectl exec and kubectl debug?

`kubectl exec` runs a command inside an existing container. `kubectl debug` can add an ephemeral debugging container or create a debugging copy or node debugging session. It is useful when the original container lacks a shell or exits too quickly.

### Q22. How do you troubleshoot insufficient CPU or memory?

I inspect Pod requests and limits, `kubectl top` output, node allocatable capacity and scheduler events. I then determine whether to optimize the workload, adjust resource requests or add node capacity.

### Q23. What is the difference between a Pod being Evicted and OOMKilled?

OOMKilled describes a container termination associated with memory enforcement. Evicted means kubelet removed a Pod, commonly due to node resource pressure or eviction thresholds. The Pod events and termination details help distinguish them.

### Q24. How do you troubleshoot a failed Deployment rollout?

I inspect rollout status and history, Deployment conditions, ReplicaSets, Pod events and logs. I identify whether the new template has an image, configuration, readiness, scheduling or resource problem. If necessary, I roll back to a known-good revision.

### Q25. What would you do if kubectl cannot connect to the API Server?

I verify the current context and kubeconfig, API Server address, network connectivity, certificate validity and API Server health. On a kubeadm control-plane node, I would also inspect static Pod manifests, kubelet logs and container runtime state.

### Q26. What happens to existing workloads if the API Server becomes unavailable?

Existing containers may continue running and node-level service forwarding may continue, but control-plane operations such as creating or updating resources and scheduling new Pods are impaired. Components that require API Server access may also be affected.

### Q27. How do you troubleshoot a Pod that works on one node but not another?

I compare node labels, taints, resource availability, CNI health, runtime configuration, local storage, network routes and security settings. I also verify that storage topology and image availability are consistent.

### Q28. Why should you avoid force-deleting a Pod?

Force deletion removes the API object without waiting for confirmation that the process has stopped on the node. This can cause problems with stateful workloads or leave an old process running while a replacement is created.

### Q29. How do monitoring and logging help Kubernetes troubleshooting?

Metrics help identify trends and resource problems. Logs provide detailed event and application context. Alerts help detect failures early. Together, they help operators establish when an incident started, which component is affected and what caused it.

### Q30. How would you approach a production Kubernetes outage?

I would establish the impact and scope, inspect cluster and workload health, check recent events and deployment changes, and use metrics and logs to isolate the failing component. I would prioritize safe service restoration, validate recovery, preserve evidence and document the root cause and preventive actions.

---

## 24. Module Completion Checklist

- [ ] Understand the troubleshooting workflow.
- [ ] Know the essential kubectl commands.
- [ ] Troubleshoot Pending Pods.
- [ ] Troubleshoot ImagePullBackOff.
- [ ] Troubleshoot CrashLoopBackOff.
- [ ] Investigate OOMKilled and Evicted Pods.
- [ ] Troubleshoot Deployments and ReplicaSets.
- [ ] Diagnose Services and EndpointSlices.
- [ ] Troubleshoot CoreDNS.
- [ ] Diagnose PVC and PV issues.
- [ ] Troubleshoot scheduling constraints.
- [ ] Diagnose Node NotReady.
- [ ] Inspect kubelet and containerd logs.
- [ ] Use crictl.
- [ ] Use kubectl debug.
- [ ] Complete all five practical labs.
- [ ] Review all 30 interview questions and answers.

---

## 25. Key Takeaways

1. Always inspect events before changing resources.
2. `kubectl describe` is one of the most useful troubleshooting commands.
3. `kubectl logs --previous` is essential for investigating crashed containers.
4. A Running Pod does not guarantee application availability.
5. EndpointSlices help diagnose Service backend problems.
6. DNS issues require checking CoreDNS, resolver configuration and network connectivity.
7. PVC issues often involve StorageClasses, provisioners or storage topology.
8. Node problems require inspecting kubelet, runtime and Linux system health.
9. `crictl` helps debug the container runtime directly.
10. A good production engineer identifies root cause, restores service safely and prevents recurrence.

## Next Module

**Module 24 – Kubernetes Cluster Administration**

We will cover cluster maintenance, upgrades, certificates, backup and restore, etcd, node maintenance, draining and cordoning, kubeconfig management, and administrative operations.