# Kubernetes Troubleshooting Cheatsheet

## 1. Standard Troubleshooting Sequence

```text
Identify the issue
      |
      v
kubectl get
      |
      v
kubectl describe
      |
      v
kubectl get events
      |
      v
kubectl logs
      |
      v
Check dependencies
      |
      v
Apply fix and verify
```

## 2. Common Pod States

| State | Meaning |
|---|---|
| Pending | Pod not yet scheduled or waiting for setup |
| Running | Pod is assigned and at least one container is running |
| Succeeded | All containers completed successfully |
| Failed | All containers terminated and at least one failed |
| Unknown | Pod state cannot be determined |
| CrashLoopBackOff | Container repeatedly crashes with backoff |
| ImagePullBackOff | Image pulling repeatedly fails |
| ErrImagePull | Image pull attempt failed |
| CreateContainerConfigError | Container configuration cannot be prepared |
| ContainerCreating | Container setup is in progress |

## 3. ImagePullBackOff

Check:

```bash
kubectl describe pod <pod-name>
kubectl get events --sort-by=.lastTimestamp
```

Possible causes:

- Wrong image.
- Invalid tag.
- Private registry authentication failure.
- Network or registry issue.

## 4. CrashLoopBackOff

Check:

```bash
kubectl logs <pod-name>
kubectl logs <pod-name> --previous
kubectl describe pod <pod-name>
```

Possible causes:

- Application crash.
- Incorrect command.
- Missing environment variables.
- Failed liveness probe.
- Memory or resource problems.

## 5. Pending Pod

Check:

```bash
kubectl describe pod <pod-name>
kubectl get events -A
kubectl describe nodes
kubectl get pvc -A
```

Possible causes:

- Insufficient resources.
- Untolerated taints.
- Node affinity restrictions.
- Unbound PVC.
- No eligible nodes.

## 6. OOMKilled

Check:

```bash
kubectl describe pod <pod-name>
kubectl top pod <pod-name>
kubectl get pod <pod-name> -o yaml
```

Investigate memory usage, memory limits, application behavior, and sidecars.

## 7. Service Not Working

Check:

```bash
kubectl get svc
kubectl describe svc <service-name>
kubectl get pods --show-labels
kubectl get endpointslices \
  -l kubernetes.io/service-name=<service-name>
```

Verify:

- Selector.
- Pod readiness.
- Port and targetPort.
- Application listener.
- NetworkPolicy.

## 8. PVC Pending

Check:

```bash
kubectl get pvc -A
kubectl describe pvc <pvc-name>
kubectl get storageclass
kubectl get pv
```

Investigate StorageClass, provisioner, access modes, topology, and capacity.

## 9. Node NotReady

Check:

```bash
kubectl describe node <node-name>
kubectl get pods -A -o wide
kubectl get events -A
```

On the node:

```bash
sudo systemctl status kubelet
sudo systemctl status containerd
sudo journalctl -u kubelet -n 100 --no-pager
```

Check network connectivity, disk pressure, memory pressure, kubelet, and runtime health.

## 10. DNS Failure

Check CoreDNS:

```bash
kubectl get pods -n kube-system
kubectl get svc -n kube-system
kubectl logs -n kube-system deployment/coredns
```

Test DNS from a Pod:

```bash
kubectl run dns-test \
  --image=busybox:stable \
  --restart=Never \
  --command -- sleep 3600

kubectl exec dns-test -- nslookup kubernetes.default
```

## 11. Pod Running but Not Ready

Check:

```bash
kubectl describe pod <pod-name>
kubectl get pod <pod-name> -o yaml
kubectl logs <pod-name>
```

Investigate readiness probe configuration, application health endpoint, dependencies, and startup behavior.

## 12. Deployment Rollout Failure

Check:

```bash
kubectl rollout status deployment/<deployment-name>
kubectl rollout history deployment/<deployment-name>
kubectl describe deployment <deployment-name>
kubectl get pods
```

Rollback when necessary:

```bash
kubectl rollout undo deployment/<deployment-name>
```

## 13. Common Exit Codes

| Exit code | Typical meaning |
|---|---|
| 0 | Successful execution |
| 1 | General application error |
| 126 | Command found but not executable |
| 127 | Command not found |
| 137 | Process received SIGKILL |
| 139 | Segmentation fault signal |

Exit code 137 is not proof of OOM by itself. Confirm the termination reason and node/container events.

## 14. High-Value Debugging Commands

```bash
kubectl describe pod <pod-name>
kubectl logs <pod-name> --previous
kubectl get events -A --sort-by=.lastTimestamp
kubectl get pods -A -o wide
kubectl get endpointslices -A
kubectl top pods -A
kubectl top nodes
kubectl describe node <node-name>
```

## 15. Troubleshooting Best Practices

- Always inspect events.
- Check logs before deleting failed Pods.
- Compare desired state with observed state.
- Check dependencies such as DNS, storage, and networking.
- Avoid changing multiple things simultaneously.
- Confirm application recovery after making changes.
- Record the root cause and preventive action.