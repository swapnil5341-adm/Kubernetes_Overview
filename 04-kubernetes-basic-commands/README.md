# 04 - Kubernetes Basic Commands

## 1. Introduction

kubectl is the primary command-line tool used to communicate with and manage Kubernetes clusters.

It allows administrators and developers to:

- Manage Kubernetes resources.
- Deploy containerized applications.
- Monitor Pods and Nodes.
- Inspect cluster information.
- Troubleshoot application issues.
- View logs and execute commands inside containers.
- Manage Kubernetes configurations.

In this module, we will cover the most frequently used kubectl commands with practical examples.

## 2. kubectl Command Syntax

The general syntax of a kubectl command is:

```bash
kubectl [command] [TYPE] [NAME] [flags]
```

Example:

```bash
kubectl get pods -n default -o wide
```

Explanation:

| Parameter | Description |
|---|---|
| kubectl | Kubernetes CLI |
| get | Command |
| pods | Resource type |
| -n default | Namespace |
| -o wide | Output format |

### Common kubectl operations

| Command | Description |
|---|---|
| get | Display resources |
| describe | Show detailed resource information |
| create | Create resources |
| apply | Create or update resources declaratively |
| delete | Delete resources |
| edit | Edit live resources |
| explain | Explain Kubernetes resource fields |
| logs | View container logs |
| exec | Execute commands inside containers |
| cp | Copy files to and from containers |
| port-forward | Forward a local port to a Pod or Service |
| scale | Change the desired number of replicas |
| rollout | Manage Deployment rollouts |
| patch | Update selected resource fields |
| label | Manage resource labels |
| annotate | Manage resource annotations |

---

## 3. Cluster Information Commands

These commands help you inspect the Kubernetes cluster.

### 3.1 Check Cluster Information

```bash
kubectl cluster-info
```

Displays the Kubernetes Control Plane endpoint and available cluster services.

### 3.2 Check Kubernetes Version

```bash
kubectl version
```

Display client version:

```bash
kubectl version --client
```

Display version in YAML format:

```bash
kubectl version -o yaml
```

### 3.3 Check API Resources

```bash
kubectl api-resources
```

Displays the resource types supported by the API Server.

Example:

```bash
kubectl api-resources
```

Common resources include:

- Pods
- Services
- Deployments
- ReplicaSets
- ConfigMaps
- Secrets
- Namespaces
- StatefulSets

### 3.4 Check API Versions

```bash
kubectl api-versions
```

Displays the API versions supported by the cluster.

### 3.5 Check Current Context

```bash
kubectl config current-context
```

Displays the currently selected Kubernetes context.

### 3.6 Check All Contexts

```bash
kubectl config get-contexts
```

### 3.7 Switch Context

```bash
kubectl config use-context <context-name>
```

### 3.8 View kubeconfig

```bash
kubectl config view
```

Show only the current context:

```bash
kubectl config view --minify
```

---

## 4. Node Management Commands

Nodes are machines that participate in a Kubernetes cluster.

### 4.1 List Nodes

```bash
kubectl get nodes
```

Example output:

```text
NAME           STATUS   ROLES           AGE   VERSION
k8s-master     Ready    control-plane   10d   v1.37.x
k8s-worker1    Ready    <none>          10d   v1.37.x
```

### 4.2 Display Detailed Node Information

```bash
kubectl get nodes -o wide
```

Displays additional details such as internal IP, operating system and container runtime.

### 4.3 Describe a Node

```bash
kubectl describe node <node-name>
```

Displays:

- Node conditions
- CPU and memory capacity
- Allocatable resources
- Running Pods
- Taints
- Events

### 4.4 Check Node Resource Usage

```bash
kubectl top nodes
```

Requires metrics-server or another compatible resource metrics provider.

### 4.5 Cordon a Node

```bash
kubectl cordon <node-name>
```

Marks a node as unschedulable for new ordinary workloads.

Existing Pods continue running.

### 4.6 Uncordon a Node

```bash
kubectl uncordon <node-name>
```

Allows new workloads to be scheduled again.

### 4.7 Drain a Node

```bash
kubectl drain <node-name> \
--ignore-daemonsets \
--delete-emptydir-data
```

Evicts eligible Pods from a node to prepare it for maintenance.

Important:

- DaemonSet-managed Pods are not evicted by the normal drain operation.
- PodDisruptionBudgets can block eviction.
- Pods managed by controllers can be recreated on other nodes.
- Local data may be lost when emptyDir data is deleted.

### 4.8 Check Node Labels

```bash
kubectl get nodes --show-labels
```

Add a label:

```bash
kubectl label nodes <node-name> \
environment=production
```

Remove a label:

```bash
kubectl label nodes <node-name> \
environment-
```

---

## 5. Namespace Commands

Namespaces provide logical separation of Kubernetes resources.

### 5.1 List Namespaces

```bash
kubectl get namespaces
```

Short form:

```bash
kubectl get ns
```

### 5.2 Create Namespace

```bash
kubectl create namespace dev
```

### 5.3 Describe Namespace

```bash
kubectl describe namespace dev
```

### 5.4 Delete Namespace

```bash
kubectl delete namespace dev
```

Warning: Deleting a namespace also deletes the namespaced resources contained within it.

### 5.5 Set Default Namespace for Current Context

```bash
kubectl config set-context --current \
--namespace=dev
```

### 5.6 Check Resources in a Namespace

```bash
kubectl get all -n dev
```

Remember: `get all` does not display literally every resource type.

### 5.7 Check Resources Across All Namespaces

```bash
kubectl get pods -A
```

Equivalent:

```bash
kubectl get pods --all-namespaces
```

---

## 6. Pod Management Commands

Pods are the smallest deployable units in Kubernetes.

### 6.1 List Pods

```bash
kubectl get pods
```

### 6.2 List Pods Across All Namespaces

```bash
kubectl get pods -A
```

### 6.3 Display Additional Pod Information

```bash
kubectl get pods -o wide
```

### 6.4 Watch Pod Status

```bash
kubectl get pods -w
```

Continuously watches changes in Pod status.

### 6.5 Describe a Pod

```bash
kubectl describe pod <pod-name>
```

Useful for troubleshooting:

- Pod events
- Container states
- Image pull errors
- Scheduling failures
- Restart information
- Volume mount issues

### 6.6 Create a Pod

```bash
kubectl run nginx \
--image=nginx:latest
```

### 6.7 Delete a Pod

```bash
kubectl delete pod <pod-name>
```

### 6.8 Delete a Pod Immediately

```bash
kubectl delete pod <pod-name> \
--grace-period=0 \
--force
```

Use only when necessary. Force deletion does not guarantee that the underlying process has stopped on an unreachable node.

### 6.9 View Pod Logs

```bash
kubectl logs <pod-name>
```

Follow logs:

```bash
kubectl logs -f <pod-name>
```

Previous container logs:

```bash
kubectl logs <pod-name> \
--previous
```

For a multi-container Pod:

```bash
kubectl logs <pod-name> \
-c <container-name>
```

### 6.10 Execute Commands Inside a Pod

```bash
kubectl exec -it <pod-name> -- /bin/sh
```

For containers with Bash:

```bash
kubectl exec -it <pod-name> -- /bin/bash
```

For a specific container:

```bash
kubectl exec -it <pod-name> \
-c <container-name> -- /bin/sh
```

### 6.11 Copy Files to a Pod

```bash
kubectl cp local-file.txt \
default/<pod-name>:/tmp/file.txt
```

Copy from Pod to local machine:

```bash
kubectl cp \
default/<pod-name>:/tmp/file.txt \
./file.txt
```

---

## 7. Deployment Commands

Deployments manage replicated stateless application workloads.

### 7.1 Create Deployment

```bash
kubectl create deployment nginx \
--image=nginx:latest
```

### 7.2 List Deployments

```bash
kubectl get deployments
```

Short form:

```bash
kubectl get deploy
```

### 7.3 Describe Deployment

```bash
kubectl describe deployment nginx
```

### 7.4 Scale Deployment

```bash
kubectl scale deployment nginx \
--replicas=5
```

### 7.5 Check ReplicaSets

```bash
kubectl get replicasets
```

### 7.6 Update Container Image

```bash
kubectl set image deployment/nginx \
nginx=nginx:1.27
```

The container name must match the container name defined in the Deployment.

### 7.7 Check Rollout Status

```bash
kubectl rollout status deployment/nginx
```

### 7.8 Check Rollout History

```bash
kubectl rollout history deployment/nginx
```

### 7.9 Rollback Deployment

```bash
kubectl rollout undo deployment/nginx
```

### 7.10 Restart Deployment

```bash
kubectl rollout restart deployment/nginx
```

### 7.11 Delete Deployment

```bash
kubectl delete deployment nginx
```

---

## 8. Service Commands

Services provide stable network endpoints for accessing application Pods.

### 8.1 List Services

```bash
kubectl get services
```

Short form:

```bash
kubectl get svc
```

### 8.2 Create Service

```bash
kubectl expose deployment nginx \
--type=NodePort \
--port=80
```

### 8.3 Describe Service

```bash
kubectl describe service nginx
```

### 8.4 List Services Across All Namespaces

```bash
kubectl get svc -A
```

### 8.5 Check EndpointSlices

```bash
kubectl get endpointslices
```

### 8.6 Check Service Details

```bash
kubectl get svc nginx -o yaml
```

### 8.7 Delete Service

```bash
kubectl delete service nginx
```

---

## 9. YAML and Manifest Commands

Kubernetes resources can be managed using YAML manifest files.

### 9.1 Apply Manifest

```bash
kubectl apply -f deployment.yaml
```

### 9.2 Apply Entire Directory

```bash
kubectl apply -f ./manifests/
```

### 9.3 Create Resource Using Manifest

```bash
kubectl create -f pod.yaml
```

### 9.4 View Resource YAML

```bash
kubectl get pod nginx -o yaml
```

### 9.5 View Resource JSON

```bash
kubectl get pod nginx -o json
```

### 9.6 Validate Manifest Without Persisting Changes

```bash
kubectl apply --dry-run=client -f deployment.yaml
```

Server-side dry run:

```bash
kubectl apply --dry-run=server -f deployment.yaml
```

### 9.7 Delete Resources Using Manifest

```bash
kubectl delete -f deployment.yaml
```

### 9.8 Explain Resource Fields

```bash
kubectl explain pod
```

Explain Pod specification:

```bash
kubectl explain pod.spec
```

Explain Deployment specification:

```bash
kubectl explain deployment.spec
```

---

## 10. ConfigMap and Secret Commands

### 10.1 Create ConfigMap

```bash
kubectl create configmap app-config \
--from-literal=APP_ENV=production
```

### 10.2 List ConfigMaps

```bash
kubectl get configmaps
```

### 10.3 Describe ConfigMap

```bash
kubectl describe configmap app-config
```

### 10.4 Create Secret

```bash
kubectl create secret generic db-secret \
--from-literal=DB_USER=admin
```

### 10.5 List Secrets

```bash
kubectl get secrets
```

### 10.6 Describe Secret

```bash
kubectl describe secret db-secret
```

Note: Kubernetes Secrets are not automatically encrypted in etcd. Configure encryption at rest and appropriate RBAC controls for sensitive environments. Avoid putting actual credentials directly in shell history or Git repositories.

---

## 11. Storage Commands

### 11.1 List PersistentVolumes

```bash
kubectl get pv
```

### 11.2 List PersistentVolumeClaims

```bash
kubectl get pvc
```

### 11.3 List StorageClasses

```bash
kubectl get storageclass
```

Short form:

```bash
kubectl get sc
```

### 11.4 Describe PersistentVolumeClaim

```bash
kubectl describe pvc <pvc-name>
```

### 11.5 Describe PersistentVolume

```bash
kubectl describe pv <pv-name>
```

---

## 12. Troubleshooting Commands

These commands are particularly useful when working with production workloads.

### 12.1 Check All Cluster Events

```bash
kubectl get events -A \
--sort-by=.metadata.creationTimestamp
```

### 12.2 Describe Problematic Pod

```bash
kubectl describe pod <pod-name>
```

### 12.3 Check Container Logs

```bash
kubectl logs <pod-name>
```

### 12.4 Check Previous Container Logs

```bash
kubectl logs <pod-name> --previous
```

### 12.5 Check Node Status

```bash
kubectl get nodes
```

### 12.6 Check Resource Utilization

```bash
kubectl top nodes

kubectl top pods -A
```

Requires metrics-server or a compatible resource metrics provider.

### 12.7 Check System Pods

```bash
kubectl get pods -n kube-system
```

### 12.8 Check Pod Scheduling Details

```bash
kubectl describe pod <pod-name>
```

Look at the Events section for messages related to scheduling and container startup.

### 12.9 Check Service Connectivity Information

```bash
kubectl get svc

kubectl get endpointslices

kubectl get pods -o wide
```

### 12.10 Check Resource Status in All Namespaces

```bash
kubectl get pods,svc,deploy -A
```

---

## 13. Useful kubectl Output Formats

kubectl supports multiple output formats.

| Option | Description |
|---|---|
| -o wide | Additional information |
| -o yaml | YAML representation |
| -o json | JSON representation |
| -o name | Resource names only |
| -o custom-columns | Custom columns |
| -o jsonpath | Extract specific fields |

Examples:

### Display Pod Names Only

```bash
kubectl get pods -o name
```

### Display Pod Name and Node

```bash
kubectl get pods \
-o custom-columns=NAME:.metadata.name,NODE:.spec.nodeName
```

### Display Pod IP Addresses

```bash
kubectl get pods \
-o custom-columns=NAME:.metadata.name,IP:.status.podIP
```

### Extract Node Names

```bash
kubectl get nodes \
-o jsonpath='{.items[*].metadata.name}'
```

### Extract Pod IP Addresses

```bash
kubectl get pods \
-o jsonpath='{.items[*].status.podIP}'
```

---

## 14. Useful kubectl Shortcuts

Kubernetes supports short names for commonly used resources.

| Full Resource Name | Short Name |
|---|---|
| pods | po |
| services | svc |
| deployments | deploy |
| replicasets | rs |
| namespaces | ns |
| nodes | no |
| persistentvolumes | pv |
| persistentvolumeclaims | pvc |
| configmaps | cm |
| secrets | secret |
| serviceaccounts | sa |
| daemonsets | ds |
| statefulsets | sts |
| jobs | job |
| cronjobs | cj |
| ingress | ing |

Examples:

```bash
kubectl get po

kubectl get svc

kubectl get deploy

kubectl get rs

kubectl get ns

kubectl get no
```

To discover available short names:

```bash
kubectl api-resources
```

---

## 15. Practical Lab - Deploy and Manage Nginx

Let's perform a complete exercise using kubectl.

### Step 1: Create Deployment

```bash
kubectl create deployment nginx \
--image=nginx:latest \
--replicas=3
```

### Step 2: Check Deployment

```bash
kubectl get deployments
```

### Step 3: Check Pods

```bash
kubectl get pods -o wide
```

### Step 4: Expose Application

```bash
kubectl expose deployment nginx \
--type=NodePort \
--port=80
```

### Step 5: Check Service

```bash
kubectl get svc
```

### Step 6: Scale Application

```bash
kubectl scale deployment nginx \
--replicas=5
```

### Step 7: Check Updated Pods

```bash
kubectl get pods
```

### Step 8: Check Deployment Rollout

```bash
kubectl rollout status deployment/nginx
```

### Step 9: View Logs

```bash
kubectl logs deployment/nginx
```

### Step 10: Delete Application

```bash
kubectl delete deployment nginx

kubectl delete service nginx
```

---

## 16. Summary

In this module, we covered the most important Kubernetes CLI commands.

Important takeaways:

1. `kubectl get` displays Kubernetes resources.
2. `kubectl describe` displays detailed resource information.
3. `kubectl apply` creates or updates resources using manifests.
4. `kubectl delete` removes resources.
5. `kubectl logs` displays container logs.
6. `kubectl exec` executes commands inside containers.
7. `kubectl scale` changes Deployment replica counts.
8. `kubectl rollout` manages Deployment updates and rollbacks.
9. `kubectl config` manages cluster contexts.
10. `kubectl top` displays resource utilization when metrics are available.
11. `kubectl drain` prepares a node for maintenance.
12. `kubectl explain` helps understand resource fields.

**Key takeaway:** kubectl is the primary operational tool for managing Kubernetes clusters. Learning these commands will make everyday cluster administration and troubleshooting significantly easier.

---

## 17. Interview Questions

### Beginner-Level Questions

**Q1. What is kubectl?**

kubectl is the command-line tool used to communicate with the Kubernetes API Server.

**Q2. How do you list all Pods?**

```bash
kubectl get pods -A
```

**Q3. How do you check Kubernetes nodes?**

```bash
kubectl get nodes
```

**Q4. How do you create a Deployment?**

```bash
kubectl create deployment nginx --image=nginx
```

**Q5. How do you delete a Pod?**

```bash
kubectl delete pod <pod-name>
```

**Q6. How do you view Pod logs?**

```bash
kubectl logs <pod-name>
```

**Q7. What is the difference between get and describe?**

`get` displays resource information in a concise format, whereas `describe` provides detailed information, conditions and events.

**Q8. How do you check all namespaces?**

```bash
kubectl get namespaces
```

### Intermediate-Level Questions

**Q9. What is the difference between kubectl apply and kubectl create?**

`create` performs an imperative resource creation operation, while `apply` manages resources declaratively using configuration manifests.

**Q10. How do you scale a Deployment?**

```bash
kubectl scale deployment nginx --replicas=5
```

**Q11. How do you check previous container logs?**

```bash
kubectl logs <pod-name> --previous
```

**Q12. How do you execute a command inside a Pod?**

```bash
kubectl exec -it <pod-name> -- /bin/sh
```

**Q13. How do you check resource utilization?**

```bash
kubectl top nodes

kubectl top pods
```

**Q14. What is the purpose of kubectl drain?**

It safely evicts eligible workloads from a node for maintenance, subject to disruption constraints.

**Q15. What is the difference between cordon and drain?**

Cordon prevents new ordinary Pods from being scheduled on a node. Drain additionally evicts eligible existing Pods.

**Q16. How do you check rollout history?**

```bash
kubectl rollout history deployment/nginx
```

### Advanced and Scenario-Based Questions

**Q17. A Pod is stuck in CrashLoopBackOff. Which commands will you use?**

```bash
kubectl get pods

kubectl describe pod <pod-name>

kubectl logs <pod-name>

kubectl logs <pod-name> --previous
```

**Q18. How do you check which node is running a particular Pod?**

```bash
kubectl get pod <pod-name> -o wide
```

**Q19. How do you find all Pods running in a particular namespace?**

```bash
kubectl get pods -n <namespace>
```

**Q20. How do you check all cluster events?**

```bash
kubectl get events -A \
--sort-by=.metadata.creationTimestamp
```

**Q21. How do you restart a Deployment without deleting it?**

```bash
kubectl rollout restart deployment/nginx
```

**Q22. How do you check the IP address of every Pod?**

```bash
kubectl get pods -o wide
```

Or:

```bash
kubectl get pods \
-o custom-columns=NAME:.metadata.name,IP:.status.podIP
```

**Q23. How do you find which containers are running inside a Pod?**

```bash
kubectl describe pod <pod-name>
```

**Q24. How do you check why a Pod is not getting scheduled?**

```bash
kubectl describe pod <pod-name>
```

Inspect the Events section for scheduling failures.

**Q25. How do you connect to a Service locally without exposing it externally?**

```bash
kubectl port-forward service/nginx 8080:80
```

**Q26. How do you get the YAML configuration of an existing Deployment?**

```bash
kubectl get deployment nginx -o yaml
```

**Q27. How do you check the current Kubernetes cluster context?**

```bash
kubectl config current-context
```

**Q28. How do you remove a node from receiving new Pods and prepare it for maintenance?**

```bash
kubectl cordon <node-name>

kubectl drain <node-name> \
--ignore-daemonsets \
--delete-emptydir-data
```

---

## 18. Quick Revision Cheat Sheet

| Requirement | Command |
|---|---|
| List Pods | `kubectl get pods` |
| List all Pods | `kubectl get pods -A` |
| List Nodes | `kubectl get nodes` |
| List Services | `kubectl get svc` |
| List Deployments | `kubectl get deploy` |
| Describe Pod | `kubectl describe pod NAME` |
| Pod Logs | `kubectl logs NAME` |
| Previous Logs | `kubectl logs NAME --previous` |
| Enter Pod | `kubectl exec -it NAME -- /bin/sh` |
| Create Deployment | `kubectl create deployment NAME --image=IMAGE` |
| Scale Deployment | `kubectl scale deployment NAME --replicas=3` |
| Apply YAML | `kubectl apply -f FILE.yaml` |
| Delete YAML resources | `kubectl delete -f FILE.yaml` |
| Watch Pods | `kubectl get pods -w` |
| Cluster Info | `kubectl cluster-info` |
| Node Resources | `kubectl top nodes` |
| Pod Resources | `kubectl top pods` |
| Restart Deployment | `kubectl rollout restart deployment/NAME` |
| Rollback Deployment | `kubectl rollout undo deployment/NAME` |
| Check Events | `kubectl get events -A` |
| Current Context | `kubectl config current-context` |
| Explain Resource | `kubectl explain pod` |

**End of Module 04 - Kubernetes Basic Commands**