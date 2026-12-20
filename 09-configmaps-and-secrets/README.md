# 09 - Kubernetes ConfigMaps and Secrets

## Overview

Kubernetes ConfigMaps and Secrets are used to manage application configuration and sensitive information separately from application container images.

For example, consider a web application that connects to a database.

The application may require:

- Database hostname.
- Database port.
- Database username.
- Database password.
- Application environment.
- API keys.
- External service URLs.

Instead of hardcoding these values inside the Docker image, we can store configuration in Kubernetes ConfigMaps and Secrets.

### What we will learn

- What ConfigMaps are.
- What Secrets are.
- ConfigMap vs Secret.
- Creating ConfigMaps using kubectl and YAML.
- Injecting configuration through environment variables.
- Using `envFrom`.
- Mounting ConfigMaps as files.
- Creating Secrets using kubectl and YAML.
- Injecting Secrets into containers.
- Mounting Secrets as volumes.
- Base64 encoding vs encryption.
- Immutable ConfigMaps and Secrets.
- Updating configuration and restarting Pods.
- Secret security best practices.
- Practical troubleshooting.

---

## 1. Why do we need ConfigMaps and Secrets?

Imagine you have developed a Node.js application and created a Docker image.

Your application needs to connect to a database.

A poor approach would be to hardcode the configuration inside the application:

```javascript
const DB_HOST = "192.168.1.100";
const DB_USER = "admin";
const DB_PASSWORD = "mypassword";
const APP_ENV = "production";
```

This creates several problems:

- Configuration is tied to application code.
- Different environments need different images or code changes.
- Passwords may accidentally be committed to Git.
- Changing configuration becomes difficult.
- Sensitive information is harder to manage securely.

A better approach is to separate application configuration from the application image.

### Architecture

```text
                Kubernetes Cluster
                       |
                       |
                 Application Pod
                       |
             _____________________
            |                     |
            |                     |
        ConfigMap               Secret
            |                     |
       DB_HOST                 DB_USER
       DB_PORT                 DB_PASSWORD
       APP_ENV                 API_KEY
            |                     |
            |_____________________|
                       |
                       |
                Application
                       |
                       |
                  Database
```

The application receives configuration at runtime.

---

## 2. What is a ConfigMap?

A ConfigMap is a Kubernetes object used to store non-confidential configuration data as key-value pairs.

It is useful for storing:

- Application environment.
- Database hostname.
- Database port.
- Application URLs.
- Feature flags.
- Configuration files.
- Logging configuration.

### Example

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
data:
  APP_ENV: production
  DB_HOST: mysql.database.svc.cluster.local
  DB_PORT: "3306"
```

Here:
- `APP_ENV` stores the application environment.
- `DB_HOST` stores the database hostname.
- `DB_PORT` stores the database port.

### Important

ConfigMaps are not designed to store confidential information.

Anyone with sufficient permissions to read the ConfigMap can access its contents.

Do not store passwords, API tokens, private keys, or other credentials in ConfigMaps.

---

## 3. Creating ConfigMaps

There are two common approaches.

### Method 1: Using kubectl command

Create a ConfigMap:

```bash
kubectl create configmap app-config \
  --from-literal=APP_ENV=development \
  --from-literal=DB_HOST=mysql.database.svc.cluster.local \
  --from-literal=DB_PORT=3306 \
  -n config-lab
```

Verify:

```bash
kubectl get configmaps -n config-lab
```

Describe:

```bash
kubectl describe configmap app-config -n config-lab
```

View YAML:

```bash
kubectl get configmap app-config -n config-lab -o yaml
```

### Method 2: Using YAML manifest

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
  namespace: config-lab
data:
  APP_ENV: production
  DB_HOST: mysql.database.svc.cluster.local
  DB_PORT: "3306"
```

Apply:

```bash
kubectl apply -f manifests/configmap.yaml
```

### Creating ConfigMap from a file

Suppose you have an application configuration file:

`application.properties`

```properties
APP_ENV=production
DB_HOST=mysql.database.svc.cluster.local
DB_PORT=3306
LOG_LEVEL=info
```

Create a ConfigMap:

```bash
kubectl create configmap application-properties \
  --from-file=application.properties \
  -n config-lab
```

Inspect:

```bash
kubectl describe configmap application-properties -n config-lab
```

The filename becomes the key in the ConfigMap, and its contents become the value.

### Creating ConfigMap from a directory

```bash
kubectl create configmap application-config \
  --from-file=./config/ \
  -n config-lab
```

Kubernetes creates entries for eligible files in the directory.

---

## 4. Using ConfigMaps as Environment Variables

One common way to inject ConfigMap data into a container is through environment variables.

### Example YAML

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: config-env-pod
  namespace: config-lab
spec:
  containers:
    - name: nginx
      image: nginx:stable
      env:
        - name: APP_ENV
          valueFrom:
            configMapKeyRef:
              name: app-config
              key: APP_ENV
```

Here:
- `configMapKeyRef` references a specific ConfigMap key.
- The key's value is exposed as an environment variable.
- The environment variable name is `APP_ENV`.

### Apply

```bash
kubectl apply -f manifests/configmap-env-pod.yaml
```

Verify:

```bash
kubectl exec -n config-lab config-env-pod -- printenv APP_ENV
```

Expected output:

```text
production
```

### Using envFrom

Instead of defining every key separately, you can inject all eligible ConfigMap keys using `envFrom`.

```yaml
envFrom:
  - configMapRef:
      name: app-config
```

This makes each ConfigMap key available as an environment variable.

### Difference between env and envFrom

| env | envFrom |
|---|---|
| References individual keys | Imports multiple keys |
| Allows custom environment variable names | Uses ConfigMap keys as environment variable names |
| Useful for selected configuration | Useful when importing many values |

### Important

Environment variables are set when the container starts.

If a ConfigMap is updated, an already-running container does not automatically receive updated environment variable values.

You generally need to restart or recreate the Pod to load the updated values.

---

## 5. Mounting ConfigMaps as Volumes

ConfigMaps can also be mounted as files inside containers.

This is useful when applications expect configuration files rather than environment variables.

For example:

- Nginx configuration.
- Application properties.
- JSON configuration.
- YAML configuration.
- Logging configuration.

### Example ConfigMap

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: nginx-config
  namespace: config-lab
data:
  welcome.html: |
    <html>
      <body>
        <h1>Welcome from Kubernetes ConfigMap</h1>
      </body>
    </html>
```

### Pod YAML

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: config-volume-pod
  namespace: config-lab
spec:
  containers:
    - name: nginx
      image: nginx:stable
      volumeMounts:
        - name: config-volume
          mountPath: /usr/share/nginx/html
          readOnly: true

  volumes:
    - name: config-volume
      configMap:
        name: nginx-config
```

The ConfigMap key `welcome.html` becomes a file at:

```text
/usr/share/nginx/html/welcome.html
```

### Verify

```bash
kubectl exec -n config-lab config-volume-pod -- \
  cat /usr/share/nginx/html/welcome.html
```

Test using port-forward:

```bash
kubectl port-forward -n config-lab pod/config-volume-pod 8080:80
```

In another terminal:

```bash
curl http://localhost:8080/welcome.html
```

You should see the HTML content stored in the ConfigMap.

### Important: ConfigMap update behavior

When a ConfigMap mounted as a volume is updated, Kubernetes eventually updates the projected files.

However:
- The update is not instantaneous.
- Applications may need to reload the configuration themselves.
- A ConfigMap mounted using `subPath` does not receive automatic updates through the mounted file.

---

## 6. What is a Secret?

A Kubernetes Secret is an object designed to store sensitive information.

Examples:

- Database passwords.
- API tokens.
- Authentication credentials.
- TLS certificates.
- Private keys.
- Registry credentials.

### Example

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-secret
  namespace: config-lab
type: Opaque
stringData:
  DB_USERNAME: appuser
  DB_PASSWORD: example-password
```

Here:
- `kind: Secret` defines the resource.
- `type: Opaque` identifies a generic Secret.
- `stringData` allows us to provide plain-text values in the manifest.

Kubernetes converts `stringData` values into the Secret's stored `data` representation.

### Important security warning

Kubernetes Secrets are not automatically encrypted simply because they are called Secrets.

By default, Secret values are represented using Base64 encoding in the Kubernetes API.

Base64 is encoding, not encryption.

Anyone with sufficient permissions to retrieve a Secret can decode its values.

---

## 7. Creating Secrets

### Method 1: Using kubectl command

Create a Secret:

```bash
kubectl create secret generic db-secret \
  --from-literal=DB_USERNAME=appuser \
  --from-literal=DB_PASSWORD='example-password' \
  -n config-lab
```

Verify:

```bash
kubectl get secrets -n config-lab
```

Describe:

```bash
kubectl describe secret db-secret -n config-lab
```

View YAML:

```bash
kubectl get secret db-secret -n config-lab -o yaml
```

You will see encoded values under `data`.

### Decode a Secret value

```bash
kubectl get secret db-secret \
  -n config-lab \
  -o jsonpath='{.data.DB_PASSWORD}' | base64 --decode
```

This prints the actual value.

**Security warning:** Avoid printing production credentials in terminal recordings, shared logs, screenshots, or CI/CD output.

### Method 2: Using YAML with stringData

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-secret
  namespace: config-lab
type: Opaque
stringData:
  DB_USERNAME: appuser
  DB_PASSWORD: example-password
```

Apply:

```bash
kubectl apply -f manifests/secret.yaml
```

`stringData` is convenient for authoring manifests, but do not commit real credentials in a Git repository.

### Method 3: Using Base64 encoded values

You can manually encode values:

```bash
echo -n 'appuser' | base64
echo -n 'example-password' | base64
```

Then create a Secret using `data`:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-secret
  namespace: config-lab
type: Opaque
data:
  DB_USERNAME: YXBwdXNlcg==
  DB_PASSWORD: ZXhhbXBsZS1wYXNzd29yZA==
```

Remember: encoding does not provide confidentiality.

---

## 8. Using Secrets as Environment Variables

Secrets can be injected into containers as environment variables.

### Example YAML

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-env-pod
  namespace: config-lab
spec:
  containers:
    - name: nginx
      image: nginx:stable
      env:
        - name: DB_USERNAME
          valueFrom:
            secretKeyRef:
              name: db-secret
              key: DB_USERNAME

        - name: DB_PASSWORD
          valueFrom:
            secretKeyRef:
              name: db-secret
              key: DB_PASSWORD
```

### Apply

```bash
kubectl apply -f manifests/secret-env-pod.yaml
```

Verify the username:

```bash
kubectl exec -n config-lab secret-env-pod -- printenv DB_USERNAME
```

Avoid printing the password during practical demonstrations.

### Using envFrom with Secrets

You can import multiple Secret keys:

```yaml
envFrom:
  - secretRef:
      name: db-secret
```

Every eligible Secret key becomes an environment variable.

### Important

Secret values injected as environment variables are read when the container starts.

If the Secret changes, existing environment variable values do not automatically change.

Restart the workload to load the new values.

---

## 9. Mounting Secrets as Volumes

Secrets can also be mounted as files.

This is useful when applications expect credentials, certificates, or private keys as files.

### Example Secret

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: app-credentials
  namespace: config-lab
type: Opaque
stringData:
  username: appuser
  password: example-password
```

### Pod YAML

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-volume-pod
  namespace: config-lab
spec:
  containers:
    - name: nginx
      image: nginx:stable
      volumeMounts:
        - name: secret-volume
          mountPath: /etc/app-secrets
          readOnly: true

  volumes:
    - name: secret-volume
      secret:
        secretName: app-credentials
```

The files will be available at:

```text
/etc/app-secrets/username
/etc/app-secrets/password
```

Verify only the username:

```bash
kubectl exec -n config-lab secret-volume-pod -- \
  cat /etc/app-secrets/username
```

Do not display real passwords in terminal output.

### Secret volume update behavior

Kubernetes eventually updates projected Secret volume data after a Secret is changed.

However:
- Applications may need to reload the files.
- Updates are not instantaneous.
- A Secret mounted using `subPath` does not receive automatic updates through that mount.

---

## 10. ConfigMap vs Secret

| Feature | ConfigMap | Secret |
|---|---|---|
| Purpose | Non-sensitive configuration | Sensitive information |
| Typical data | URLs, environment, ports | Passwords, tokens, certificates |
| Data representation | Plain text | Base64 encoded by default in API representation |
| Environment variables | Supported | Supported |
| Volume mounts | Supported | Supported |
| Size limit | 1 MiB | 1 MiB |
| Encryption by default | No | No, unless encryption at rest is configured |
| Access control | RBAC | RBAC |

### Important security distinction

Secrets are not automatically secure just because Kubernetes stores them as Secret objects.

For production, use:
- Encryption at rest for Secrets in etcd.
- Restrictive RBAC permissions.
- TLS for Kubernetes API communication.
- External secret managers where appropriate.
- Secret rotation.
- Audit logging.
- Avoid committing credentials to Git.

---

## 11. Using ConfigMap and Secret Together

A real application usually needs both non-sensitive configuration and sensitive credentials.

For example, a backend application may require:

From ConfigMap:
- APP_ENV.
- DB_HOST.
- DB_PORT.
- LOG_LEVEL.

From Secret:
- DB_USERNAME.
- DB_PASSWORD.
- API_TOKEN.

### Example architecture

```text
             Kubernetes Cluster
                     |
                Backend Pod
                     |
             _________________
            |                 |
         ConfigMap          Secret
            |                 |
         DB_HOST          DB_USERNAME
         DB_PORT          DB_PASSWORD
         APP_ENV          API_TOKEN
            |                 |
            |_________________|
                     |
               Backend App
                     |
                     |
                 Database
```

### Example Pod configuration

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: combined-config-pod
  namespace: config-lab
spec:
  containers:
    - name: nginx
      image: nginx:stable

      envFrom:
        - configMapRef:
            name: app-config

        - secretRef:
            name: db-secret
```

The container receives both ConfigMap and Secret entries as environment variables.

If both sources define the same environment variable name, avoid relying on the collision behavior. Use distinct keys or explicit `env` entries.

---

## 12. Immutable ConfigMaps and Secrets

Kubernetes supports immutable ConfigMaps and Secrets.

An immutable object cannot have its data updated after creation.

Example:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: immutable-config
  namespace: config-lab
immutable: true
data:
  APP_ENV: production
```

### Why use immutable configuration?

- Prevents accidental changes.
- Reduces unnecessary update watches.
- Useful for versioned application configuration.
- Encourages controlled replacement instead of modifying live configuration.

### What happens if you need to change the data?

You must create a replacement ConfigMap or Secret, often with a new name.

For example:

```text
app-config-v1
app-config-v2
app-config-v3
```

Update the workload to reference the new object and roll out the application.

---

## 13. Updating ConfigMaps and Secrets

Suppose you have an existing ConfigMap:

```yaml
data:
  APP_ENV: development
```

You update it to:

```yaml
data:
  APP_ENV: production
```

Apply the updated file:

```bash
kubectl apply -f manifests/configmap.yaml
```

### What happens next?

| Configuration method | Update behavior |
|---|---|
| Environment variable | Existing container does not receive updated value |
| ConfigMap volume | Projected files eventually update |
| Secret volume | Projected files eventually update |
| Volume mounted using subPath | Does not receive automatic projected updates |

For environment-variable-based configuration, restart the workload.

For a Deployment:

```bash
kubectl rollout restart deployment nginx-deployment -n config-lab
```

Check rollout:

```bash
kubectl rollout status deployment nginx-deployment -n config-lab
```

### Production recommendation

For important configuration changes, use versioned ConfigMaps and Secrets or a controlled rollout mechanism.

This makes configuration changes easier to track and roll back.

---

## 14. Kubernetes Secret Types

Kubernetes supports different Secret types.

| Secret Type | Purpose |
|---|---|
| Opaque | Generic user-defined credentials or values |
| kubernetes.io/tls | TLS certificate and private key |
| kubernetes.io/dockerconfigjson | Docker registry credentials |
| kubernetes.io/basic-auth | Basic authentication credentials |
| kubernetes.io/ssh-auth | SSH authentication credentials |
| service-account-token | ServiceAccount token data; legacy/manual use case |

### TLS Secret example

Create a TLS Secret:

```bash
kubectl create secret tls app-tls \
  --cert=server.crt \
  --key=server.key \
  -n config-lab
```

Verify:

```bash
kubectl describe secret app-tls -n config-lab
```

### Docker registry Secret

```bash
kubectl create secret docker-registry regcred \
  --docker-server=<registry-server> \
  --docker-username=<username> \
  --docker-password=<password> \
  --docker-email=<email> \
  -n config-lab
```

Use it in a Pod:

```yaml
spec:
  imagePullSecrets:
    - name: regcred
```

Do not put actual registry passwords directly into shell history or shared CI logs.

---

## 15. Security Best Practices

Secrets need careful handling in production.

### 1. Enable encryption at rest

Kubernetes Secret objects are not encrypted at rest by default in every cluster configuration.

Configure encryption at rest for the Kubernetes API datastore, especially etcd.

### 2. Use RBAC

Restrict who can read Secrets.

Example:

```bash
kubectl auth can-i get secrets -n config-lab
```

This checks the permissions of the current user.

### 3. Avoid storing credentials in Git

Do not commit real passwords or API tokens in:
- GitHub repositories.
- Dockerfiles.
- Application source code.
- Plain YAML manifests.
- CI/CD logs.

### 4. Use an external Secret manager

For production workloads, consider integrations with:
- AWS Secrets Manager.
- AWS Systems Manager Parameter Store.
- HashiCorp Vault.
- External Secrets Operator.
- Secrets Store CSI Driver.

### 5. Rotate credentials

Passwords and API keys should be rotated according to the organization's security policy.

### 6. Restrict access to etcd

Anyone with unrestricted access to etcd can potentially access stored Kubernetes Secret data.

Protect the datastore and its backups.

### 7. Avoid exposing Secret values

Do not run commands that print production Secret values into:
- Terminal recordings.
- Shared screenshots.
- Build logs.
- Chat messages.
- Public repositories.

---

## 16. Troubleshooting ConfigMaps and Secrets

### Problem 1: ConfigMap not found

Error:

```text
configmaps "app-config" not found
```

Check:

```bash
kubectl get configmaps -n config-lab
```

Ensure the ConfigMap exists in the same Namespace as the Pod.

### Problem 2: Secret not found

Check:

```bash
kubectl get secrets -n config-lab
```

Ensure the Secret name and Namespace are correct.

### Problem 3: CreateContainerConfigError

Possible reasons:
- ConfigMap does not exist.
- Secret does not exist.
- Referenced key is missing.
- Invalid volume reference.

Check:

```bash
kubectl describe pod <pod-name> -n config-lab
```

### Problem 4: Environment variable is missing

Check:

```bash
kubectl describe pod <pod-name> -n config-lab
```

Verify the ConfigMap or Secret key and the `env` or `envFrom` configuration.

### Problem 5: Updated configuration not visible

For environment variables, restart the Pod or workload.

For mounted files, check the projected volume and allow time for propagation.

If using `subPath`, remember that the mounted file does not automatically receive projected updates.

### Useful troubleshooting commands

```bash
# List ConfigMaps
kubectl get configmaps -n config-lab

# List Secrets
kubectl get secrets -n config-lab

# Describe ConfigMap
kubectl describe configmap app-config -n config-lab

# Describe Secret metadata
kubectl describe secret db-secret -n config-lab

# Inspect Pod
kubectl describe pod <pod-name> -n config-lab

# Check Pod logs
kubectl logs <pod-name> -n config-lab

# Inspect ConfigMap
kubectl get configmap app-config -n config-lab -o yaml

# Check current user's permissions
kubectl auth can-i get secrets -n config-lab
```

---

## 17. Hands-on Practical Lab

### Scenario

You are deploying a backend application in Kubernetes.

The application requires:
- Application environment.
- Database hostname.
- Database port.
- Database username.
- Database password.

Your task is to configure the application without hardcoding configuration inside its image.

### Tasks

1. Create a Namespace called `config-lab`.
2. Create a ConfigMap with application configuration.
3. Create a Secret with dummy database credentials.
4. Deploy a Pod that consumes ConfigMap values as environment variables.
5. Deploy another Pod that consumes Secret values.
6. Mount a ConfigMap as a file.
7. Mount a Secret as a file.
8. Create a Pod using both ConfigMap and Secret.
9. Update the ConfigMap and observe how the Pod receives the change.
10. Update the Secret and understand the volume and environment-variable behavior.
11. Create an immutable ConfigMap.
12. Verify access permissions using `kubectl auth can-i`.
13. Clean up all test resources.

### Expected architecture

```text
                Kubernetes Cluster
                        |
                   config-lab
                        |
                Application Pod
                        |
              ___________________
             |                   |
             |                   |
          ConfigMap            Secret
             |                   |
         APP_ENV               DB_USER
         DB_HOST               DB_PASSWORD
         DB_PORT               API_TOKEN
             |                   |
             |___________________|
                        |
                 Application
                        |
                    Database
```

---

## 18. Interview Questions with Answers

### Q1. What is a ConfigMap in Kubernetes?

**Answer:**

A ConfigMap is a Kubernetes object used to store non-sensitive application configuration as key-value pairs.

It allows us to separate application configuration from container images.

For example, database hostnames, application environment variables, and logging configuration can be stored in ConfigMaps.

### Q2. What is a Secret in Kubernetes?

**Answer:**

A Secret is a Kubernetes object designed to store sensitive information such as passwords, API tokens, TLS certificates, and authentication credentials.

Secrets can be consumed by Pods through environment variables or mounted volumes.

### Q3. What is the difference between ConfigMap and Secret?

**Answer:**

ConfigMaps store non-sensitive configuration, while Secrets are intended for sensitive information.

Both support environment variables and volume mounts.

However, Secret values are represented using Base64 encoding by default, and they require appropriate security controls such as encryption at rest and RBAC.

### Q4. Are Kubernetes Secrets encrypted by default?

**Answer:**

No. Kubernetes Secret data is Base64 encoded by default, not automatically encrypted at rest.

Encryption at rest must be configured for the Kubernetes datastore, such as etcd, if required.

### Q5. What is Base64 encoding?

**Answer:**

Base64 is a method of converting binary or text data into an ASCII representation.

It is an encoding mechanism, not encryption.

Anyone can decode Base64 data without a password or secret key.

### Q6. How do you create a ConfigMap using kubectl?

**Answer:**

We can create a ConfigMap using `kubectl create configmap`.

Example:

```bash
kubectl create configmap app-config \
  --from-literal=APP_ENV=production
```

We can also create ConfigMaps from files, directories, or YAML manifests.

### Q7. How do you create a Secret using kubectl?

**Answer:**

We can use `kubectl create secret generic`.

Example:

```bash
kubectl create secret generic db-secret \
  --from-literal=DB_PASSWORD='example-password'
```

For production, avoid exposing actual credentials through shell history or command logs.

### Q8. How can you inject a ConfigMap into a Pod?

**Answer:**

There are two common methods:

1. Environment variables using `env` or `envFrom`.
2. Volume mounts using `volumes` and `volumeMounts`.

The choice depends on how the application reads its configuration.

### Q9. How can you inject a Secret into a Pod?

**Answer:**

Secrets can be injected using `secretKeyRef`, `envFrom.secretRef`, or Secret volumes.

For sensitive file-based credentials, mounting a Secret as a volume is often useful.

### Q10. What is envFrom?

**Answer:**

`envFrom` imports all eligible keys from a ConfigMap or Secret as environment variables.

It is useful when an application needs multiple configuration values from the same object.

### Q11. What is the difference between env and envFrom?

**Answer:**

`env` allows us to specify individual environment variables and reference specific keys.

`envFrom` imports multiple keys from a ConfigMap or Secret at once.

Use `env` when you need selected values or custom variable names, and `envFrom` when importing a complete set of configuration values.

### Q12. Can ConfigMaps store configuration files?

**Answer:**

Yes. ConfigMaps can store complete configuration file contents.

For example, we can store an Nginx configuration file or application properties file and mount it into a container as a volume.

### Q13. What happens when you update a ConfigMap?

**Answer:**

The behavior depends on how the ConfigMap is consumed.

- Environment variables do not automatically update in running containers.
- Normal ConfigMap volume projections eventually update.
- ConfigMaps mounted through `subPath` do not receive automatic projected updates.

The application may also need to reload its configuration.

### Q14. What happens when you update a Secret?

**Answer:**

The behavior is similar to ConfigMaps.

Secret volumes eventually receive updated projected data, but environment variables do not automatically change in existing containers.

Applications may need to reload the files or restart the workload.

### Q15. What is the difference between stringData and data in a Secret?

**Answer:**

`data` expects Base64-encoded values.

`stringData` allows us to provide plain-text values in the manifest, and Kubernetes converts them into the Secret's stored data representation.

`stringData` is convenient for authoring but should not be used to commit real credentials to Git.

### Q16. What is an immutable ConfigMap?

**Answer:**

An immutable ConfigMap is a ConfigMap whose data cannot be modified after creation.

If the configuration needs to change, we create a new ConfigMap and update the workload to reference it.

This helps prevent accidental configuration changes.

### Q17. What is the size limit of ConfigMaps and Secrets?

**Answer:**

The maximum size of a ConfigMap or Secret object is 1 MiB.

For larger configuration or binary data, use an appropriate external storage or configuration-management approach.

### Q18. What is an Opaque Secret?

**Answer:**

Opaque is the default generic Secret type.

It is used for user-defined key-value data such as application passwords, database credentials, and API tokens.

### Q19. How do you create a TLS Secret?

**Answer:**

Use:

```bash
kubectl create secret tls app-tls \
  --cert=server.crt \
  --key=server.key
```

Kubernetes creates a Secret of type `kubernetes.io/tls`.

It stores the certificate and private key under the expected keys.

### Q20. How do you use a Docker registry Secret?

**Answer:**

Create a Docker registry Secret and reference it through `imagePullSecrets` in the Pod specification.

Example:

```yaml
spec:
  imagePullSecrets:
    - name: regcred
```

This allows Kubernetes to authenticate to a private container registry when pulling images.

### Q21. How do you troubleshoot a Pod that cannot find a ConfigMap?

**Answer:**

I would check:

1. Whether the ConfigMap exists.
2. Whether it is in the same Namespace as the Pod.
3. Whether the ConfigMap name is correct.
4. Whether the referenced key exists.
5. The Pod events.

Commands:

```bash
kubectl get configmaps -n config-lab
kubectl describe pod <pod-name> -n config-lab
```

### Q22. How do you check whether a user can access Secrets?

**Answer:**

Use:

```bash
kubectl auth can-i get secrets -n config-lab
```

This checks whether the current identity has permission to retrieve Secrets in that Namespace.

### Q23. How do you secure Kubernetes Secrets in production?

**Answer:**

I would implement:

- Encryption at rest for Secrets in etcd.
- Restrictive RBAC permissions.
- TLS for API communication.
- Restricted access to etcd and backups.
- Secret rotation.
- Audit logging.
- External Secret management where appropriate.

I would also avoid committing credentials into Git repositories.

### Q24. What is the difference between a Kubernetes Secret and AWS Secrets Manager?

**Answer:**

Kubernetes Secrets are native Kubernetes API objects used to provide sensitive configuration to workloads.

AWS Secrets Manager is a managed AWS service for storing, retrieving, rotating, and controlling access to application secrets.

In an AWS-hosted Kubernetes environment, an external integration can allow workloads to retrieve secrets from AWS Secrets Manager instead of managing all credentials directly as Kubernetes Secret manifests.

### Q25. Can we mount a ConfigMap and Secret into the same Pod?

**Answer:**

Yes. A Pod can reference multiple ConfigMaps and Secrets.

For example, a backend application can receive database host and port from a ConfigMap and database credentials from a Secret.

### Q26. Does a ConfigMap update automatically restart a Pod?

**Answer:**

No. Updating a ConfigMap does not automatically restart Pods.

Mounted ConfigMap files eventually update, but environment variables remain unchanged in running containers.

For environment-variable-based configuration, we can restart a Deployment using:

```bash
kubectl rollout restart deployment <deployment-name>
```

### Q27. What is the difference between mounting a Secret as a volume and using it as an environment variable?

**Answer:**

When mounted as a volume, Secret values appear as files inside the container. Normal projected Secret volumes can receive updates eventually.

When used as environment variables, values are set when the container starts and do not automatically update when the Secret changes.

File-based credentials are often useful when applications support reloading credentials without restarting.

### Q28. Why should we avoid storing passwords in ConfigMaps?

**Answer:**

ConfigMaps are intended for non-sensitive configuration and do not provide the intended Secret management semantics.

Passwords stored in ConfigMaps may be exposed to users who can read those objects.

Sensitive credentials should be stored in Secrets or an appropriate external secret manager, with access controls and encryption configured.

### Q29. What happens if a referenced Secret does not exist?

**Answer:**

If a container references a missing Secret through a required environment variable or volume, the container may fail to start.

The Pod can show `CreateContainerConfigError` or remain in a container creation state while the dependency is unavailable.

We should inspect the Pod events and verify the Secret name and Namespace.

### Q30. How would you manage environment-specific configuration for Dev, Staging, and Production?

**Answer:**

I would maintain separate ConfigMaps and Secrets for each environment.

For example:

```text
dev:
  app-config
  db-secret

staging:
  app-config
  db-secret

production:
  app-config
  db-secret
```

Each environment would use its own Namespace and appropriately restricted RBAC permissions.

For production credentials, I would prefer an external secret manager and controlled synchronization into Kubernetes where appropriate.

---

## 19. Important Commands Cheat Sheet

```bash
# Create ConfigMap
kubectl create configmap app-config \
  --from-literal=APP_ENV=production

# List ConfigMaps
kubectl get configmaps -n config-lab

# Describe ConfigMap
kubectl describe configmap app-config -n config-lab

# Create ConfigMap from file
kubectl create configmap app-config \
  --from-file=application.properties

# Create Secret
kubectl create secret generic db-secret \
  --from-literal=DB_PASSWORD='example-password'

# List Secrets
kubectl get secrets -n config-lab

# Describe Secret
kubectl describe secret db-secret -n config-lab

# Inspect Secret YAML (avoid sharing the output)
kubectl get secret db-secret -n config-lab -o yaml

# Decode a Secret value (demonstration only)
kubectl get secret db-secret \
  -n config-lab \
  -o jsonpath='{.data.DB_PASSWORD}' | base64 --decode

# Check Pod configuration
kubectl describe pod <pod-name> -n config-lab

# Restart Deployment
kubectl rollout restart deployment <deployment-name> -n config-lab

# Check rollout status
kubectl rollout status deployment <deployment-name> -n config-lab

# Check current user's Secret permissions
kubectl auth can-i get secrets -n config-lab

# Delete ConfigMap
kubectl delete configmap app-config -n config-lab

# Delete Secret
kubectl delete secret db-secret -n config-lab
```

---

## Key Takeaways

- ConfigMaps store non-sensitive configuration.
- Secrets are intended for passwords, API tokens, certificates, and other sensitive data.
- ConfigMaps and Secrets can be consumed through environment variables or volume mounts.
- Base64 encoding is not encryption.
- Secret encryption at rest and restrictive RBAC are important for production.
- Environment variables do not automatically update in running containers.
- Normal ConfigMap and Secret volume projections eventually update.
- `subPath` mounts do not receive automatic projected updates.
- Immutable configuration objects cannot have their data changed.
- External secret managers are useful for production credential management.