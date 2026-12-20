**File:** `nodejs-application/README.md`

# Project 2 – Node.js Application

## Architecture

```text
Node.js Source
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
  +---+---+
  |       |
 Pod 1   Pod 2
  |       |
  +---+---+
      |
   Service
```

## 1. Build application

The application source is in `app/`.

## 2. Build Docker image

```bash
docker build -t YOUR_USERNAME/nodejs-app:v1 .
```

## 3. Test locally

```bash
docker run --rm -p 3000:3000 \
  YOUR_USERNAME/nodejs-app:v1
```

Test:

```bash
curl http://localhost:3000
curl http://localhost:3000/health
```

## 4. Push image

```bash
docker login
docker push YOUR_USERNAME/nodejs-app:v1
```

For a private repository, configure an imagePullSecret in Kubernetes.

## 5. Update the manifest

Replace `YOUR_USERNAME` in `manifests/deployment.yaml`.

## 6. Deploy

```bash
kubectl apply -f manifests/configmap.yaml
kubectl apply -f manifests/deployment.yaml
kubectl apply -f manifests/service.yaml
```

## 7. Verify

```bash
kubectl get pods -n nodejs-project
kubectl get svc -n nodejs-project
kubectl rollout status deployment/nodejs-app -n nodejs-project
```

## 8. Test

```bash
kubectl port-forward -n nodejs-project \
  svc/nodejs-service 3000:3000
```

```bash
curl http://localhost:3000
```

## 9. Update application

Build a new image tag and update the Deployment image. Prefer changing the declared manifest in Git rather than making repeated live-only changes.

## 10. Cleanup

```bash
kubectl delete namespace nodejs-project
```

## Completion checklist

- [ ] Created Node.js application.
- [ ] Built Docker image.
- [ ] Tested image locally.
- [ ] Pushed image to registry.
- [ ] Created Kubernetes Deployment.
- [ ] Configured Service.
- [ ] Tested readiness and liveness.
- [ ] Updated the application image.