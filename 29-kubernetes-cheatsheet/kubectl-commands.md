# Kubernetes kubectl Commands Cheatsheet

## 1. Cluster Information

```bash
kubectl version
kubectl version --client
kubectl cluster-info
kubectl get nodes
kubectl get nodes -o wide
kubectl describe node <node-name>
kubectl get namespaces
kubectl api-resources
kubectl api-versions
```

## 2. Context and Namespace

```bash
# List contexts
kubectl config get-contexts

# Current context
kubectl config current-context

# Switch context
kubectl config use-context <context-name>

# Change default namespace for current context
kubectl config set-context --current --namespace=production

# View kubeconfig
kubectl config view

# Create namespace
kubectl create namespace development

# Delete namespace
kubectl delete namespace development
```

## 3. Pods

```bash
kubectl get pods
kubectl get pods -A
kubectl get pods -o wide
kubectl get pods --show-labels
kubectl describe pod <pod-name>

# Create Pod
kubectl run nginx --image=nginx:stable

# Delete Pod
kubectl delete pod <pod-name>

# Execute command inside container
kubectl exec -it <pod-name> -- sh

# Multi-container Pod
kubectl exec -it <pod-name> -c <container-name> -- sh

# Logs
kubectl logs <pod-name>
kubectl logs <pod-name> -f
kubectl logs <pod-name> --previous
kubectl logs <pod-name> -c <container-name>
```

## 4. Deployments and ReplicaSets

```bash
# Create Deployment
kubectl create deployment nginx --image=nginx:stable

# List Deployments
kubectl get deployments -A

# Scale
kubectl scale deployment nginx --replicas=5

# Update image
kubectl set image deployment/nginx nginx=nginx:1.27

# Check rollout
kubectl rollout status deployment/nginx

# Rollout history
kubectl rollout history deployment/nginx

# Rollback
kubectl rollout undo deployment/nginx

# Restart Deployment
kubectl rollout restart deployment/nginx

# Delete Deployment
kubectl delete deployment nginx

# ReplicaSets
kubectl get rs
kubectl describe rs <replicaset-name>
```

## 5. Services and Networking

```bash
kubectl get services
kubectl get svc -A

kubectl expose deployment nginx \
  --port=80 \
  --target-port=80 \
  --type=ClusterIP

kubectl describe service nginx

kubectl get endpointslices -A

kubectl get ingress -A
kubectl describe ingress <ingress-name>
```

## 6. ConfigMaps and Secrets

```bash
# Create ConfigMap
kubectl create configmap app-config \
  --from-literal=APP_ENV=production

# List ConfigMaps
kubectl get configmaps -A

# Describe ConfigMap
kubectl describe configmap app-config

# Create Secret
kubectl create secret generic app-secret \
  --from-literal=password='replace-me'

# List Secrets
kubectl get secrets -A

# Describe Secret
kubectl describe secret app-secret

# Delete Secret
kubectl delete secret app-secret
```

Avoid passing real credentials directly in shell commands on shared systems because they can end up in shell history or process listings.

## 7. Storage

```bash
kubectl get pv
kubectl get pvc -A
kubectl describe pvc <pvc-name>
kubectl get storageclass
kubectl describe storageclass <storage-class-name>
```

## 8. Resource Management

```bash
kubectl top nodes
kubectl top pods
kubectl top pods -A

kubectl describe node <node-name>
kubectl get resourcequota -A
kubectl get limitrange -A
```

## 9. Jobs and CronJobs

```bash
kubectl get jobs -A
kubectl describe job <job-name>

kubectl get cronjobs -A
kubectl describe cronjob <cronjob-name>

kubectl create job test-job --image=busybox:stable \
  -- echo "Hello Kubernetes"
```

## 10. Labels and Annotations

```bash
kubectl label pod nginx environment=production
kubectl get pods --show-labels

kubectl get pods -l app=nginx

kubectl annotate pod nginx owner=devops
```

Remove a label:

```bash
kubectl label pod nginx environment-
```

## 11. Events and Troubleshooting

```bash
kubectl get events -A --sort-by=.lastTimestamp

kubectl describe pod <pod-name>

kubectl logs <pod-name>

kubectl logs <pod-name> --previous

kubectl get pods -A -o wide
```

## 12. YAML and Manifest Commands

```bash
# Apply manifest
kubectl apply -f deployment.yaml

# Apply directory
kubectl apply -f ./manifests/

# Delete resources from manifest
kubectl delete -f deployment.yaml

# Client-side validation
kubectl apply --dry-run=client -f deployment.yaml

# Server-side validation
kubectl apply --dry-run=server -f deployment.yaml

# Show differences
kubectl diff -f deployment.yaml

# Export current resource representation
kubectl get deployment nginx -o yaml

# Generate YAML without creating resource
kubectl create deployment nginx \
  --image=nginx:stable \
  --dry-run=client -o yaml
```

## 13. Node Management

```bash
kubectl get nodes

kubectl cordon <node-name>

kubectl drain <node-name> --ignore-daemonsets

kubectl uncordon <node-name>

kubectl describe node <node-name>
```

Review drain behavior and PodDisruptionBudgets before maintenance.

## 14. Useful Output Formats

```bash
kubectl get pods -o wide
kubectl get pods -o yaml
kubectl get pods -o json
kubectl get pods -o name

kubectl get pods \
  -o custom-columns=NAME:.metadata.name,STATUS:.status.phase,NODE:.spec.nodeName
```

## 15. Shell Shortcuts

Check available kubectl resources and fields:

```bash
kubectl explain pod
kubectl explain pod.spec
kubectl explain deployment.spec
kubectl explain service.spec
```

Enable Bash completion where supported:

```bash
source <(kubectl completion bash)
```

For zsh:

```bash
source <(kubectl completion zsh)
```

## Quick Revision

| Task | Command |
|---|---|
| List Pods | `kubectl get pods` |
| All namespaces | `kubectl get pods -A` |
| Pod details | `kubectl describe pod NAME` |
| Pod logs | `kubectl logs NAME` |
| Previous logs | `kubectl logs NAME --previous` |
| Execute shell | `kubectl exec -it NAME -- sh` |
| Scale | `kubectl scale deployment NAME --replicas=3` |
| Rollback | `kubectl rollout undo deployment/NAME` |
| Apply YAML | `kubectl apply -f file.yaml` |
| Node details | `kubectl describe node NAME` |
| Events | `kubectl get events -A` |
| Resource usage | `kubectl top pods -A` |