**File:** `microservices-application/README.md`

# Project 5 – Microservices Application on Kubernetes

## 1. Architecture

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

## 2. Application responsibilities

| Component | Responsibility |
|---|---|
| Frontend | Serves the web interface |
| Backend | Exposes API endpoints |
| Database | Stores persistent application data |
| Ingress | Routes external HTTP traffic |
| Services | Provide stable internal networking |

## 3. Deployment sequence

```bash
kubectl apply -f manifests/namespace.yaml

kubectl apply -f manifests/secret.yaml
kubectl apply -f manifests/configmap.yaml

kubectl apply -f manifests/database-statefulset.yaml
kubectl apply -f manifests/database-service.yaml
```

Wait for database:

```bash
kubectl rollout status statefulset/database \
  -n microservices-project
```

Deploy backend and frontend:

```bash
kubectl apply -f manifests/backend-deployment.yaml
kubectl apply -f manifests/backend-service.yaml

kubectl apply -f manifests/frontend-deployment.yaml
kubectl apply -f manifests/frontend-service.yaml
```

Apply ingress when an Ingress Controller is installed:

```bash
kubectl apply -f manifests/ingress.yaml
```

## 4. Verify

```bash
kubectl get all -n microservices-project
kubectl get pvc -n microservices-project
kubectl get ingress -n microservices-project
```

## 5. Test service discovery

From a temporary Pod in the same namespace:

```bash
kubectl run network-test \
  --image=busybox:1.36 \
  -n microservices-project \
  --restart=Never \
  --command -- sleep 3600
```

Test the backend Service:

```bash
kubectl exec -it network-test \
  -n microservices-project -- \
  nslookup backend-service
```

Test the database Service:

```bash
kubectl exec -it network-test \
  -n microservices-project -- \
  nslookup database-service
```

## 6. Scale frontend

```bash
kubectl scale deployment frontend \
  --replicas=3 -n microservices-project
```

## 7. Troubleshoot service communication

```bash
kubectl get endpointslices -n microservices-project

kubectl logs deployment/backend -n microservices-project

kubectl describe pod -n microservices-project
```

Check:

- Correct Service selectors.
- Correct container and Service ports.
- Backend environment variables.
- Database credentials.
- DNS resolution.
- Network Policies.
- Pod readiness.

## 8. Cleanup

```bash
kubectl delete namespace microservices-project
```

Review persistent storage lifecycle before cleanup.

## Completion checklist

- [ ] Deployed database.
- [ ] Verified persistent storage.
- [ ] Deployed backend.
- [ ] Deployed frontend.
- [ ] Created internal Services.
- [ ] Verified DNS discovery.
- [ ] Tested frontend-to-backend communication.
- [ ] Tested backend-to-database communication.
- [ ] Exposed frontend through Ingress.
- [ ] Scaled frontend replicas.
- [ ] Inspected logs and events.


# Module 27 – Project Interview Questions and Answers

### Q1. Why did you use a Deployment for Nginx?

A Deployment manages stateless application replicas. It provides rolling updates, rollback capabilities and self-healing through ReplicaSets.

### Q2. Why did you use a ConfigMap in the Nginx project?

The ConfigMap separates application configuration from the container image. We can customize the welcome page without rebuilding the image.

### Q3. Why did you use a StatefulSet for MySQL?

MySQL needs stable identity and persistent storage. StatefulSet provides predictable Pod names and supports individual persistent volume claims for each Pod.

### Q4. Why does a StatefulSet need a headless Service?

A headless Service provides stable DNS identities for StatefulSet Pods. It is useful when applications need to identify individual instances.

### Q5. Does three replicas in a MySQL StatefulSet mean MySQL replication is configured?

No. Kubernetes creates three Pods and their associated storage, but MySQL replication must be configured separately using database-specific initialization, replication and failover logic.

### Q6. What happens to MySQL data when a StatefulSet Pod is recreated?

If the Pod uses its existing PVC and the volume is successfully reattached, its data remains available. The container filesystem itself is not the persistent storage.

### Q7. Why did you use a Service between WordPress and MySQL?

The Service provides a stable DNS name and endpoint for MySQL. WordPress can connect to `mysql-service` without depending on a particular MySQL Pod IP.

### Q8. Why should WordPress and MySQL be separate workloads?

They have different responsibilities, scaling requirements, resource needs and lifecycle management. Separating them also makes it easier to troubleshoot and update each component.

### Q9. Why is a database not normally scaled like a stateless Deployment?

Database instances maintain state and often need coordination for consistency and replication. Simply increasing replica count does not create a correctly functioning database cluster.

### Q10. What is the purpose of readiness probes?

Readiness probes determine whether a container should receive Service traffic. A failed readiness check removes the Pod from ready Service endpoints without necessarily restarting it.

### Q11. What is the difference between a Service and an Ingress?

A Service provides stable networking to a set of Pods. Ingress defines HTTP or HTTPS routing rules and requires an Ingress Controller to implement those rules.

### Q12. How would you troubleshoot WordPress failing to connect to MySQL?

Check MySQL Pod status, database logs, Service selectors, EndpointSlices, DNS resolution, credentials, database initialization and network policies.

### Q13. Why do we use resource requests and limits?

Requests help the scheduler place Pods based on available resources. Limits restrict container resource consumption, such as CPU usage and memory allocation.

### Q14. How would you update the Node.js application without downtime?

Build and publish a new image, update the Deployment image, and use a RollingUpdate strategy with appropriate readiness probes and enough healthy replicas. Actual zero downtime also depends on application behavior and traffic handling.

### Q15. How would you troubleshoot a Pod in Pending state?

Inspect `kubectl describe pod`, events, node resources, taints, affinity rules and PVC binding. The scheduling events usually provide the first useful explanation.

### Q16. How would you make the microservices application more secure?

Use least-privilege RBAC, non-root containers, restricted Pod security settings, Secrets management, Network Policies, image scanning, resource limits and TLS for external traffic.

### Q17. How would you monitor the microservices application?

Use Prometheus and Grafana for metrics, a log aggregation system for application and container logs, and Kubernetes events and health probes for operational troubleshooting.

### Q18. How would you make the MySQL database highly available?

Use a database architecture designed for replication and failover, with appropriate storage, backup, recovery and consistency mechanisms. A StatefulSet by itself does not provide database-level high availability.

### Q19. How would you deploy these projects using GitOps?

Store the Kubernetes manifests in Git, configure Argo CD to monitor the repository and let it synchronize the declared state with the Kubernetes cluster. Application images can be built by Jenkins or another CI system.

### Q20. What is the difference between application scaling and database scaling?

Application scaling often means adding more stateless replicas behind a Service. Database scaling requires considering data consistency, replication, partitioning, connection management and write coordination.