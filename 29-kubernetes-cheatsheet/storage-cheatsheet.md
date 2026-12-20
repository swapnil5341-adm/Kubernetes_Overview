# Kubernetes Storage Cheatsheet

## 1. Storage Architecture

```text
Pod
 |
 v
PersistentVolumeClaim (PVC)
 |
 v
PersistentVolume (PV)
 |
 v
Storage Backend
```

For dynamic provisioning:

```text
PVC
 |
 v
StorageClass
 |
 v
CSI Provisioner
 |
 v
PersistentVolume
 |
 v
Storage Backend
```

## 2. Key Storage Objects

| Object | Purpose |
|---|---|
| PV | Represents provisioned storage |
| PVC | Requests storage |
| StorageClass | Defines dynamic provisioning |
| CSI | Storage integration interface |
| Volume | Makes storage available to a Pod |

## 3. Common Volume Types

| Volume | Purpose |
|---|---|
| emptyDir | Temporary Pod-scoped storage |
| hostPath | Mounts a node filesystem path |
| configMap | Exposes ConfigMap data |
| secret | Exposes Secret data |
| persistentVolumeClaim | Uses persistent storage |
| projected | Combines multiple sources |

## 4. Access Modes

| Mode | Meaning |
|---|---|
| RWO | Read-write from one node |
| ROX | Read-only from multiple nodes |
| RWX | Read-write from multiple nodes |
| RWOP | Read-write by one Pod cluster-wide |

Actual support depends on the storage driver and platform.

## 5. Reclaim Policies

| Policy | Behavior |
|---|---|
| Retain | Keeps underlying storage for manual recovery |
| Delete | Deletes the PV and provisioned storage when supported |

## 6. Important Commands

```bash
kubectl get pv
kubectl get pvc -A
kubectl get storageclass

kubectl describe pvc <pvc-name>
kubectl describe pv <pv-name>

kubectl get pvc -o wide
kubectl get events -A --sort-by=.lastTimestamp
```

## 7. PVC Troubleshooting

When PVC is Pending, check:

1. StorageClass exists.
2. Provisioner is healthy.
3. Requested capacity is supported.
4. Access mode is supported.
5. Storage topology is compatible.
6. Binding mode.
7. Available storage capacity.

## 8. Volume Binding Modes

- `Immediate`: Provisioning or binding happens without waiting for a consuming Pod.
- `WaitForFirstConsumer`: Provisioning or binding waits for a Pod to be scheduled, allowing topology-aware placement.

## 9. Important Production Notes

- PVC deletion does not mean the underlying storage is always deleted.
- PVCs are not backups.
- StatefulSets commonly use `volumeClaimTemplates`.
- HostPath is generally unsuitable for portable production workloads.
- EBS volumes are typically single-node read-write storage.
- EFS is commonly used for shared filesystem access.
- Storage snapshots and application-consistent backups require separate planning.

## 10. Quick Storage Comparison

| Storage | Persistent after Pod replacement? | Typical use |
|---|---|---|
| emptyDir | No | Cache and temporary data |
| hostPath | May persist on node | Special node-level workloads |
| PVC | Depends on backend and reclaim policy | Application data |
| ConfigMap volume | Configuration source | Application configuration |
| Secret volume | Secret source | Credentials and certificates |