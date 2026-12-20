# Module 27 – Kubernetes Hands-on Projects

## Overview

This module contains five practical projects designed to help you apply Kubernetes concepts in realistic application deployment scenarios.

Instead of learning individual Kubernetes objects separately, you will combine Deployments, StatefulSets, Services, ConfigMaps, Secrets, Persistent Volumes, Ingress, probes, resource management and networking.

## Projects

| Project | Difficulty | Main concepts |
|---|---|---|
| 1. Nginx Deployment | Beginner | Deployment, Service, ConfigMap, Ingress |
| 2. Node.js Application | Beginner–Intermediate | Docker, Deployment, Service, probes, configuration |
| 3. MySQL StatefulSet | Intermediate | StatefulSet, PVC, headless Service, Secrets |
| 4. WordPress Deployment | Intermediate | Multi-tier application, database, persistent storage |
| 5. Microservices Application | Advanced | Multiple workloads, service discovery, configuration, networking and scaling |

---

# Project 1 – Nginx Deployment

## Objective

Deploy an Nginx web server inside Kubernetes and expose it through a Service.

### Architecture

```text
             User
               |
               v
          Kubernetes
               |
               v
            Service
               |
               v
          Deployment
               |
       +-------+-------+
       |       |       |
       v       v       v
     Pod 1   Pod 2   Pod 3
       |       |       |
       +-------+-------+
               |
             Nginx
```

### Concepts covered

- Namespace
- Deployment
- Replica management
- ClusterIP Service
- ConfigMap
- Ingress
- Rolling updates
- Resource requests and limits
- Readiness and liveness probes

### Expected result

You should be able to access the Nginx application through a Kubernetes Service and, if an Ingress Controller is installed, through an Ingress endpoint.

---

# Project 2 – Node.js Application

## Objective

Build a small Node.js application, package it into a Docker image and deploy it to Kubernetes.

### Architecture

```text
Developer
   |
   v
Node.js Source Code
   |
   v
Docker Build
   |
   v
Container Registry
   |
   v
Kubernetes Deployment
   |
   v
Node.js Pods
   |
   v
Kubernetes Service
```

### Concepts covered

- Node.js application development.
- Dockerfile.
- Docker image build and push.
- Deployment.
- Service.
- ConfigMap.
- Environment variables.
- Readiness and liveness probes.
- Image updates and rollouts.

### Expected result

A containerized Node.js application running inside Kubernetes and accessible through a Service.

---

# Project 3 – MySQL StatefulSet

## Objective

Deploy MySQL using a StatefulSet and persistent storage.

### Architecture

```text
          Application
               |
               v
          MySQL Service
               |
               v
         MySQL StatefulSet
               |
       +-------+-------+
       |       |       |
       v       v       v
    mysql-0 mysql-1 mysql-2
```

**Important:** A StatefulSet with three MySQL replicas does not automatically create a functioning MySQL replication cluster. Each replica needs database-specific replication and initialization configuration. This project will first focus on a single MySQL instance with persistent storage, then discuss the additional work required for replication.

### Concepts covered

- StatefulSet.
- Headless Service.
- PersistentVolumeClaim.
- StorageClass.
- VolumeClaimTemplates.
- Secret management.
- Stable Pod identity.
- Persistent data.
- Database backup and recovery concepts.

### Expected result

A MySQL instance with persistent storage that retains its data when its Pod is recreated.

---

# Project 4 – WordPress Deployment

## Objective

Deploy WordPress with a MySQL database in Kubernetes.

### Architecture

```text
              User
                |
                v
              Ingress
                |
                v
        WordPress Service
                |
                v
        WordPress Deployment
                |
                v
         MySQL Service
                |
                v
         MySQL Database
                |
                v
        Persistent Storage
```

### Concepts covered

- Multi-tier architecture.
- WordPress Deployment.
- MySQL database deployment.
- Service discovery.
- Secrets.
- Persistent storage.
- Environment variables.
- Ingress.
- Application configuration.

### Expected result

A functional WordPress installation accessible through the Kubernetes application endpoint.

For a production design, WordPress uploads and database data require persistent storage, backups, security controls and appropriate scaling. A single-instance database is not highly available.

---

# Project 5 – Microservices Application

## Objective

Deploy an application consisting of multiple independent services.

### Example architecture

```text
                   User
                     |
                     v
                  Ingress
                     |
                     v
               Frontend Service
                     |
                     v
              Frontend Deployment
                     |
                     v
               Backend Service
                     |
                     v
              Backend Deployment
                     |
                     v
                Database Service
                     |
                     v
              Database StatefulSet
                     |
                     v
              Persistent Storage
```

### Components

| Component | Responsibility |
|---|---|
| Frontend | User interface |
| Backend | Business logic and API |
| Database | Persistent application data |
| Services | Internal service discovery |
| Ingress | External HTTP/HTTPS routing |
| ConfigMap | Non-sensitive configuration |
| Secret | Sensitive configuration |

### Concepts covered

- Multiple Deployments.
- Multiple Services.
- Internal service communication.
- Ingress routing.
- ConfigMaps and Secrets.
- Stateful database.
- Resource requests and limits.
- Probes.
- Horizontal Pod Autoscaling.
- Network Policies.
- Rolling updates.
- Application troubleshooting.

### Expected result

A multi-component application running inside Kubernetes, with services communicating over the cluster network.

---

# 6. General Project Workflow

Follow this process for every project.

## Step 1 – Understand the architecture

Before creating YAML files, identify:

- Application components.
- Required Kubernetes resources.
- Network communication.
- Persistent data requirements.
- Configuration and secret requirements.

## Step 2 – Create the namespace

```bash
kubectl create namespace project-name
```

## Step 3 – Apply manifests

```bash
kubectl apply -f manifests/
```

## Step 4 – Verify resources

```bash
kubectl get all -n project-name
kubectl get pods -n project-name -o wide
kubectl get svc -n project-name
kubectl get pvc -n project-name
```

## Step 5 – Inspect events and logs

```bash
kubectl get events -n project-name \
  --sort-by=.lastTimestamp

kubectl logs POD_NAME -n project-name

kubectl describe pod POD_NAME -n project-name
```

## Step 6 – Test application connectivity

For an internal Service:

```bash
kubectl port-forward \
  -n project-name \
  svc/SERVICE_NAME \
  8080:SERVICE_PORT
```

Then test:

```bash
curl http://localhost:8080
```

## Step 7 – Test updates

Modify the Deployment image or configuration.

```bash
kubectl rollout status deployment/DEPLOYMENT_NAME \
  -n project-name

kubectl rollout history deployment/DEPLOYMENT_NAME \
  -n project-name
```

## Step 8 – Cleanup

```bash
kubectl delete namespace project-name
```

**Warning:** Deleting a namespace removes its namespaced resources. Persistent volumes and external storage may have separate lifecycle and reclaim-policy behavior. Verify storage and backup requirements before cleanup.

---

# 7. Production Readiness Checklist

Before considering an application production-ready, review:

- [ ] Use supported and pinned container image versions.
- [ ] Define CPU and memory requests and limits.
- [ ] Configure readiness and liveness probes appropriately.
- [ ] Store sensitive configuration in Secrets or an external secret manager.
- [ ] Use persistent storage for stateful workloads.
- [ ] Define backups and recovery procedures.
- [ ] Configure RBAC with least privilege.
- [ ] Apply appropriate Network Policies.
- [ ] Configure TLS for external traffic.
- [ ] Review Pod security settings.
- [ ] Monitor application logs and metrics.
- [ ] Define resource scaling policies.
- [ ] Test rolling updates and rollback procedures.
- [ ] Verify application behavior under failure conditions.

---

# 8. Troubleshooting Reference

| Problem | Initial checks |
|---|---|
| ImagePullBackOff | Image name, tag, registry credentials |
| CrashLoopBackOff | Container logs, previous logs, startup command |
| Pending Pod | Node resources, scheduling, PVC |
| PVC Pending | StorageClass, provisioner, access modes |
| Service not working | Selectors, ports, EndpointSlices |
| Ingress not working | Ingress Controller, ingress class, DNS, TLS |
| Database connection failure | Service name, credentials, network policy |
| Application not ready | Readiness probe, logs, application endpoint |
| Data lost after restart | Volume mount, PVC, storage lifecycle |
| Pod OOMKilled | Memory usage, limits, application behavior |

Useful commands:

```bash
kubectl get pods -A
kubectl get svc -A
kubectl get ingress -A
kubectl get pvc -A
kubectl get events -A --sort-by=.lastTimestamp
kubectl describe pod POD_NAME -n NAMESPACE
kubectl logs POD_NAME -n NAMESPACE
kubectl logs POD_NAME -n NAMESPACE --previous
```

---

# 9. Project Completion Criteria

Each project should have:

1. Architecture explanation.
2. Application source code where applicable.
3. Dockerfile where applicable.
4. Kubernetes YAML manifests.
5. Deployment instructions.
6. Verification commands.
7. Troubleshooting guide.
8. Cleanup instructions.
9. Security and production considerations.
10. A short explanation of the Kubernetes concepts used.

## Suggested execution order

Complete the projects in this sequence:

1. Nginx Deployment.
2. Node.js Application.
3. MySQL StatefulSet.
4. WordPress Deployment.
5. Microservices Application.

Do not move to the next project until you can explain the architecture, deploy it successfully, verify connectivity and troubleshoot at least one intentionally introduced failure.

## Next Module

**Module 28 – Kubernetes Interview Questions**

This will consolidate beginner, intermediate and advanced Kubernetes knowledge into an interview preparation repository.