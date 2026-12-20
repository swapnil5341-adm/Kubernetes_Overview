**File:** `nginx-deployment/README.md`

# Project 1 – Nginx Deployment

## Architecture

```text
Browser / Client
      |
      v
Ingress (optional)
      |
      v
ClusterIP Service
      |
      v
Nginx Deployment
  |     |     |
 Pod   Pod   Pod
```

## 1. Create namespace

```bash
kubectl apply -f manifests/namespace.yaml
```

## 2. Apply configuration

```bash
kubectl apply -f manifests/configmap.yaml
```

## 3. Deploy Nginx

```bash
kubectl apply -f manifests/deployment.yaml
kubectl apply -f manifests/service.yaml
```

## 4. Verify

```bash
kubectl get all -n nginx-project
kubectl get pods -n nginx-project -o wide
kubectl get endpointslices -n nginx-project
```

## 5. Test locally

```bash
kubectl port-forward -n nginx-project \
  svc/nginx-service 8080:80
```

Open `http://localhost:8080`.

## 6. Test scaling

```bash
kubectl scale deployment nginx-deployment \
  --replicas=5 -n nginx-project

kubectl get pods -n nginx-project
```

## 7. Test rolling update

```bash
kubectl set image deployment/nginx-deployment \
  nginx=nginx:1.27 -n nginx-project

kubectl rollout status deployment/nginx-deployment \
  -n nginx-project
```

Use a currently supported image tag for your environment. The version above is an example, not a recommendation to use an outdated image in production.

## 8. Troubleshooting

```bash
kubectl describe deployment nginx-deployment -n nginx-project
kubectl describe pods -n nginx-project
kubectl logs -l app=nginx -n nginx-project
kubectl get events -n nginx-project --sort-by=.lastTimestamp
```

## 9. Cleanup

```bash
kubectl delete namespace nginx-project
```

## Completion checklist

- [ ] Created namespace.
- [ ] Created ConfigMap.
- [ ] Deployed three Nginx replicas.
- [ ] Exposed Nginx through a Service.
- [ ] Tested using port-forward.
- [ ] Scaled replicas.
- [ ] Performed a rolling update.
- [ ] Inspected logs and events.