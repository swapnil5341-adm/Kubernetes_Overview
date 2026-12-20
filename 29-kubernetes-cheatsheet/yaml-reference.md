# Kubernetes YAML Reference Cheatsheet

## 1. Standard Kubernetes YAML Structure

Most Kubernetes resources follow this structure:

```yaml
apiVersion: <api-version>
kind: <resource-kind>

metadata:
  name: <resource-name>
  namespace: <namespace>
  labels:
    app: <application-name>

spec:
  # Desired configuration
```

Remember:

| Field | Purpose |
|---|---|
| apiVersion | Kubernetes API version |
| kind | Resource type |
| metadata | Resource identification and metadata |
| spec | Desired configuration |
| status | Observed state, generally maintained by Kubernetes |

## 2. Pod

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

## 3. Deployment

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

          ports:
            - containerPort: 80
```

Important: Deployment selector must match the Pod template labels.

## 4. Service

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-service

spec:
  type: ClusterIP

  selector:
    app: nginx

  ports:
    - port: 80
      targetPort: 80
      protocol: TCP
```

## 5. NodePort Service

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-nodeport

spec:
  type: NodePort

  selector:
    app: nginx

  ports:
    - port: 80
      targetPort: 80
      nodePort: 30080
```

## 6. ConfigMap

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config

data:
  APP_ENV: production
  APP_PORT: "8080"
```

## 7. Secret

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: app-secret

type: Opaque

stringData:
  username: appuser
  password: replace-with-secret
```

Do not commit real credentials to Git.

## 8. PersistentVolumeClaim

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: app-pvc

spec:
  accessModes:
    - ReadWriteOnce

  resources:
    requests:
      storage: 5Gi

  storageClassName: standard
```

Replace `standard` with an actual StorageClass available in your cluster.

## 9. StatefulSet

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql

spec:
  serviceName: mysql-headless
  replicas: 1

  selector:
    matchLabels:
      app: mysql

  template:
    metadata:
      labels:
        app: mysql

    spec:
      containers:
        - name: mysql
          image: mysql:8.0
          ports:
            - containerPort: 3306

  volumeClaimTemplates:
    - metadata:
        name: mysql-data
      spec:
        accessModes:
          - ReadWriteOnce
        resources:
          requests:
            storage: 5Gi
```

## 10. DaemonSet

```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: node-agent

spec:
  selector:
    matchLabels:
      app: node-agent

  template:
    metadata:
      labels:
        app: node-agent

    spec:
      containers:
        - name: agent
          image: busybox:stable
          command:
            - sh
            - -c
            - "sleep 3600"
```

## 11. Job

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: backup-job

spec:
  template:
    spec:
      restartPolicy: Never

      containers:
        - name: backup
          image: busybox:stable
          command:
            - sh
            - -c
            - "echo Backup completed"
```

## 12. CronJob

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: daily-job

spec:
  schedule: "0 2 * * *"

  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure

          containers:
            - name: task
              image: busybox:stable
              command:
                - sh
                - -c
                - "echo Running scheduled task"
```

## 13. Ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: app-ingress

spec:
  ingressClassName: nginx

  rules:
    - host: app.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-service
                port:
                  number: 80
```

Requires a compatible Ingress Controller.

## 14. HorizontalPodAutoscaler

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: nginx-hpa

spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: nginx-deployment

  minReplicas: 2
  maxReplicas: 10

  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 70
```

CPU utilization scaling requires appropriate CPU requests and an available metrics pipeline.

## 15. NetworkPolicy

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-backend

spec:
  podSelector:
    matchLabels:
      app: backend

  policyTypes:
    - Ingress

  ingress:
    - from:
        - podSelector:
            matchLabels:
              app: frontend
      ports:
        - protocol: TCP
          port: 8080
```

The CNI implementation must support NetworkPolicy enforcement.

## 16. Role and RoleBinding

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: development

rules:
  - apiGroups: [""]
    resources: ["pods"]
    verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: pod-reader-binding
  namespace: development

subjects:
  - kind: ServiceAccount
    name: developer
    namespace: development

roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

## 17. Security Context

```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 10001
  allowPrivilegeEscalation: false
  capabilities:
    drop:
      - ALL
```

## 18. Resource Requests and Limits

```yaml
resources:
  requests:
    cpu: "250m"
    memory: "256Mi"

  limits:
    cpu: "500m"
    memory: "512Mi"
```

## 19. Health Probes

```yaml
startupProbe:
  httpGet:
    path: /health
    port: 8080
  failureThreshold: 30
  periodSeconds: 10

readinessProbe:
  httpGet:
    path: /ready
    port: 8080
  periodSeconds: 5

livenessProbe:
  httpGet:
    path: /health
    port: 8080
  periodSeconds: 10
```

## 20. Useful YAML Generation and Validation

```bash
# Generate Pod YAML
kubectl run nginx \
  --image=nginx:stable \
  --dry-run=client -o yaml

# Generate Deployment YAML
kubectl create deployment nginx \
  --image=nginx:stable \
  --dry-run=client -o yaml

# Inspect resource schema
kubectl explain pod.spec
kubectl explain deployment.spec
kubectl explain service.spec

# Validate against server
kubectl apply --dry-run=server -f deployment.yaml

# Compare changes
kubectl diff -f deployment.yaml
```

## Important YAML Tips

- Use spaces, not tabs.
- Keep indentation consistent.
- Quote values when their interpretation could be ambiguous.
- Use matching labels and selectors.
- Confirm API versions using `kubectl api-resources`.
- Validate manifests before applying.
- Never store real production passwords in public repositories.