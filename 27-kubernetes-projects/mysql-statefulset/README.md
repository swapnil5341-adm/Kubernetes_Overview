**File:** `mysql-statefulset/README.md`

# Project 3 – MySQL StatefulSet

## Architecture

```text
        Application
             |
             v
       MySQL Service
             |
             v
       MySQL StatefulSet
             |
             v
          mysql-0
             |
             v
          PVC
             |
             v
       Persistent Volume
```

This lab deploys one MySQL instance. It does not configure replication or automatic failover.

## 1. Create namespace and Secret

```bash
kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/secret.yaml
```

For a real deployment, generate the Secret from a secure source rather than committing a base64-encoded password to Git.

## 2. Create Services

```bash
kubectl apply -f manifests/headless-service.yaml
kubectl apply -f manifests/service.yaml
```

## 3. Deploy MySQL

```bash
kubectl apply -f manifests/statefulset.yaml
```

## 4. Verify

```bash
kubectl get statefulset,pods,svc,pvc -n mysql-project
kubectl describe pod mysql-0 -n mysql-project
```

## 5. Connect to MySQL

```bash
kubectl exec -it mysql-0 -n mysql-project -- \
  mysql -u root -p
```

Enter the password from your Secret.

## 6. Test persistence

Create a database:

```sql
CREATE DATABASE kubernetes_demo;
SHOW DATABASES;
```

Delete the Pod:

```bash
kubectl delete pod mysql-0 -n mysql-project
```

Wait for the StatefulSet to recreate it:

```bash
kubectl get pods -n mysql-project -w
```

Connect again and verify the database still exists.

## 7. Inspect storage

```bash
kubectl get pvc -n mysql-project
kubectl describe pvc -n mysql-project
```

## 8. Cleanup

```bash
kubectl delete namespace mysql-project
```

Inspect PV and storage lifecycle before deleting anything. PVC deletion and backing-volume deletion depend on the storage provisioner and reclaim policy.

## Completion checklist

- [ ] Created MySQL Secret.
- [ ] Created headless Service.
- [ ] Created ClusterIP Service.
- [ ] Deployed StatefulSet.
- [ ] Verified PVC creation.
- [ ] Connected to MySQL.
- [ ] Created a test database.
- [ ] Deleted and recreated the Pod.
- [ ] Verified data persistence.