# 10 - Kubernetes Deployments and ReplicaSets

## Overview

Kubernetes Deployments and ReplicaSets are workload resources used to manage application Pods.

A Deployment provides declarative updates for Pods and ReplicaSets. It helps maintain the desired number of application replicas and supports controlled application releases.

A ReplicaSet ensures that a specified number of Pod replicas are running at any given time.

### What we will learn

- What Deployments are.
- What ReplicaSets are.
- Deployment vs ReplicaSet vs Pod.
- Deployment architecture.
- Creating Deployments using YAML and kubectl.
- Scaling applications.
- Self-healing and replica management.
- Rolling updates.
- Recreate deployment strategy.
- Deployment revision history.
- Rollbacks.
- Pause and resume deployments.
- Resource requests and limits.
- Deployment scheduling using nodeSelector.
- Deployment troubleshooting.
- Practical deployment and rollback exercises.

---

## 1. Why do we need Deployments?

Imagine you have deployed an Nginx application inside Kubernetes.

You want three copies of the application running to improve availability and handle traffic.

You could manually create three Pods, but this creates several problems:

- What happens if one Pod crashes?
- Who creates a replacement Pod?
- How do you maintain three replicas?
- How do you update the application image?
- How do you roll back if an update fails?
- How do you scale from three replicas to ten?

Kubernetes Deployments solve these problems by managing ReplicaSets, which maintain the desired number of Pods.

### Without Deployment

```text
          Kubernetes Cluster
                  |
          Manually Created Pods
                  |
          ___________________
         |         |         |
       Pod 1     Pod 2     Pod 3
```

If Pod 2 is deleted, Kubernetes does not automatically recreate it just because it was a standalone Pod.

### With Deployment

```text
              Deployment
                  |
                  |
              ReplicaSet
                  |
          ___________________
         |         |         |
       Pod 1     Pod 2     Pod 3
```

If one managed Pod is deleted, the ReplicaSet creates a replacement to maintain the desired replica count.

---

## 2. What is a Deployment?

A Deployment is a Kubernetes workload resource used to manage stateless applications.

It provides:

- Desired replica management.
- Pod creation and replacement through ReplicaSets.
- Rolling updates.
- Rollback to previous revisions.
- Scaling.
- Declarative application updates.
- Deployment status and rollout monitoring.

Example:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
spec:
  replicas: 3
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
        - name: nginx
          image: nginx:stable
```

### Important fields

| Field | Purpose |
|---|---|
| apiVersion | Deployment API version, normally apps/v1 |
| kind | Defines the resource type |
| metadata | Deployment name, labels, namespace |
| replicas | Desired number of Pods |
| selector | Identifies Pods managed by the Deployment |
| template | Defines the Pod specification |
| strategy | Controls how Deployment updates happen |

### Why use Deployments?

Deployments are especially useful for:
- Web applications.
- Backend APIs.
- Microservices.
- Stateless application workloads.
- Applications requiring controlled releases.

For applications requiring stable identities and ordered deployment, StatefulSets may be more suitable.

---

## 3. What is a ReplicaSet?

A ReplicaSet ensures that a specified number of Pod replicas are running.

For example, if a ReplicaSet is configured with three replicas, Kubernetes attempts to maintain three matching Pods.

### Architecture

```text
             Deployment
                  |
                  |
              ReplicaSet
             Replicas: 3
                  |
          ___________________
         |         |         |
       Pod 1     Pod 2     Pod 3
```

### What happens if a Pod is deleted?

Suppose one Pod is manually deleted:

```bash
kubectl delete pod <pod-name>
```

The ReplicaSet detects that the number of matching Pods is below the desired count.

It creates a replacement Pod.

### Example

Desired replicas:

```text
3
```

Current replicas:

```text
2
```

ReplicaSet action:

```text
Create 1 replacement Pod
```

Final state:

```text
Desired: 3
Current: 3
Ready:   3
```

### Important

A ReplicaSet does not normally perform application version rollouts or revision-based rollbacks.

A Deployment manages ReplicaSets and provides those release-management capabilities.

---

## 4. Deployment vs ReplicaSet vs Pod

| Feature | Pod | ReplicaSet | Deployment |
|---|---|---|---|
| Runs containers | Yes | Creates/manages Pods | Manages through ReplicaSets |
| Maintains replica count | No | Yes | Yes, through ReplicaSet |
| Self-healing | No controller-level replacement | Yes | Yes |
| Rolling updates | No | No | Yes |
| Rollback support | No | No built-in rollout history | Yes |
| Scaling | Not directly | Yes | Yes |
| Typical use | Basic workload unit | Replica management | Production application management |

### Recommended approach

For most stateless applications:

```text
Deployment -> ReplicaSet -> Pods -> Containers
```

Avoid manually managing application Pods unless you have a specific reason.

---

## 5. Creating a Deployment

There are two common methods.

### Method 1: Imperative command

```bash
kubectl create deployment nginx-deployment \
  --image=nginx:stable \
  --replicas=3
```

Verify:

```bash
kubectl get deployments
kubectl get replicasets
kubectl get pods
```

### Method 2: Declarative YAML

File: `manifests/deployment-basic.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  namespace: deployment-lab
  labels:
    app: nginx
spec:
  replicas: 3
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
        - name: nginx
          image: nginx:stable
          ports:
            - name: http
              containerPort: 80
              protocol: TCP
```

Apply:

```bash
kubectl apply -f manifests/deployment-basic.yaml
```

Verify:

```bash
kubectl get deployments -n deployment-lab
kubectl get replicasets -n deployment-lab
kubectl get pods -n deployment-lab
```

### Understand the output

```bash
kubectl get deployments -n deployment-lab
```

Typical output:

```text
NAME               READY   UP-TO-DATE   AVAILABLE
nginx-deployment   3/3     3            3
```

Meaning:

- READY: Number of ready replicas versus desired replicas.
- UP-TO-DATE: Number of replicas using the latest Deployment template.
- AVAILABLE: Number of replicas available to serve traffic.

Inspect the Deployment:

```bash
kubectl describe deployment nginx-deployment -n deployment-lab
```

---

## 6. How Deployment and ReplicaSet Work Together

When you create a Deployment, Kubernetes creates a ReplicaSet.

The ReplicaSet creates the Pods.

Example:

```text
Deployment: nginx-deployment
         |
         |
ReplicaSet: nginx-deployment-7f8d9c
         |
         |
    3 Nginx Pods
```

Check the relationship:

```bash
kubectl get deployments -n deployment-lab
kubectl get replicasets -n deployment-lab
kubectl get pods -n deployment-lab
```

Inspect ownership:

```bash
kubectl get rs -n deployment-lab -o yaml
```

Look for:

```yaml
ownerReferences:
  - kind: Deployment
    name: nginx-deployment
```

This indicates that the ReplicaSet is owned by the Deployment.

The Pods are similarly owned by the ReplicaSet.

### Important

Do not manually modify or delete Deployment-managed ReplicaSets during normal application operations.

Manage the application through its Deployment instead.

---

## 7. Scaling Deployments

Scaling means increasing or decreasing the number of application replicas.

For example, your application currently has three Pods.

You want to increase the replicas to five.

### Method 1: kubectl scale

```bash
kubectl scale deployment nginx-deployment \
  --replicas=5 \
  -n deployment-lab
```

Verify:

```bash
kubectl get deployments -n deployment-lab
kubectl get pods -n deployment-lab
```

### Scale down

```bash
kubectl scale deployment nginx-deployment \
  --replicas=2 \
  -n deployment-lab
```

Kubernetes terminates excess Pods to reach the requested replica count.

### Method 2: Update YAML

Edit:

```yaml
spec:
  replicas: 5
```

Apply:

```bash
kubectl apply -f manifests/deployment-basic.yaml
```

### Important

When using declarative YAML, keep the desired replica count in the manifest consistent with your intended configuration.

If you scale imperatively but later reapply an older manifest, the manifest may change the replica count back.

---

## 8. Self-Healing in Deployments

Self-healing is one of Kubernetes' important features.

A Deployment maintains the desired replica count through its ReplicaSet.

### Example

Desired replicas:

```text
3
```

Current Pods:

```text
Pod 1 - Running
Pod 2 - Running
Pod 3 - Running
```

Delete one Pod:

```bash
kubectl delete pod <pod-name> -n deployment-lab
```

The ReplicaSet detects that only two matching Pods remain and creates a replacement.

Check:

```bash
kubectl get pods -n deployment-lab -w
```

### What if a node fails?

If a node becomes unavailable, Pods on that node may become unavailable.

Kubernetes may eventually create replacement Pods on healthy eligible nodes, subject to scheduling, storage, and node availability constraints.

The exact timing depends on node health detection and Pod eviction behavior.

### Important distinction

- A Deployment maintains the desired number of Pods.
- It does not guarantee application-level correctness.
- Readiness probes help determine whether a Pod should receive Service traffic.
- Liveness probes can trigger container restarts when the application is unhealthy.

---

## 9. Deployment Update Strategies

Kubernetes Deployments support two primary update strategies:

1. RollingUpdate.
2. Recreate.

### A. RollingUpdate

RollingUpdate is the default Deployment strategy.

It gradually replaces old Pods with new Pods.

This helps reduce downtime during application updates.

Example:

```yaml
strategy:
  type: RollingUpdate
  rollingUpdate:
    maxSurge: 1
    maxUnavailable: 1
```

#### Understanding maxSurge

`maxSurge` defines how many additional Pods can be created above the desired replica count during an update.

For three replicas and `maxSurge: 1`, Kubernetes can temporarily run up to four Pods.

#### Understanding maxUnavailable

`maxUnavailable` defines how many Pods can be unavailable during the update, relative to the desired replica count.

For three replicas and `maxUnavailable: 1`, Kubernetes can have at least two available replicas during the rollout, assuming the rollout is progressing normally.

### RollingUpdate example

Initial version:

```text
Deployment
   |
ReplicaSet v1
   |
 3 old Pods
```

After update begins:

```text
Deployment
   |
   |--------------------|
   |                    |
ReplicaSet v1       ReplicaSet v2
   |                    |
Old Pods             New Pods
```

Gradually, old Pods are replaced by new Pods.

Final state:

```text
Deployment
   |
ReplicaSet v2
   |
3 new Pods
```

### B. Recreate strategy

Recreate terminates the existing Pods before creating new Pods during a Deployment template update.

Example:

```yaml
strategy:
  type: Recreate
```

Typical sequence:

```text
Old Pods Running
       |
       v
Old Pods Terminated
       |
       v
New Pods Created
       |
       v
New Pods Running
```

This can cause downtime.

### RollingUpdate vs Recreate

| Feature | RollingUpdate | Recreate |
|---|---|---|
| Default strategy | Yes | No |
| Old Pods | Gradually replaced | Terminated before new Pods are created |
| Downtime | Can be minimized | Usually expected |
| Resource usage | May temporarily increase | Usually no old/new overlap |
| Typical use | Web applications and APIs | Applications requiring old and new versions not to overlap |

### Important

RollingUpdate does not automatically guarantee zero downtime.

For reliable releases, configure:
- Readiness probes.
- Appropriate replica count.
- Suitable `maxSurge` and `maxUnavailable`.
- Graceful application shutdown.
- Compatible application and database changes.

---

## 10. Performing a Rolling Update

Suppose your Deployment uses:

```yaml
image: nginx:stable
```

You want to update it to:

```yaml
image: nginx:1.28
```

You can update the Deployment using:

```bash
kubectl set image deployment/nginx-deployment \
  nginx=nginx:1.28 \
  -n deployment-lab
```

Check rollout status:

```bash
kubectl rollout status deployment/nginx-deployment \
  -n deployment-lab
```

Inspect the Deployment:

```bash
kubectl describe deployment nginx-deployment -n deployment-lab
```

Check ReplicaSets:

```bash
kubectl get rs -n deployment-lab
```

Check Pods:

```bash
kubectl get pods -n deployment-lab
```

### Update using YAML

Alternatively, change the image in the manifest and apply:

```bash
kubectl apply -f manifests/deployment-basic.yaml
```

### Important

A Deployment creates a new revision when its Pod template changes.

Changing the replica count alone does not create a new Deployment revision.

---

## 11. Deployment Rollout History

Kubernetes maintains Deployment revision history for rollout management.

Check rollout history:

```bash
kubectl rollout history deployment/nginx-deployment \
  -n deployment-lab
```

Example output:

```text
REVISION  CHANGE-CAUSE
1         <none>
2         <none>
3         <none>
```

View a specific revision:

```bash
kubectl rollout history deployment/nginx-deployment \
  --revision=2 \
  -n deployment-lab
```

### Revision history limit

A Deployment can define how many old ReplicaSets are retained:

```yaml
spec:
  revisionHistoryLimit: 10
```

The default is 10 old revisions.

This controls retained historical ReplicaSets after they are scaled down, not a guarantee that every old Pod remains available.

---

## 12. Rolling Back a Deployment

Suppose you updated your application to a new version.

After deployment, the application starts failing.

You need to restore the previous version.

Use:

```bash
kubectl rollout undo deployment/nginx-deployment \
  -n deployment-lab
```

Check:

```bash
kubectl rollout status deployment/nginx-deployment \
  -n deployment-lab
```

### Rollback to a specific revision

First check history:

```bash
kubectl rollout history deployment/nginx-deployment \
  -n deployment-lab
```

Rollback to revision 2:

```bash
kubectl rollout undo deployment/nginx-deployment \
  --to-revision=2 \
  -n deployment-lab
```

Verify:

```bash
kubectl describe deployment nginx-deployment -n deployment-lab
kubectl get rs -n deployment-lab
```

### Important

Rollback restores the Deployment's previous Pod template.

It does not automatically reverse external changes such as:
- Database schema migrations.
- Changes to external services.
- Changes to independently managed ConfigMaps or Secrets.
- Changes to persistent data.

Plan application and database releases accordingly.

---

## 13. Pausing and Resuming Deployments

Sometimes we want to make multiple changes to a Deployment before triggering a rollout.

Kubernetes supports pausing and resuming Deployments.

### Pause

```bash
kubectl rollout pause deployment/nginx-deployment \
  -n deployment-lab
```

### Make changes

```bash
kubectl set image deployment/nginx-deployment \
  nginx=nginx:1.28 \
  -n deployment-lab
```

You can make other template changes as well.

### Resume

```bash
kubectl rollout resume deployment/nginx-deployment \
  -n deployment-lab
```

### Check status

```bash
kubectl rollout status deployment/nginx-deployment \
  -n deployment-lab
```

### Important

A paused Deployment does not process its rollout until it is resumed.

Do not leave production Deployments paused unintentionally.

---

## 14. Deployment Resource Requests and Limits

Deployments can define resource requests and limits for their containers.

Example:

```yaml
resources:
  requests:
    cpu: "100m"
    memory: "128Mi"
  limits:
    cpu: "500m"
    memory: "512Mi"
```

### Why are resource requests important?

Requests help Kubernetes scheduler decide whether a Pod can fit on a node.

### Why are limits important?

Limits constrain container resource usage.

- CPU limit: CPU is throttled when the container exceeds its limit.
- Memory limit: The container may be terminated due to an out-of-memory condition.

### Example manifest

File: `manifests/deployment-resources.yaml`

The complete example is provided in the manifest section below.

---

## 15. Scheduling Deployments on Specific Nodes

Deployments support the same scheduling options as Pods.

For example, `nodeSelector` can be used to schedule application Pods on nodes with specific labels.

Example:

```yaml
spec:
  template:
    spec:
      nodeSelector:
        disktype: ssd
```

First label a node:

```bash
kubectl label nodes <node-name> disktype=ssd
```

Apply the Deployment:

```bash
kubectl apply -f manifests/deployment-node-selector.yaml
```

Verify:

```bash
kubectl get pods -n deployment-lab -o wide
```

If no eligible node exists, the Pods remain Pending.

Remember to remove the label after the practical if it is no longer needed:

```bash
kubectl label nodes <node-name> disktype-
```

---

## 16. Managing ReplicaSets Directly

Although Deployments are generally preferred, it is useful to understand ReplicaSets independently.

Example ReplicaSet:

```yaml
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: nginx-replicaset
spec:
  replicas: 3
  selector:
    matchLabels:
      app: nginx-rs
  template:
    metadata:
      labels:
        app: nginx-rs
    spec:
      containers:
        - name: nginx
          image: nginx:stable
```

Apply:

```bash
kubectl apply -f manifests/replicaset.yaml
```

Check:

```bash
kubectl get rs -n deployment-lab
kubectl get pods -n deployment-lab
```

Scale:

```bash
kubectl scale rs nginx-replicaset \
  --replicas=5 \
  -n deployment-lab
```

Delete:

```bash
kubectl delete rs nginx-replicaset -n deployment-lab
```

### Important

A ReplicaSet manages Pods, but it does not provide Deployment-level rollout and rollback management.

Use Deployments for normal stateless application releases.

---

## 17. Deployment Troubleshooting

### Problem 1: Deployment shows 0/3 Ready

Check:

```bash
kubectl get deployments -n deployment-lab
kubectl get pods -n deployment-lab
kubectl describe deployment nginx-deployment -n deployment-lab
```

Possible reasons:
- ImagePullBackOff.
- CrashLoopBackOff.
- Scheduling failures.
- Failed readiness probes.
- Resource constraints.

### Problem 2: ImagePullBackOff

Check:

```bash
kubectl describe pod <pod-name> -n deployment-lab
```

Possible reasons:
- Incorrect image name.
- Invalid image tag.
- Private registry authentication failure.
- Registry connectivity problems.

### Problem 3: Deployment rollout stuck

Check:

```bash
kubectl rollout status deployment/nginx-deployment \
  -n deployment-lab

kubectl describe deployment nginx-deployment -n deployment-lab

kubectl get events -n deployment-lab \
  --sort-by=.metadata.creationTimestamp
```

Possible reasons:
- Pods cannot become Ready.
- Image cannot be pulled.
- Resource requests cannot be scheduled.
- Readiness probes are failing.
- Progress deadline exceeded.

### Problem 4: Deployment has fewer available replicas

Check:

```bash
kubectl get rs -n deployment-lab
kubectl get pods -n deployment-lab -o wide
kubectl describe rs <replicaset-name> -n deployment-lab
```

### Problem 5: Deployment selector mismatch

A Deployment's selector must match its Pod template labels.

For example:

```yaml
selector:
  matchLabels:
    app: nginx
```

The Pod template must contain:

```yaml
template:
  metadata:
    labels:
      app: nginx
```

For `apps/v1` Deployments, the selector is required and immutable after creation.

### Useful troubleshooting commands

```bash
kubectl get deployments -n deployment-lab
kubectl get rs -n deployment-lab
kubectl get pods -n deployment-lab -o wide
kubectl describe deployment nginx-deployment -n deployment-lab
kubectl rollout status deployment/nginx-deployment -n deployment-lab
kubectl rollout history deployment/nginx-deployment -n deployment-lab
kubectl get events -n deployment-lab
kubectl logs <pod-name> -n deployment-lab
```

---

## 18. Hands-on Practical Lab

### Scenario

You are a DevOps Engineer managing a production Nginx application.

The application currently runs three replicas.

Your tasks are to:
- Deploy the application.
- Scale it.
- Test self-healing.
- Update the image.
- Monitor the rollout.
- Roll back to the previous version.
- Configure a separate Recreate strategy.
- Troubleshoot an intentionally broken Deployment.

### Tasks

1. Create Namespace `deployment-lab`.
2. Create an Nginx Deployment with three replicas.
3. Verify the ReplicaSet and Pods.
4. Delete one Pod and observe self-healing.
5. Scale the Deployment to five replicas.
6. Scale it back to three replicas.
7. Update the image to another version.
8. Monitor the rolling update.
9. Inspect Deployment rollout history.
10. Roll back to a previous revision.
11. Pause and resume the Deployment.
12. Deploy a Recreate strategy example.
13. Deploy a resource-limited Deployment.
14. Intentionally deploy an invalid image.
15. Troubleshoot ImagePullBackOff.
16. Clean up all resources.

### Expected architecture

```text
                 Kubernetes Cluster
                         |
                    Deployment
                         |
                    ReplicaSet
                         |
               ___________________
              |         |         |
            Pod 1     Pod 2     Pod 3
              |         |         |
           Nginx     Nginx     Nginx
```

---

## 19. Deployment Interview Questions with Answers

### Q1. What is a Kubernetes Deployment?

**Answer:**

A Deployment is a Kubernetes workload resource used to manage stateless applications.

It manages ReplicaSets, which maintain the desired number of Pods.

Deployments support scaling, rolling updates, rollout history, and rollback.

### Q2. What is a ReplicaSet?

**Answer:**

A ReplicaSet ensures that a specified number of matching Pod replicas are running.

If a Pod is deleted or fails, the ReplicaSet creates a replacement to maintain the desired replica count.

### Q3. What is the difference between a Pod, ReplicaSet, and Deployment?

**Answer:**

A Pod runs one or more containers.

A ReplicaSet maintains the desired number of matching Pods.

A Deployment manages ReplicaSets and provides application release management, rolling updates, and rollback functionality.

The hierarchy is:

`Deployment -> ReplicaSet -> Pods -> Containers`

### Q4. Why should we use Deployments instead of creating Pods manually?

**Answer:**

Manually created Pods are not automatically replaced if deleted.

Deployments provide replica management, self-healing through ReplicaSets, scaling, controlled updates, and rollback capabilities.

This makes them more suitable for managing production applications.

### Q5. How does a Deployment create Pods?

**Answer:**

When we create a Deployment, the Deployment controller creates a ReplicaSet.

The ReplicaSet controller then creates Pods based on the Pod template and desired replica count.

### Q6. What happens if you delete a Pod managed by a Deployment?

**Answer:**

The ReplicaSet detects that the actual number of matching Pods is below the desired replica count.

It creates a replacement Pod to maintain the configured number of replicas.

### Q7. What is a rolling update?

**Answer:**

A rolling update gradually replaces old application Pods with new Pods.

It allows application versions to be updated incrementally rather than terminating all existing Pods at once.

It is the default Deployment update strategy.

### Q8. What is the Recreate strategy?

**Answer:**

The Recreate strategy terminates existing Pods before creating new Pods during a Deployment template update.

It may cause downtime and is useful when old and new application versions must not run simultaneously.

### Q9. What is maxSurge?

**Answer:**

`maxSurge` specifies the maximum number of additional Pods that can be created above the desired replica count during a rolling update.

For example, with three replicas and `maxSurge: 1`, the Deployment can temporarily have four Pods.

### Q10. What is maxUnavailable?

**Answer:**

`maxUnavailable` specifies the maximum number of Pods that can be unavailable during a rolling update, relative to the desired replica count.

For three replicas and `maxUnavailable: 1`, at least two replicas should remain available during a normally progressing rollout.

### Q11. What is the difference between maxSurge and maxUnavailable?

**Answer:**

`maxSurge` controls how many additional Pods can be created during an update.

`maxUnavailable` controls how many desired replicas can be unavailable during the update.

They help control rollout speed, capacity, and availability.

### Q12. How do you scale a Deployment?

**Answer:**

We can scale using:

```bash
kubectl scale deployment nginx-deployment --replicas=5
```

Alternatively, we can change `spec.replicas` in the YAML manifest and apply it again.

### Q13. How do you update the container image in a Deployment?

**Answer:**

Use:

```bash
kubectl set image deployment/nginx-deployment \
  nginx=nginx:1.28
```

Alternatively, update the image in the Deployment YAML and run `kubectl apply`.

### Q14. How do you check Deployment rollout status?

**Answer:**

Use:

```bash
kubectl rollout status deployment/nginx-deployment
```

It reports whether the rollout has completed successfully or is still progressing.

### Q15. How do you check Deployment history?

**Answer:**

Use:

```bash
kubectl rollout history deployment/nginx-deployment
```

To inspect a specific revision:

```bash
kubectl rollout history deployment/nginx-deployment --revision=2
```

### Q16. How do you roll back a Deployment?

**Answer:**

Use:

```bash
kubectl rollout undo deployment/nginx-deployment
```

To roll back to a particular revision:

```bash
kubectl rollout undo deployment/nginx-deployment --to-revision=2
```

### Q17. What is a Deployment revision?

**Answer:**

A revision represents a version of a Deployment's Pod template.

When the Pod template changes, Kubernetes creates a new Deployment revision and manages the corresponding ReplicaSet.

Changing only the replica count does not create a new revision.

### Q18. What is revisionHistoryLimit?

**Answer:**

`revisionHistoryLimit` defines how many old ReplicaSets are retained for rollback purposes after they have been scaled down.

The default is 10.

### Q19. What is the difference between kubectl scale and editing YAML?

**Answer:**

`kubectl scale` directly changes the desired replica count through the Kubernetes API.

Editing YAML and using `kubectl apply` follows a declarative workflow.

For GitOps and infrastructure management, keeping the manifest as the source of truth is generally preferable.

### Q20. What is self-healing in Kubernetes?

**Answer:**

Self-healing is Kubernetes' ability to reconcile actual state with desired state.

For example, if a Deployment requires three replicas and one Pod is deleted, its ReplicaSet creates another Pod to maintain three replicas.

### Q21. What happens if a node hosting Deployment Pods fails?

**Answer:**

Pods on the failed node become unavailable.

Kubernetes detects node unavailability and may eventually replace those Pods on healthy eligible nodes, subject to scheduling and storage constraints.

### Q22. What is the difference between Deployment and StatefulSet?

**Answer:**

Deployment is primarily used for stateless applications where replicas are generally interchangeable.

StatefulSet is designed for applications that require stable Pod identities, ordered operations, and stable persistent storage association.

Examples include distributed databases and clustered stateful systems.

### Q23. Can a Deployment manage multiple containers in one Pod?

**Answer:**

Yes. A Deployment's Pod template can define multiple containers.

All containers in a Pod are managed together as part of the same Pod lifecycle.

### Q24. What is the purpose of a Deployment selector?

**Answer:**

The selector identifies which Pods belong to the Deployment's ReplicaSet.

For `apps/v1`, the selector must be defined and must match the Pod template labels.

The selector is immutable after Deployment creation.

### Q25. What happens if the Deployment selector does not match the Pod template labels?

**Answer:**

Kubernetes rejects the Deployment because the selector must match the labels in the Pod template.

The selector and Pod template labels must be consistent.

### Q26. What is a paused Deployment?

**Answer:**

A paused Deployment temporarily stops processing rollout changes.

It allows us to make multiple Pod template updates before resuming the Deployment and starting the rollout.

Use:

```bash
kubectl rollout pause deployment/nginx-deployment
kubectl rollout resume deployment/nginx-deployment
```

### Q27. What is ImagePullBackOff in a Deployment?

**Answer:**

ImagePullBackOff indicates that Kubernetes repeatedly failed to pull the specified container image and is backing off before retrying.

Common causes include incorrect image names, invalid tags, private registry authentication failures, and network connectivity problems.

### Q28. What is ProgressDeadlineExceeded?

**Answer:**

It indicates that a Deployment failed to make sufficient progress within its configured progress deadline.

Possible causes include:
- Pods failing readiness checks.
- Invalid images.
- Insufficient cluster resources.
- Scheduling problems.
- Container startup failures.

Inspect Deployment conditions, Pod events, and logs to identify the cause.

### Q29. Does rolling back a Deployment restore database changes?

**Answer:**

No. A Deployment rollback restores the previous Pod template.

It does not automatically reverse database migrations, external service changes, or persistent data changes.

Database changes should be designed with backward compatibility and a separate migration rollback strategy.

### Q30. How would you perform a production application update?

**Answer:**

I would follow a controlled deployment process:

1. Build and tag a new application image.
2. Push the image to the container registry.
3. Update the Deployment manifest.
4. Apply the updated manifest.
5. Monitor rollout status.
6. Verify Pod readiness and application health.
7. Check application logs and metrics.
8. Run smoke tests.
9. Roll back if the release causes problems.

For production, I would also use readiness probes, appropriate rollout settings, resource requests and limits, and a deployment pipeline with approval controls.

---

## 20. Important Commands Cheat Sheet

```bash
# Create Deployment
kubectl create deployment nginx --image=nginx:stable

# Create Deployment with replicas
kubectl create deployment nginx --image=nginx:stable --replicas=3

# List Deployments
kubectl get deployments

# List ReplicaSets
kubectl get rs

# List Pods
kubectl get pods

# Describe Deployment
kubectl describe deployment nginx-deployment

# Scale Deployment
kubectl scale deployment nginx-deployment --replicas=5

# Update container image
kubectl set image deployment/nginx-deployment nginx=nginx:1.28

# Check rollout status
kubectl rollout status deployment/nginx-deployment

# View rollout history
kubectl rollout history deployment/nginx-deployment

# View specific revision
kubectl rollout history deployment/nginx-deployment --revision=2

# Rollback Deployment
kubectl rollout undo deployment/nginx-deployment

# Rollback to specific revision
kubectl rollout undo deployment/nginx-deployment --to-revision=2

# Restart Deployment
kubectl rollout restart deployment/nginx-deployment

# Pause Deployment
kubectl rollout pause deployment/nginx-deployment

# Resume Deployment
kubectl rollout resume deployment/nginx-deployment

# Watch Pods
kubectl get pods -w

# Get Deployment YAML
kubectl get deployment nginx-deployment -o yaml

# Delete Deployment
kubectl delete deployment nginx-deployment
```

---

## Key Takeaways

- Deployments manage application releases and ReplicaSets.
- ReplicaSets maintain the desired number of matching Pods.
- Deployments support scaling, rolling updates, and rollback.
- RollingUpdate is the default update strategy.
- Recreate terminates existing Pods before creating new ones during a template update.
- `maxSurge` controls additional Pods during a rollout.
- `maxUnavailable` controls the allowed unavailable replicas.
- Deployment revisions are created when the Pod template changes.
- `kubectl rollout undo` restores a previous Deployment revision.
- Readiness probes and resource configuration are important for reliable production rollouts.
- For stateless applications, Deployments are generally preferred over directly managing Pods or ReplicaSets.