# 05 - Kubernetes YAML Manifests

## Overview

Kubernetes YAML manifests are configuration files used to define the desired state of Kubernetes resources.

Instead of manually creating resources using multiple `kubectl` commands, we can define the configuration in YAML files and apply them to the cluster.

In this module, we will learn:

- Kubernetes manifest structure.
- YAML syntax and indentation.
- Kubernetes API versions and resource kinds.
- Metadata, labels, selectors, and specifications.
- Declarative resource management.
- Creating Pods, Namespaces, and Deployments using YAML.
- Validating and troubleshooting manifests.

---

## 1. What is a Kubernetes YAML Manifest?

A Kubernetes manifest is a YAML or JSON configuration file that describes a Kubernetes resource.

For example, a Pod manifest defines:
- Pod name.
- Container image.
- Container ports.
- Resource requests and limits.
- Environment variables.
- Volumes and other configurations.

Kubernetes uses the manifest to create and maintain the requested resource state.

### Imperative vs Declarative Approach

**Imperative approach**

We directly execute commands to create or modify resources.

```bash
kubectl run nginx --image=nginx
kubectl create namespace dev
kubectl create deployment nginx --image=nginx
```

**Declarative approach**

We define the desired configuration in YAML files.

```bash
kubectl apply -f pod.yaml
kubectl apply -f namespace.yaml
kubectl apply -f deployment.yaml
```

### Difference

| Imperative | Declarative |
|---|---|
| Uses direct commands | Uses configuration files |
| Specifies individual actions | Defines desired state |
| Useful for quick operations | Useful for repeatable deployments |
| Changes can be harder to track | YAML can be version-controlled |
| Less suitable for complex configurations | Preferred for managing application resources |

---

## 2. Structure of a Kubernetes Manifest

Most Kubernetes resource manifests follow this structure:

```yaml
apiVersion: v1
kind: Pod

metadata:
  name: nginx-pod
  labels:
    app: nginx

spec:
  containers:
    - name: nginx
      image: nginx:stable
      ports:
        - containerPort: 80
```

### Important fields

| Field | Description |
|---|---|
| apiVersion | Kubernetes API version used by the resource |
| kind | Type of Kubernetes resource |
| metadata | Resource name, namespace, labels, annotations |
| spec | Desired configuration of the resource |
| status | Current observed state, maintained by Kubernetes |

**Important:** `status` is generally populated and updated by Kubernetes. You normally do not define it in your application manifests.

### Understanding apiVersion

Different Kubernetes resources use different API groups and versions.

| Resource | Common API version |
|---|---|
| Pod | v1 |
| Namespace | v1 |
| Service | v1 |
| ConfigMap | v1 |
| Secret | v1 |
| Deployment | apps/v1 |
| ReplicaSet | apps/v1 |
| DaemonSet | apps/v1 |
| StatefulSet | apps/v1 |
| Job | batch/v1 |
| CronJob | batch/v1 |

You can inspect available API resources:

```bash
kubectl api-resources
```

Check a specific resource's API information:

```bash
kubectl explain pod
kubectl explain deployment
kubectl explain deployment.spec
kubectl explain deployment.spec.template
```

---

## 3. YAML Syntax Fundamentals

YAML is indentation-sensitive. Kubernetes manifests typically use two spaces for each indentation level.

### Key-value pairs

```yaml
name: nginx
image: nginx:stable
replicas: 3
```

### Lists

Use a hyphen to define list items.

```yaml
containers:
  - name: nginx
    image: nginx:stable

  - name: busybox
    image: busybox:stable
```

### Nested objects

```yaml
metadata:
  labels:
    app: nginx
    environment: production
```

### Boolean and numeric values

```yaml
replicas: 3
enabled: true
```

### Comments

```yaml
# This is a Kubernetes manifest
apiVersion: v1
kind: Pod
```

### Important YAML rules

1. Use consistent indentation.
2. Avoid using tabs; use spaces.
3. Maintain correct parent-child relationships.
4. Use a hyphen for list items.
5. Use quotes when strings could be interpreted as another YAML type or contain ambiguous values.
6. Ensure labels and selectors match where required.

---

## 4. Understanding Metadata

Metadata provides information about a Kubernetes resource.

Example:

```yaml
metadata:
  name: nginx-pod
  namespace: dev
  labels:
    app: nginx
    environment: development
  annotations:
    description: "Nginx application pod"
```

### Labels

Labels are key-value pairs used to identify and organize Kubernetes resources.

Example:

```yaml
labels:
  app: nginx
  environment: production
```

Find resources using labels:

```bash
kubectl get pods --show-labels
kubectl get pods -l app=nginx
kubectl get pods -l environment=production
```

### Annotations

Annotations store additional metadata that is not generally used for selecting resources.

Example:

```yaml
annotations:
  owner: devops-team
  description: "Frontend application"
```

### Labels vs Annotations

| Labels | Annotations |
|---|---|
| Used for identification and selection | Used for additional metadata |
| Can be used with selectors | Not used by standard label selectors |
| Usually short key-value information | Can contain larger or descriptive values |

---

## 5. Understanding spec

The `spec` field defines the desired state of a resource.

For a Pod, it defines containers, images, ports, volumes, and other Pod settings.

For a Deployment, it defines replicas, selectors, Pod templates, and rollout strategy.

Example:

```yaml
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

Notice that a Deployment has a nested Pod specification inside `template.spec`.

---

## 6. Creating Resources Using YAML

We will create three resources:

1. Namespace: `dev`
2. Standalone Pod: `nginx-pod`
3. Deployment: `nginx-deployment`

The Pod and Deployment use different labels so that the Deployment does not accidentally select the standalone Pod.

### Step 1: Create Namespace

Apply the namespace manifest first:

```bash
kubectl apply -f namespace.yaml
```

Verify:

```bash
kubectl get namespaces
kubectl get namespace dev
```

### Step 2: Create Pod

```bash
kubectl apply -f pod.yaml
```

Verify:

```bash
kubectl get pods -n dev
kubectl describe pod nginx-pod -n dev
```

### Step 3: Create Deployment

```bash
kubectl apply -f deployment.yaml
```

Verify:

```bash
kubectl get deployments -n dev
kubectl get pods -n dev
kubectl describe deployment nginx-deployment -n dev
```

### Step 4: Check all resources

```bash
kubectl get all -n dev
```

Check the labels:

```bash
kubectl get pods -n dev --show-labels
```

---

## 7. Validating YAML Manifests

Always validate manifests before applying them to a cluster.

### Client-side dry run

Checks whether the manifest can be processed locally:

```bash
kubectl apply --dry-run=client -f pod.yaml
```

Validate all manifests:

```bash
kubectl apply --dry-run=client -f .
```

### Server-side dry run

Submits the request to the API server for validation without persisting the resource:

```bash
kubectl apply --dry-run=server -f deployment.yaml
```

### View changes before applying

```bash
kubectl diff -f deployment.yaml
```

### Get the complete resource YAML

```bash
kubectl get pod nginx-pod -n dev -o yaml
kubectl get deployment nginx-deployment -n dev -o yaml
```

### Explain resource fields

```bash
kubectl explain pod.spec
kubectl explain pod.spec.containers
kubectl explain deployment.spec
kubectl explain deployment.spec.replicas
```

---

## 8. Updating Existing Resources

One of the main benefits of declarative management is that you can update the YAML file and apply it again.

For example, update the Deployment replicas from 3 to 5:

```yaml
spec:
  replicas: 5
```

Apply the updated manifest:

```bash
kubectl apply -f deployment.yaml
```

Verify:

```bash
kubectl get deployment nginx-deployment -n dev
kubectl get pods -n dev
```

Kubernetes reconciles the actual state toward the desired state.

---

## 9. Deleting Resources

Delete individual resources:

```bash
kubectl delete -f pod.yaml
kubectl delete -f deployment.yaml
kubectl delete -f namespace.yaml
```

Deleting a Namespace also deletes the namespaced resources inside it.

Alternatively:

```bash
kubectl delete namespace dev
```

---

## 10. Common YAML Manifest Errors

| Error | Possible reason | Solution |
|---|---|---|
| mapping values are not allowed | Incorrect YAML syntax | Check colons and indentation |
| did not find expected key | Invalid nesting | Correct indentation |
| no matches for kind | Incorrect API version or kind | Check `apiVersion` and `kind` |
| namespace not found | Namespace not created | Apply namespace manifest first |
| selector does not match template labels | Deployment selector mismatch | Match selector and Pod template labels |
| ImagePullBackOff | Image cannot be pulled | Check image name, tag, and registry access |
| CrashLoopBackOff | Container repeatedly exits | Check logs and container configuration |

Useful troubleshooting commands:

```bash
kubectl get events -n dev --sort-by=.metadata.creationTimestamp
kubectl describe pod <pod-name> -n dev
kubectl logs <pod-name> -n dev
kubectl get pods -n dev -o wide
```

---

## 11. Practical Exercise

Complete the following tasks:

1. Create the `dev` Namespace.
2. Deploy a standalone Nginx Pod using `pod.yaml`.
3. Deploy an Nginx Deployment with 3 replicas.
4. Verify all Pods are running.
5. Change the Deployment replica count to 5.
6. Apply the updated manifest.
7. Verify that 5 Deployment Pods are running.
8. Inspect the Deployment using `kubectl describe`.
9. Delete the resources using their YAML files.

### Expected resource overview

```text
Namespace: dev

Standalone Pod:
  nginx-pod

Deployment:
  nginx-deployment
  Replicas: 5

Deployment Pods:
  nginx-deployment-xxxxx
  nginx-deployment-yyyyy
  nginx-deployment-zzzzz
  ...
```

---

## 12. Interview Questions

1. What is a Kubernetes manifest?
2. What is the difference between imperative and declarative management?
3. What are the mandatory fields in a typical Kubernetes manifest?
4. What is the purpose of `apiVersion`?
5. What is the difference between `kind` and `metadata`?
6. What is the purpose of `spec`?
7. What is the purpose of `status`?
8. What is the difference between labels and annotations?
9. Why is YAML indentation important?
10. What is the difference between `kubectl create` and `kubectl apply`?
11. What does `kubectl apply -f` do?
12. What is the purpose of `kubectl explain`?
13. What is the difference between client-side and server-side dry run?
14. What is the purpose of `kubectl diff`?
15. Why must a Deployment selector match its Pod template labels?
16. Can multiple Kubernetes resources be defined in one YAML file?
17. What happens when you delete a Namespace?
18. What happens when you change the replica count in a Deployment manifest?
19. How can you check the final YAML representation of an existing resource?
20. Why should Kubernetes manifests be stored in Git?

---

## 13. Useful Commands Cheat Sheet

```bash
# Apply a manifest
kubectl apply -f pod.yaml

# Apply all YAML files in a directory
kubectl apply -f .

# Delete resources defined in a manifest
kubectl delete -f pod.yaml

# Validate locally
kubectl apply --dry-run=client -f pod.yaml

# Validate through API server
kubectl apply --dry-run=server -f pod.yaml

# Preview differences
kubectl diff -f deployment.yaml

# View resource YAML
kubectl get pod nginx-pod -n dev -o yaml

# Explain resource structure
kubectl explain pod.spec

# Get resources with labels
kubectl get pods -n dev --show-labels

# Describe resource
kubectl describe deployment nginx-deployment -n dev

# View events
kubectl get events -n dev
```

---

## Key Takeaways

- Kubernetes YAML manifests define the desired state of resources.
- `apiVersion` identifies the API version.
- `kind` identifies the resource type.
- `metadata` contains resource identification information.
- `spec` defines the desired configuration.
- Kubernetes maintains the actual state and reports it through `status`.
- `kubectl apply -f` is the standard declarative workflow.
- Validate manifests before applying them.
- Store manifests in Git to maintain version history and enable repeatable deployments.