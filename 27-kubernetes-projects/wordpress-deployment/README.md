**File:** `wordpress-deployment/README.md`

# Project 4 – WordPress on Kubernetes

## Architecture

```text
             Browser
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
        MySQL Deployment
                |
                v
          MySQL PVC
```

## 1. Create namespace and credentials

```bash
kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/secret.yaml
```

## 2. Deploy MySQL

```bash
kubectl apply -f manifests/mysql-deployment.yaml
kubectl apply -f manifests/mysql-service.yaml
```

Wait for MySQL:

```bash
kubectl rollout status deployment/mysql -n wordpress-project
```

## 3. Deploy WordPress

```bash
kubectl apply -f manifests/wordpress-deployment.yaml
kubectl apply -f manifests/wordpress-service.yaml
```

## 4. Verify

```bash
kubectl get pods,svc,pvc -n wordpress-project
kubectl logs deployment/wordpress -n wordpress-project
```

## 5. Access WordPress

```bash
kubectl port-forward -n wordpress-project \
  svc/wordpress-service 8080:80
```

Open:

```text
http://localhost:8080
```

Complete the WordPress installation through the browser.

## 6. Persistence considerations

This project uses persistent storage for MySQL and WordPress uploads.

For production, plan:

- Database backups.
- WordPress uploads backups.
- Restore testing.
- Secure credentials.
- Storage capacity and expansion.
- Database availability and recovery.
- TLS and ingress security.

The sample database is a single replica and is not highly available.

## 7. Cleanup

```bash
kubectl delete namespace wordpress-project
```

Check PVC and PV reclaim behavior before cleanup.

## Completion checklist

- [ ] Created namespace.
- [ ] Created credentials.
- [ ] Deployed MySQL.
- [ ] Verified MySQL Service.
- [ ] Deployed WordPress.
- [ ] Connected WordPress to MySQL.
- [ ] Opened WordPress setup page.
- [ ] Verified persistence resources.
- [ ] Inspected application logs.