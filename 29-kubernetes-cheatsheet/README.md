# Module 29 – Kubernetes Cheatsheet

## Overview

This module provides a consolidated Kubernetes reference guide covering commonly used commands, YAML structures, networking, storage, troubleshooting, and cluster administration.

Use this module as a quick reference when:

- Working with Kubernetes clusters.
- Creating and managing YAML manifests.
- Debugging application deployments.
- Managing cluster resources.
- Preparing for DevOps and SRE interviews.
- Performing routine Kubernetes administration.

## Folder Structure

```text
29-kubernetes-cheatsheet/
├── README.md
├── kubectl-commands.md
├── yaml-reference.md
├── networking-cheatsheet.md
├── storage-cheatsheet.md
├── troubleshooting-cheatsheet.md
└── administration-cheatsheet.md
```

## Cheatsheet Contents

| File | Coverage |
|---|---|
| kubectl-commands.md | Everyday kubectl commands |
| yaml-reference.md | Kubernetes object structures and YAML examples |
| networking-cheatsheet.md | Services, DNS, Ingress, NetworkPolicy |
| storage-cheatsheet.md | PV, PVC, StorageClass, volumes |
| troubleshooting-cheatsheet.md | Common errors and debugging |
| administration-cheatsheet.md | Nodes, RBAC, certificates, upgrades, etcd |

## Recommended Workflow for Kubernetes Tasks

### 1. Check cluster health

```bash
kubectl cluster-info
kubectl get nodes -o wide
kubectl get pods -A
```

### 2. Inspect the workload

```bash
kubectl get deployment -n production
kubectl get pods -n production -o wide
kubectl describe pod <pod-name> -n production
kubectl logs <pod-name> -n production
```

### 3. Check networking

```bash
kubectl get services -A
kubectl get endpointslices -A
kubectl get ingress -A
```

### 4. Check storage

```bash
kubectl get pv
kubectl get pvc -A
kubectl get storageclass
```

### 5. Check resource consumption

```bash
kubectl top nodes
kubectl top pods -A
kubectl describe node <node-name>
```

### 6. Validate and apply configuration

```bash
kubectl apply --dry-run=client -f deployment.yaml
kubectl diff -f deployment.yaml
kubectl apply -f deployment.yaml
```

## Kubernetes Object Categories

| Category | Objects |
|---|---|
| Workloads | Pod, Deployment, ReplicaSet |
| Stateful workloads | StatefulSet, DaemonSet |
| Batch workloads | Job, CronJob |
| Networking | Service, Ingress, NetworkPolicy |
| Configuration | ConfigMap, Secret |
| Storage | PV, PVC, StorageClass |
| Security | Role, ClusterRole, RoleBinding, ServiceAccount |
| Scaling | HPA |
| Scheduling | PriorityClass, PDB |

## Important Reminders

1. A Running Pod is not necessarily Ready.
2. A Service needs matching eligible endpoints to route traffic.
3. An Ingress resource requires a working Ingress Controller.
4. A PVC is a storage request, not the actual storage implementation.
5. Base64 encoding is not encryption.
6. CPU limits can cause throttling.
7. Memory-limit violations can result in OOM kills.
8. HPA requires a functioning metrics source.
9. A Deployment rollback does not reverse database migrations.
10. A Kubernetes cluster backup should include application data and persistent storage recovery plans, not just etcd.

## Practical Revision

Before using this cheatsheet in a production environment:

- Verify the Kubernetes version.
- Check the API version of each resource.
- Review the current cluster context and namespace.
- Confirm that destructive commands target the intended resources.
- Review changes before applying them.
- Follow your organization's backup and change-management procedures.

## Final Learning Milestone

With this module, the 29-module Kubernetes learning roadmap is complete.

You should now be able to understand Kubernetes architecture, deploy applications, configure networking and storage, manage resources, secure workloads, troubleshoot failures, and explain Kubernetes operations in interviews.

**Keep this module accessible as your day-to-day Kubernetes reference.**