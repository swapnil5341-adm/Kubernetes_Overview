# Module 15 – Kubernetes Persistent Volumes and Persistent Volume Claims

## 1. Introduction

Kubernetes manages containers and Pods, but application data often needs to survive beyond the lifetime of a Pod.

Consider a MySQL database running inside a Kubernetes Pod.

If the Pod is deleted and recreated, data stored only in the container's writable filesystem may be lost.

This creates a problem for applications that need persistent data.

Examples:

- MySQL and PostgreSQL databases.
- MongoDB.
- WordPress uploads.
- Application file storage.
- Shared files between Pods.
- Stateful applications.
- Backup and recovery systems.

Kubernetes provides a storage abstraction to manage these requirements.

The important storage resources are:

1. **Volume** – Storage made available to containers inside a Pod.
2. **PersistentVolume (PV)** – A cluster storage resource.
3. **PersistentVolumeClaim (PVC)** – A request for storage made by a workload.
4. **StorageClass** – Defines how storage can be dynamically provisioned.

---

# Part 1 – Kubernetes Storage Fundamentals

## 2. Why do we need persistent storage?

Consider a container running Nginx.

```text
             Kubernetes Pod
                   |
                Container
                   |
            Container Filesystem
                   |
              index.html
```

When the container is recreated, files stored only in its writable layer may disappear.

Now consider using persistent storage:

```text
             Kubernetes Pod
                   |
                Container
                   |
               Volume Mount
                   |
             PersistentVolume
                   |
              Actual Storage
```

The storage exists independently of the container's writable layer.

When Kubernetes recreates the Pod and attaches the same PVC, the application can access the existing data, provided the underlying storage remains available.

## 3. Types of Kubernetes Volumes

Kubernetes supports different types of volumes.

### A. emptyDir

An `emptyDir` volume is created when a Pod is assigned to a node.

It is shared between containers in that Pod when mounted by multiple containers.

Example:

```yaml
volumes:
  - name: shared-data
    emptyDir: {}
```

Use cases:

- Temporary files.
- Shared data between containers.
- Caching.
- Temporary processing data.

Important:

- Data survives an individual container restart while the Pod remains on the node.
- Data is deleted when the Pod is removed from the node.
- It is not intended for permanent storage.

### B. hostPath

A `hostPath` volume mounts a directory or file from the node's filesystem into a Pod.

Example:

```yaml
volumes:
  - name: host-storage
    hostPath:
      path: /data/application
      type: DirectoryOrCreate
```

Use cases:

- Node-level monitoring agents.
- Accessing host logs.
- Development and testing.
- Specialized infrastructure workloads.

Important:

- Data belongs to the node's filesystem.
- Pods scheduled on different nodes may see different host directories.
- It introduces security risks if applications receive unnecessary host filesystem access.
- It is generally not the preferred storage solution for portable production applications.

### C. PersistentVolume

A PersistentVolume is a storage resource available to the Kubernetes cluster.

It can represent storage provided by:

- AWS EBS.
- AWS EFS.
- Azure Disk.
- Azure Files.
- Google Persistent Disk.
- NFS.
- CSI-compatible storage systems.

### D. Projected volumes

Projected volumes combine multiple sources into one directory.

Examples include:

- Secrets.
- ConfigMaps.
- Downward API information.
- Service account tokens.

They are useful for injecting configuration and credentials into containers, rather than storing application data permanently.

## 4. What is a PersistentVolume (PV)?

A PersistentVolume is a cluster-level storage resource.

It is provisioned either by an administrator or dynamically through a StorageClass.

Example architecture:

```text
                 Kubernetes Cluster
                         |
                    PersistentVolume
                         |
                  Actual Storage
                         |
              +----------+----------+
              |                     |
           Application          Database
```

A PV has its own lifecycle, which is separate from an individual Pod.

Example PV YAML:

```yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: my-pv

spec:
  capacity:
    storage: 2Gi

  accessModes:
    - ReadWriteOnce

  persistentVolumeReclaimPolicy: Retain

  hostPath:
    path: /mnt/k8s-storage
    type: DirectoryOrCreate
```

This example uses `hostPath` for a single-node learning environment. It is not a recommended production storage backend.

### Important PV fields

| Field | Purpose |
|---|---|
| capacity | Storage capacity |
| accessModes | Supported access modes |
| persistentVolumeReclaimPolicy | Behavior after PVC release |
| storageClassName | StorageClass association |
| volumeMode | Filesystem or Block |
| mountOptions | Storage-specific mount options |
| source | Underlying storage implementation |

## 5. What is a PersistentVolumeClaim (PVC)?

A PersistentVolumeClaim is a request for storage from an application or workload.

Instead of directly managing physical storage, a developer creates a PVC describing the required storage.

Example:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: my-pvc

spec:
  accessModes:
    - ReadWriteOnce

  resources:
    requests:
      storage: 1Gi
```

Kubernetes attempts to find or provision suitable storage for the claim.

### PV vs PVC

| PersistentVolume | PersistentVolumeClaim |
|---|---|
| Represents storage | Requests storage |
| Cluster-scoped resource | Namespaced resource |
| Created by administrator or provisioner | Created by application owner |
| Defines storage capacity | Specifies requested capacity |
| Provides storage to a claim | Consumes storage through binding |

### Architecture

```text
              Application Pod
                     |
                     |
                    PVC
                     |
                Kubernetes
                 Scheduler
                     |
                     |
                    PV
                     |
                Actual Storage
```

The Pod normally references the PVC, not the underlying PV directly.

## 6. PV and PVC lifecycle

The typical lifecycle of a PV is:

```text
             Available
                 |
              PVC Bound
                 |
               Bound
                 |
             PVC Deleted
                 |
              Released
                 |
          Reclaim Policy
                 |
       +---------+---------+
       |         |         |
     Retain    Delete   Recycle
       |         |         |
     Manual   Storage   Deprecated
     cleanup  removed   behavior
```

### Available

The PV is created and is not currently bound to a PVC.

### Bound

The PV has been successfully bound to a PVC.

### Released

The PVC has been deleted, but the PV still has a reference to the previous claim.

### Failed

The volume has failed its reclamation process.

Check PV status:

```bash
kubectl get pv
```

Check PVC status:

```bash
kubectl get pvc -A
```

Important: A Released PV is not automatically Available for another claim, particularly when using the Retain policy.

## 7. Access Modes

Kubernetes supports different PV access modes.

### A. ReadWriteOnce (RWO)

The volume can be mounted as read-write by a single node.

Multiple Pods on that same node may be able to use the volume, depending on the storage driver and implementation.

Example:

```yaml
accessModes:
  - ReadWriteOnce
```

### B. ReadOnlyMany (ROX)

The volume can be mounted as read-only by multiple nodes.

Example:

```yaml
accessModes:
  - ReadOnlyMany
```

### C. ReadWriteMany (RWX)

The volume can be mounted as read-write by multiple nodes.

Example:

```yaml
accessModes:
  - ReadWriteMany
```

This is useful for shared storage solutions such as supported NFS and EFS configurations.

### D. ReadWriteOncePod (RWOP)

The volume can be mounted as read-write by only one Pod cluster-wide, subject to CSI driver support.

Example:

```yaml
accessModes:
  - ReadWriteOncePod
```

### Access mode comparison

| Access mode | Meaning |
|---|---|
| RWO | Read-write from one node |
| ROX | Read-only from multiple nodes |
| RWX | Read-write from multiple nodes |
| RWOP | Read-write from one Pod |

Important:

- Access modes describe how a volume can be mounted.
- They do not necessarily enforce application-level file locking.
- A storage backend and CSI driver must support the requested mode.
- RWO does not mean only one Pod can use the volume.
- RWOP is stricter than RWO.

## 8. Reclaim Policies

A reclaim policy defines what happens to a PV after its PVC is deleted and the volume is released.

Kubernetes supports three reclaim policy values in the PV API.

### A. Retain

```yaml
persistentVolumeReclaimPolicy: Retain
```

The underlying storage is retained.

An administrator must manually recover or clean up the volume before reuse.

Useful when data protection is important.

### B. Delete

```yaml
persistentVolumeReclaimPolicy: Delete
```

The PV and its provisioned storage asset are deleted when the claim is released, depending on the storage provisioner and backend behavior.

Useful for dynamically provisioned disposable storage.

### C. Recycle

```yaml
persistentVolumeReclaimPolicy: Recycle
```

This is deprecated and is no longer a recommended reclaim mechanism.

Use Retain or Delete instead.

### Comparison

| Policy | Behavior |
|---|---|
| Retain | Keep storage for manual recovery or cleanup |
| Delete | Delete the PV and supported backing storage |
| Recycle | Deprecated |

Always understand the reclaim policy before deleting a PVC in production.

## 9. Static Provisioning

Static provisioning means an administrator creates the PersistentVolume manually.

The application owner then creates a PVC that matches the available PV.

### Architecture

```text
             Administrator
                   |
             Creates PV
                   |
             PV Available
                   |
              Developer
                   |
              Creates PVC
                   |
             Kubernetes
              Binds PVC
                   |
              PV Bound
                   |
             Application
                Uses PVC
```

Example:

1. Administrator creates a 2Gi PV.
2. Developer requests 1Gi through a PVC.
3. Kubernetes identifies a suitable PV.
4. Kubernetes binds the PVC to the PV.

A PVC can bind to a PV with more capacity than requested, provided the other matching requirements are satisfied.

## 10. Dynamic Provisioning

Dynamic provisioning allows Kubernetes to provision storage automatically when a PVC is created.

This is typically implemented through a StorageClass and a CSI provisioner.

### Architecture

```text
               Application
                    |
                   PVC
                    |
              StorageClass
                    |
              CSI Provisioner
                    |
              Storage Backend
                    |
              PersistentVolume
                    |
               Application
```

Example:

A developer creates a PVC requesting 10Gi.

Kubernetes uses the configured StorageClass to request a suitable storage volume from the underlying storage provider.

The provisioner creates the PV and binds it to the PVC.

### Benefits

- No need to manually create every PV.
- Simplifies application deployment.
- Supports cloud storage automation.
- Enables different storage tiers.
- Improves operational consistency.

## 11. What is a StorageClass?

A StorageClass defines how storage should be dynamically provisioned.

It describes the provisioner and optional parameters used to create storage.

Examples of storage provisioners include CSI drivers for:

- AWS EBS.
- AWS EFS.
- Azure Disk.
- Azure Files.
- Google Cloud storage disks.
- Other CSI-compatible storage systems.

Example generic StorageClass:

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: example-storage

provisioner: example.csi.driver

parameters:
  type: standard

reclaimPolicy: Delete

volumeBindingMode: WaitForFirstConsumer
```

Important: `example.csi.driver` is a placeholder. You must install a compatible CSI driver before using a real StorageClass.

Check StorageClasses:

```bash
kubectl get storageclass
```

Detailed information:

```bash
kubectl describe storageclass <STORAGE_CLASS_NAME>
```

## 12. Default StorageClass

A cluster can have a default StorageClass.

When a PVC does not explicitly specify `storageClassName`, Kubernetes can use the default StorageClass for dynamic provisioning.

Check:

```bash
kubectl get storageclass
```

Example output:

```text
NAME                 PROVISIONER
gp3                  ebs.csi.aws.com
standard (default)   example.csi.driver
```

The actual StorageClass and provisioner depend on your cluster.

### Important distinction

A PVC with no `storageClassName` may use the default StorageClass.

A PVC with:

```yaml
storageClassName: ""
```

explicitly requests no StorageClass and will not use the default dynamic provisioner.

This distinction is important when performing static PV binding.

## 13. Volume Binding Modes

StorageClasses support two main volume binding modes.

### A. Immediate

```yaml
volumeBindingMode: Immediate
```

The volume is provisioned or bound as soon as the PVC is created.

This may happen before Kubernetes knows which node will run the Pod.

### B. WaitForFirstConsumer

```yaml
volumeBindingMode: WaitForFirstConsumer
```

Provisioning or binding is delayed until a Pod using the PVC is created and the scheduler can consider the Pod's scheduling requirements.

This helps with topology-aware storage.

For example, some cloud disks are available only in a particular availability zone.

### Comparison

| Mode | Behavior |
|---|---|
| Immediate | Provision or bind when PVC is created |
| WaitForFirstConsumer | Wait until a consuming Pod is scheduled |

WaitForFirstConsumer is useful for topology-aware storage systems.

## 14. Volume Modes

PersistentVolumes support two volume modes.

### Filesystem

```yaml
volumeMode: Filesystem
```

The storage is presented as a filesystem and mounted into the container.

This is the default mode.

### Block

```yaml
volumeMode: Block
```

The storage is presented as a raw block device.

The application is responsible for handling the block device appropriately.

### Comparison

| Mode | Description |
|---|---|
| Filesystem | Mounted as a filesystem |
| Block | Presented as a raw block device |

Most ordinary application workloads use Filesystem mode.

## 15. Mounting a PVC into a Pod

Once a PVC is bound, a Pod can use it through `persistentVolumeClaim`.

Example:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: storage-pod

spec:
  containers:
    - name: nginx
      image: nginx:stable

      volumeMounts:
        - name: app-storage
          mountPath: /usr/share/nginx/html

  volumes:
    - name: app-storage
      persistentVolumeClaim:
        claimName: my-pvc
```

### Important fields

| Field | Purpose |
|---|---|
| volumes | Defines volumes for the Pod |
| name | Volume identifier |
| persistentVolumeClaim | References the PVC |
| claimName | Name of the PVC |
| volumeMounts | Defines where the volume is mounted |
| mountPath | Container directory where storage is mounted |

## 16. Storage expansion

Some storage systems support increasing PVC capacity.

The StorageClass must allow expansion:

```yaml
allowVolumeExpansion: true
```

The storage backend and CSI driver must support the requested operation.

Example PVC capacity request:

```yaml
resources:
  requests:
    storage: 5Gi
```

If the PVC currently requests 2Gi, you may be able to increase it to 5Gi.

Update the PVC:

```bash
kubectl edit pvc <PVC_NAME>
```

Or patch it:

```bash
kubectl patch pvc <PVC_NAME> \
  -p '{"spec":{"resources":{"requests":{"storage":"5Gi"}}}}'
```

Check:

```bash
kubectl get pvc
```

Important:

- PVC shrinking is generally not supported.
- Expansion depends on the StorageClass and backend.
- Filesystem expansion may happen online or require additional steps, depending on the driver and filesystem.
- Do not assume every storage provider supports expansion.

## 17. Kubernetes storage on AWS

Since Kubernetes is frequently used with AWS, it is important to understand how Kubernetes storage integrates with AWS services.

### AWS EBS

Amazon Elastic Block Store provides block storage volumes.

Common use cases:

- Database storage.
- Stateful application storage.
- Persistent application disks.

The AWS EBS CSI driver integrates EBS with Kubernetes.

Important characteristics:

- EBS volumes are generally attached to a single EC2 instance at a time for normal use.
- They are availability-zone specific.
- They are commonly used with RWO volumes.
- They are not a general shared filesystem solution.

### AWS EFS

Amazon Elastic File System provides shared network file storage.

Common use cases:

- Shared application files.
- WordPress uploads.
- Multiple application replicas accessing common data.
- Shared content repositories.

The EFS CSI driver integrates EFS with Kubernetes.

EFS is commonly used for RWX storage requirements.

### EBS vs EFS

| Feature | EBS | EFS |
|---|---|---|
| Storage type | Block storage | Network file storage |
| Common use | Database volumes | Shared files |
| Multi-node shared access | Not normally for standard RWO usage | Supported |
| Kubernetes integration | EBS CSI driver | EFS CSI driver |
| Typical access mode | RWO | RWX |

The correct storage choice depends on application requirements, performance, availability, and cost.

---

# Part 2 – Practical Labs

## 18. Lab 1: Understand emptyDir

Create a Pod using an emptyDir volume.

```bash
kubectl apply -f manifests/namespace.yaml

kubectl apply -f manifests/pod-emptydir.yaml
```

Check:

```bash
kubectl get pods -n storage-lab
```

Write a file:

```bash
kubectl exec -it emptydir-demo -n storage-lab -- \
  sh -c 'echo "Temporary data" > /data/test.txt'
```

Read the file:

```bash
kubectl exec -it emptydir-demo -n storage-lab -- \
  cat /data/test.txt
```

Restart the container by deleting the Pod's container process indirectly through a controlled failure or use a separate test Pod to understand Pod lifecycle.

Remember: emptyDir survives container restarts inside the same Pod but is deleted when the Pod itself is removed.

## 19. Lab 2: Static provisioning using PV and PVC

For this lab, we will use a hostPath PV.

This is intended for a single-node learning environment. It is not a production storage configuration.

First, create the PV:

```bash
kubectl apply -f manifests/persistentvolume-static.yaml
```

Check:

```bash
kubectl get pv
```

Create the PVC:

```bash
kubectl apply -f manifests/persistentvolumeclaim-static.yaml
```

Check:

```bash
kubectl get pvc -n storage-lab
kubectl get pv
```

Expected status:

```text
PV:  Bound
PVC: Bound
```

Deploy the Pod:

```bash
kubectl apply -f manifests/pod-static-pvc.yaml
```

Check:

```bash
kubectl get pods -n storage-lab
```

Write data:

```bash
kubectl exec -it static-storage-pod -n storage-lab -- \
  sh -c 'echo "Persistent storage test" > /usr/share/nginx/html/data.txt'
```

Read the data:

```bash
kubectl exec -it static-storage-pod -n storage-lab -- \
  cat /usr/share/nginx/html/data.txt
```

Delete the Pod:

```bash
kubectl delete pod static-storage-pod -n storage-lab
```

Recreate it:

```bash
kubectl apply -f manifests/pod-static-pvc.yaml
```

Read the file again:

```bash
kubectl exec -it static-storage-pod -n storage-lab -- \
  cat /usr/share/nginx/html/data.txt
```

The file should still exist because the Pod is using the same PV-backed storage.

## 20. Lab 3: Dynamic provisioning

Before starting, check whether your cluster has a default StorageClass.

```bash
kubectl get storageclass
```

If a default StorageClass and compatible provisioner are available, apply:

```bash
kubectl apply -f manifests/pvc-dynamic.yaml
```

Check PVC:

```bash
kubectl get pvc -n storage-lab
```

Deploy the Pod:

```bash
kubectl apply -f manifests/pod-dynamic-pvc.yaml
```

Check:

```bash
kubectl get pods -n storage-lab
kubectl get pvc -n storage-lab
kubectl get pv
```

Write a file:

```bash
kubectl exec -it dynamic-storage-pod -n storage-lab -- \
  sh -c 'echo "Dynamic provisioning works" > /usr/share/nginx/html/dynamic.txt'
```

Read it:

```bash
kubectl exec -it dynamic-storage-pod -n storage-lab -- \
  cat /usr/share/nginx/html/dynamic.txt
```

If your PVC remains Pending, inspect its events and StorageClass configuration.

## 21. Lab 4: Use a PVC with a Deployment

Apply:

```bash
kubectl apply -f manifests/deployment-pvc.yaml
```

Check:

```bash
kubectl get deployment -n storage-lab
kubectl get pods -n storage-lab
kubectl get pvc -n storage-lab
```

Important: This example uses one shared PVC. If your storage is RWO, do not assume multiple Pods on different nodes can mount it simultaneously. A Deployment with multiple replicas may encounter multi-attach or scheduling problems.

For independent storage per replica, a StatefulSet with volumeClaimTemplates is generally more appropriate.

## 22. Troubleshooting

### Problem 1: PVC is Pending

Check:

```bash
kubectl get pvc -n storage-lab
kubectl describe pvc <PVC_NAME> -n storage-lab
kubectl get pv
kubectl get storageclass
```

Possible causes:

- No matching PV.
- No default StorageClass.
- CSI provisioner unavailable.
- Requested storage capacity is unavailable.
- Access modes do not match.
- Storage topology constraints cannot be satisfied.

### Problem 2: PV is Available but PVC is Pending

Check:

```bash
kubectl describe pv <PV_NAME>
kubectl describe pvc <PVC_NAME> -n storage-lab
```

Verify:

- StorageClass compatibility.
- Access modes.
- Requested capacity.
- Volume mode.
- PV claimRef.
- Selector requirements, if configured.

### Problem 3: Pod is Pending because of storage

Check:

```bash
kubectl describe pod <POD_NAME> -n storage-lab
kubectl get pvc -n storage-lab
kubectl get events -n storage-lab --sort-by=.lastTimestamp
```

Possible causes:

- PVC is not bound.
- Volume is unavailable.
- Volume cannot attach to the selected node.
- Storage topology constraints prevent scheduling.
- CSI driver is not functioning.

### Problem 4: Multi-Attach error

This commonly occurs when a volume with single-node attachment constraints is already attached to another node.

Check:

```bash
kubectl describe pod <POD_NAME> -n storage-lab
kubectl get pods -o wide -n storage-lab
```

Verify:

- Which node currently has the volume attached.
- Whether another Pod is still using the volume.
- Whether the application should use shared storage instead.
- Whether the storage driver supports the requested access pattern.

### Problem 5: Data disappears after Pod deletion

Check:

```bash
kubectl describe pod <POD_NAME> -n storage-lab
kubectl get pvc -n storage-lab
kubectl get pv
```

Possible causes:

- Application did not mount the PVC.
- Data was written outside the mountPath.
- The Pod used emptyDir or container-local storage.
- PVC or backing storage was deleted.
- The storage backend has an issue.

### Problem 6: PVC is stuck in Released state

Check:

```bash
kubectl get pv
kubectl describe pv <PV_NAME>
```

If the PV uses Retain, the administrator must inspect and recover or clean up the underlying storage before making it available again.

Do not remove claim references or delete storage until the data retention requirements have been checked.

---

# Part 3 – Production Best Practices

## 23. Persistent storage best practices

1. Use PersistentVolumes and PVCs for data that must survive Pod recreation.
2. Prefer CSI-backed storage for production environments.
3. Avoid hostPath for ordinary application data.
4. Select access modes according to the application's actual storage requirements.
5. Understand the reclaim policy before deleting PVCs.
6. Use Retain where manual recovery and data protection are important.
7. Use Delete only when automatic removal of backing storage is acceptable.
8. Monitor storage capacity and PVC utilization.
9. Configure storage expansion where supported.
10. Use backups and snapshots for disaster recovery.
11. Do not assume PVCs provide application-level database replication.
12. Avoid mounting the same RWO volume from different nodes.
13. Use StorageClasses to standardize storage provisioning.
14. Use WaitForFirstConsumer for topology-aware storage where appropriate.
15. Restrict access to sensitive persistent storage.

### Important production distinction

Persistent storage is not a backup.

A PVC can protect data from Pod recreation, but it does not necessarily protect against:

- Accidental data deletion.
- Storage corruption.
- Application bugs.
- Ransomware.
- Availability-zone failure.
- Regional disasters.

Use a separate backup and recovery strategy.

---

# Part 4 – Interview Questions and Answers

## 24. Basic Kubernetes Storage Questions

### Q1. What is a Kubernetes Volume?

A Volume is a storage resource made available to containers in a Pod. It can provide temporary or persistent storage depending on its type.

### Q2. What is a PersistentVolume?

A PersistentVolume is a cluster-level storage resource provisioned by an administrator or dynamically by a storage provisioner.

### Q3. What is a PersistentVolumeClaim?

A PVC is a request for storage made by a workload. Kubernetes attempts to bind it to a suitable PV or provision storage dynamically.

### Q4. What is the difference between PV and PVC?

PV represents the available storage resource, while PVC represents an application's request for storage.

### Q5. What is a StorageClass?

A StorageClass defines how storage should be dynamically provisioned, including the provisioner and storage-specific parameters.

### Q6. What is static provisioning?

Static provisioning means an administrator manually creates PVs before applications request storage.

### Q7. What is dynamic provisioning?

Dynamic provisioning allows Kubernetes to automatically provision storage when a PVC requests it through a suitable StorageClass.

### Q8. What is emptyDir?

emptyDir is a temporary volume created for a Pod. It survives container restarts within that Pod but is deleted when the Pod is removed from the node.

### Q9. What is hostPath?

hostPath mounts a file or directory from the node's filesystem into a container. It is useful for certain infrastructure workloads but requires careful security and scheduling considerations.

### Q10. What is the difference between emptyDir and PersistentVolume?

emptyDir is temporary Pod-associated storage. A PV represents storage with a lifecycle independent of an individual Pod.

## 25. Access Modes and Reclaim Policy Questions

### Q11. What are the four common PV access modes?

- ReadWriteOnce.
- ReadOnlyMany.
- ReadWriteMany.
- ReadWriteOncePod.

### Q12. What is ReadWriteOnce?

It allows read-write mounting from one node. Multiple Pods on that node may use the volume, depending on the storage implementation.

### Q13. What is ReadWriteMany?

It allows read-write mounting from multiple nodes, provided the storage driver supports it.

### Q14. What is ReadWriteOncePod?

It restricts read-write mounting to one Pod cluster-wide, subject to CSI driver support.

### Q15. What are PV reclaim policies?

Retain, Delete, and Recycle. Recycle is deprecated. Retain keeps the storage for manual handling, while Delete removes the provisioned storage asset when supported.

### Q16. What happens when a PVC is deleted?

The PV may become Released, and the reclaim policy determines what happens next. A Retain policy preserves the backing storage for manual recovery or cleanup.

### Q17. What is the difference between Retain and Delete?

Retain preserves the backing storage for manual recovery. Delete requests removal of the PV and its provisioned backing storage when supported.

## 26. StorageClass and Provisioning Questions

### Q18. Why do we need a StorageClass?

A StorageClass defines the storage provisioner and configuration used to create storage dynamically.

### Q19. What is a default StorageClass?

It is the StorageClass selected for eligible PVCs that do not explicitly specify a StorageClass.

### Q20. What is the difference between Immediate and WaitForFirstConsumer?

Immediate provisions or binds storage when the PVC is created. WaitForFirstConsumer delays provisioning or binding until a Pod using the PVC can be scheduled.

### Q21. What is volumeMode?

It defines whether a PV is presented as a Filesystem or raw Block device.

### Q22. Can we expand a PVC?

Yes, when the StorageClass allows volume expansion and the underlying provisioner and storage backend support it. PVC shrinking is generally not supported.

## 27. Scenario-Based Interview Questions

### Q23. Your application Pod was deleted, but you need its data to remain available. What would you use?

I would use a PersistentVolumeClaim backed by a PersistentVolume or dynamically provisioned storage. The replacement Pod can mount the same PVC.

### Q24. Your PVC is stuck in Pending. How would you troubleshoot it?

I would inspect the PVC events, PV availability, StorageClass, CSI provisioner, capacity, and access modes.

```bash
kubectl describe pvc <PVC_NAME>
kubectl get pv
kubectl get storageclass
kubectl get events --sort-by=.lastTimestamp
```

### Q25. You need multiple application Pods on different nodes to access the same files. Which access mode would you consider?

I would consider ReadWriteMany, provided the underlying storage backend and CSI driver support it. AWS EFS is one example of a shared filesystem solution.

### Q26. You need persistent storage for MySQL on Kubernetes. Would you use emptyDir?

No. I would use persistent storage through a PVC, generally backed by block storage appropriate for the database workload. I would also implement database backups and recovery.

### Q27. What is the difference between AWS EBS and EFS for Kubernetes?

EBS provides block storage and is commonly used for database volumes and RWO workloads. EFS provides shared network file storage and is commonly used for RWX workloads.

### Q28. Your Pod cannot mount an EBS volume because it is already attached to another node. What would you investigate?

I would check which Pod and node currently use the volume, inspect attachment events, and verify whether the application is attempting to mount a single-node volume from multiple nodes.

### Q29. Does deleting a Pod delete its PVC?

No. Deleting a Pod does not normally delete the PVC. The claim and its backing storage can remain available for a replacement Pod.

### Q30. Does a PVC provide backup?

No. A PVC provides persistent storage, not a backup. I would configure storage snapshots or application-level backups and test restoration procedures.

---

# 28. Command Cheat Sheet

| Task | Command |
|---|---|
| List PVs | `kubectl get pv` |
| List PVCs | `kubectl get pvc -A` |
| Describe PV | `kubectl describe pv NAME` |
| Describe PVC | `kubectl describe pvc NAME` |
| List StorageClasses | `kubectl get sc` |
| Describe StorageClass | `kubectl describe sc NAME` |
| List Pods | `kubectl get pods -o wide` |
| Check Pod events | `kubectl describe pod NAME` |
| Check namespace events | `kubectl get events -n NAMESPACE` |
| Edit PVC | `kubectl edit pvc NAME` |
| Delete PVC | `kubectl delete pvc NAME` |
| Check PVC status | `kubectl get pvc -w` |

---

# 29. Key Takeaways

- Volumes provide storage to containers.
- emptyDir is temporary storage associated with a Pod.
- hostPath uses the node's filesystem.
- PersistentVolumes represent cluster storage resources.
- PersistentVolumeClaims request storage.
- StorageClasses define dynamic provisioning behavior.
- Static provisioning requires manually created PVs.
- Dynamic provisioning creates storage through a provisioner.
- Access modes define supported mounting patterns.
- Reclaim policies determine what happens after a claim is released.
- WaitForFirstConsumer helps with topology-aware storage.
- Persistent storage is not a substitute for backups.

---

# 30. Module Completion Checklist

- [ ] Understand Kubernetes Volume types.
- [ ] Understand emptyDir and hostPath.
- [ ] Create a PersistentVolume.
- [ ] Create a PersistentVolumeClaim.
- [ ] Bind a PVC to a static PV.
- [ ] Mount PVC storage into a Pod.
- [ ] Verify data persistence after Pod recreation.
- [ ] Understand static provisioning.
- [ ] Understand dynamic provisioning.
- [ ] Understand StorageClasses.
- [ ] Understand all four access modes.
- [ ] Understand PV reclaim policies.
- [ ] Understand volume binding modes.
- [ ] Understand PVC expansion.
- [ ] Troubleshoot Pending PVCs.
- [ ] Review interview questions and answers.

---

# 31. What's Next?

## Module 16 – Kubernetes Storage Advanced Concepts

Next, we'll go deeper into storage architecture and production operations:

- CSI architecture and drivers.
- Storage provisioning and attachment.
- Volume snapshots.
- Volume cloning.
- Storage topology.
- StatefulSet storage integration.
- EBS and EFS integration concepts.
- Storage backup and recovery.
- Troubleshooting volume attachment and mount failures.
- Interview questions with answers.