# Module 18: Kubernetes RBAC and Security

## 1. Introduction

Kubernetes security is about protecting the cluster, its workloads, its APIs, and the data stored inside it.

A Kubernetes cluster can contain:

- Applications and microservices.
- Database credentials and API keys.
- Internal service configurations.
- Production workloads.
- Administrative resources.
- Sensitive infrastructure information.

If every developer or application has unrestricted access to the cluster, a compromised account or application could affect the entire environment.

Kubernetes provides several security mechanisms to reduce this risk.

The most important areas are:

1. Authentication – Who are you?
2. Authorization – What are you allowed to do?
3. Admission control – Is this requested operation permitted by cluster policy?
4. Workload security – How safely are containers running?
5. Secrets management – How are sensitive values stored and accessed?
6. Network security – Which workloads can communicate? (covered in Module 19)

This module focuses on RBAC and workload security.

## 2. Kubernetes Security Architecture

A simplified Kubernetes API request flow:

```text
              User / Application
                      |
                      v
                Kubernetes API
                      |
                      v
               Authentication
                      |
             Who is making request?
                      |
                      v
               Authorization
                      |
             Is access permitted?
                      |
                      v
              Admission Control
                      |
           Does request satisfy policy?
                      |
                      v
               API Validation
                      |
                      v
             Persist object in etcd
```

The stages have different responsibilities:

| Stage | Responsibility |
|---|---|
| Authentication | Identifies the requester |
| Authorization | Checks whether the requester can perform the requested operation |
| Admission control | Validates or modifies an API request according to configured policies |
| API validation | Checks the object against API requirements |
| Persistence | Stores accepted objects in etcd |

A request can fail at any of these stages.

For example:

- Authentication failure: Invalid or expired credentials.
- Authorization failure: User does not have permission to delete Pods.
- Admission rejection: Pod violates a security policy.
- Validation failure: Invalid Kubernetes YAML or API field.

## 3. Authentication vs Authorization

These two concepts are fundamental to Kubernetes security.

### Authentication

Authentication verifies the identity of the requester.

It answers:

**Who are you?**

Kubernetes supports several authentication mechanisms, including:

- Client certificates.
- Bearer tokens.
- OpenID Connect (OIDC).
- ServiceAccount tokens.
- Authentication webhooks.
- Other configured authentication integrations.

Kubernetes does not provide a built-in traditional user database through which administrators create ordinary human user accounts using a `kubectl create user` command.

Human identities are commonly integrated through an external identity provider, such as an OIDC provider.

### Authorization

Authorization determines whether an authenticated identity can perform a particular action.

It answers:

**What are you allowed to do?**

Kubernetes supports authorization modes such as:

- Node
- RBAC
- Webhook
- ABAC (legacy/configuration-dependent)

RBAC is widely used in Kubernetes environments.

### Example

Imagine a developer named Alex authenticates successfully using the organization's identity provider.

Authentication confirms Alex's identity.

However, Alex may only be allowed to:

- View Pods.
- View Deployments.
- Read logs.

Alex may not be allowed to:

- Delete Deployments.
- Modify Secrets.
- Create ClusterRoles.
- Access resources in another namespace.

These restrictions are enforced through authorization.

## 4. What is RBAC?

RBAC stands for **Role-Based Access Control**.

It controls access to Kubernetes resources based on roles and permissions.

Instead of granting permissions individually to every user, we define roles and bind those roles to users, groups or ServiceAccounts.

Kubernetes RBAC uses four primary resources:

1. Role
2. RoleBinding
3. ClusterRole
4. ClusterRoleBinding

### RBAC architecture

```text
                  RBAC
                   |
         +---------+---------+
         |                   |
        Role             ClusterRole
         |                   |
         v                   v
   RoleBinding       ClusterRoleBinding
         |                   |
         v                   v
  Namespace access     Cluster-wide access
```

A Role defines permissions within one namespace.

A ClusterRole defines permissions that can apply at cluster scope or be reused through a RoleBinding in a namespace.

A RoleBinding grants permissions in a namespace.

A ClusterRoleBinding grants permissions at cluster scope.

## 5. Kubernetes Role

A Role defines what actions can be performed on resources within a particular namespace.

Example:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: production
rules:
  - apiGroups: [""]
    resources:
      - pods
    verbs:
      - get
      - list
      - watch
```

Explanation:

| Field | Meaning |
|---|---|
| `apiGroups` | API group containing the resource |
| `resources` | Kubernetes resources being accessed |
| `verbs` | Permitted operations |
| `metadata.namespace` | Namespace in which the Role exists |

The empty API group `""` represents the core Kubernetes API group.

### Common RBAC verbs

| Verb | Meaning |
|---|---|
| get | Retrieve a specific resource |
| list | List resources |
| watch | Watch for resource changes |
| create | Create a resource |
| update | Replace/update a resource |
| patch | Apply a partial update |
| delete | Delete a resource |
| deletecollection | Delete multiple resources |

Example: Allow read access to Pods and Services:

```yaml
rules:
  - apiGroups: [""]
    resources:
      - pods
      - services
    verbs:
      - get
      - list
      - watch
```

Example: Allow Deployment management:

```yaml
rules:
  - apiGroups:
      - apps
    resources:
      - deployments
    verbs:
      - get
      - list
      - watch
      - create
      - update
      - patch
      - delete
```

Remember that Deployments belong to the `apps` API group, not the core API group.

## 6. Kubernetes RoleBinding

A Role defines permissions, but it does not grant those permissions to anyone by itself.

A RoleBinding connects a Role or ClusterRole to a subject.

Subjects can be:

- User
- Group
- ServiceAccount

Example:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: pod-reader-binding
  namespace: production
subjects:
  - kind: User
    name: alex
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

This grants the user `alex` the permissions defined by the `pod-reader` Role in the `production` namespace.

### Important points

- RoleBinding is namespace-scoped.
- A RoleBinding can grant permissions to a User, Group or ServiceAccount.
- A RoleBinding can reference a Role in the same namespace.
- A RoleBinding can also reference a ClusterRole, but the granted permissions remain limited to that RoleBinding's namespace.

## 7. Kubernetes ClusterRole

ClusterRole defines permissions that can be used at cluster scope or reused in namespace-scoped bindings.

Example:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: node-reader
rules:
  - apiGroups: [""]
    resources:
      - nodes
    verbs:
      - get
      - list
      - watch
```

Nodes are cluster-scoped resources, so a normal Role cannot grant cluster-wide access to them.

### ClusterRole use cases

- Read nodes across the cluster.
- Read cluster-scoped resources.
- Define reusable permissions for multiple namespaces.
- Define permissions for controllers and operators.

A ClusterRole can also include namespaced resources such as Pods.

If it is referenced by a RoleBinding, those permissions apply only within that RoleBinding's namespace.

## 8. Kubernetes ClusterRoleBinding

ClusterRoleBinding connects a ClusterRole to subjects at cluster scope.

Example:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: node-reader-binding
subjects:
  - kind: ServiceAccount
    name: app-reader
    namespace: security-lab
roleRef:
  kind: ClusterRole
  name: node-reader
  apiGroup: rbac.authorization.k8s.io
```

This grants the ServiceAccount `app-reader` permission to read Nodes across the cluster.

### RoleBinding vs ClusterRoleBinding

| Feature | RoleBinding | ClusterRoleBinding |
|---|---|---|
| Scope | One namespace | Cluster-wide |
| Can reference Role | Yes | No |
| Can reference ClusterRole | Yes | Yes |
| Can bind User | Yes | Yes |
| Can bind Group | Yes | Yes |
| Can bind ServiceAccount | Yes | Yes |
| Grants node access | No cluster-wide node access | Yes, if ClusterRole allows it |

**Important interview point:** A ClusterRoleBinding is not simply a RoleBinding with a different name. Its permissions apply at cluster scope.

## 9. ServiceAccounts

A ServiceAccount provides an identity for applications and workloads running inside Kubernetes.

For example, a Pod might need permission to read ConfigMaps from the Kubernetes API.

Instead of using an administrator's credentials, assign a dedicated ServiceAccount to the Pod.

### Create ServiceAccount

```bash
kubectl create serviceaccount app-reader -n security-lab
```

Verify:

```bash
kubectl get serviceaccounts -n security-lab
```

### Assign ServiceAccount to a Pod

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: application-pod
  namespace: security-lab
spec:
  serviceAccountName: app-reader
  containers:
    - name: nginx
      image: nginx:stable
```

### Default ServiceAccount

If you do not specify `serviceAccountName`, Kubernetes assigns the namespace's `default` ServiceAccount.

Check:

```bash
kubectl get serviceaccounts -n default
```

Avoid granting broad permissions to the default ServiceAccount.

### ServiceAccount token mounting

Historically, Kubernetes commonly mounted ServiceAccount credentials into Pods automatically.

For workloads that do not need to call the Kubernetes API, disable automatic token mounting:

```yaml
spec:
  automountServiceAccountToken: false
```

For workloads that require API access, use a dedicated ServiceAccount and grant only the required permissions.

Modern Kubernetes commonly uses projected, short-lived ServiceAccount tokens rather than relying on manually created long-lived token Secrets.

## 10. Practical RBAC Example

Scenario:

You have an application running in the `security-lab` namespace.

The application needs permission to:

- Get Pods.
- List Pods.
- Watch Pods.
- Read Pod logs.

It must not be able to:

- Delete Pods.
- Create Deployments.
- Read Secrets.
- Modify resources in other namespaces.

We implement this using:

```text
ServiceAccount: app-reader
       |
       v
RoleBinding: app-reader-binding
       |
       v
Role: pod-reader
       |
       v
Permissions:
- get pods
- list pods
- watch pods
- get pods/log
```

Role example:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: security-lab
rules:
  - apiGroups: [""]
    resources:
      - pods
    verbs:
      - get
      - list
      - watch

  - apiGroups: [""]
    resources:
      - pods/log
    verbs:
      - get
```

This is an example of the least-privilege principle.

## 11. RBAC Testing and Verification

Never assume a RoleBinding works just because it was created.

Verify permissions.

### Check permissions using kubectl auth can-i

```bash
kubectl auth can-i get pods \
  --as=system:serviceaccount:security-lab:app-reader \
  -n security-lab
```

Expected:

```text
yes
```

Check delete permission:

```bash
kubectl auth can-i delete pods \
  --as=system:serviceaccount:security-lab:app-reader \
  -n security-lab
```

Expected:

```text
no
```

Check Secret access:

```bash
kubectl auth can-i get secrets \
  --as=system:serviceaccount:security-lab:app-reader \
  -n security-lab
```

Expected:

```text
no
```

Check access in another namespace:

```bash
kubectl auth can-i list pods \
  --as=system:serviceaccount:security-lab:app-reader \
  -n default
```

Expected:

```text
no
```

These checks assume your own authenticated identity is allowed to impersonate the specified ServiceAccount. If not, use an authorized administrator or test through a properly configured workload identity.

### Inspect RBAC resources

```bash
kubectl get roles -n security-lab
kubectl get rolebindings -n security-lab
kubectl get clusterroles
kubectl get clusterrolebindings
```

Describe a Role:

```bash
kubectl describe role pod-reader -n security-lab
```

Describe a RoleBinding:

```bash
kubectl describe rolebinding app-reader-binding -n security-lab
```

## 12. RBAC Best Practices

1. Follow the principle of least privilege.
2. Avoid giving users `cluster-admin` unless absolutely necessary.
3. Avoid wildcard permissions such as `resources: ["*"]` and `verbs: ["*"]`.
4. Create separate ServiceAccounts for different applications.
5. Avoid granting unnecessary permissions to the default ServiceAccount.
6. Prefer namespace-scoped Roles and RoleBindings.
7. Use ClusterRoles only when cluster-wide access or reusable rules are required.
8. Avoid allowing ordinary applications to manage RBAC resources.
9. Review RoleBindings and ClusterRoleBindings regularly.
10. Test permissions with `kubectl auth can-i`.
11. Use external identity providers for human users where appropriate.
12. Keep kubeconfig files and client credentials secure.

## 13. Kubernetes Secrets

Secrets store sensitive information such as:

- Database passwords.
- API keys.
- Authentication tokens.
- TLS certificates.
- Registry credentials.

Example:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: database-secret
  namespace: security-lab
type: Opaque
stringData:
  DB_USERNAME: appuser
  DB_PASSWORD: replace-with-a-demo-password
```

### Important: Base64 is not encryption

When using `data`, Secret values are base64-encoded.

Example:

```bash
echo -n 'mypassword' | base64
```

Decode:

```bash
echo -n 'bXlwYXNzd29yZA==' | base64 --decode
```

Base64 is an encoding mechanism, not a security mechanism.

### Create Secret imperatively

```bash
kubectl create secret generic database-secret \
  --from-literal=DB_USERNAME=appuser \
  --from-literal=DB_PASSWORD='demo-password' \
  -n security-lab
```

### Use Secret as environment variables

```yaml
env:
  - name: DB_PASSWORD
    valueFrom:
      secretKeyRef:
        name: database-secret
        key: DB_PASSWORD
```

### Use Secret as a volume

```yaml
volumes:
  - name: secret-volume
    secret:
      secretName: database-secret

containers:
  - name: app
    image: nginx:stable
    volumeMounts:
      - name: secret-volume
        mountPath: /etc/app/secrets
        readOnly: true
```

### Secret security considerations

By default, Kubernetes Secret values are base64-encoded in the API representation. You should not assume they are encrypted at rest.

For production:

- Enable encryption at rest for etcd.
- Restrict Secret access through RBAC.
- Avoid storing real Secret values in Git.
- Restrict access to backups containing etcd data.
- Use an external secrets manager where appropriate.
- Rotate credentials regularly.
- Avoid exposing Secret values in logs and shell history.

Examples of external secrets platforms include:

- AWS Secrets Manager.
- HashiCorp Vault.
- Azure Key Vault.
- Google Secret Manager.

Tools such as External Secrets Operator can synchronize values from external secret providers into Kubernetes Secrets.

## 14. Kubernetes Security Context

A Security Context defines security settings for a Pod or container.

It can control:

- User ID.
- Group ID.
- Filesystem group.
- Privilege escalation.
- Linux capabilities.
- Seccomp profile.
- Read-only root filesystem.
- Privileged mode.

Example:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secure-pod
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    runAsGroup: 10001
    fsGroup: 10001

  containers:
    - name: app
      image: busybox:1.36
      command: ["sh", "-c", "sleep 3600"]
      securityContext:
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities:
          drop:
            - ALL
        seccompProfile:
          type: RuntimeDefault
```

### Pod-level SecurityContext

Applies settings at the Pod level.

Example:

```yaml
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    fsGroup: 10001
```

### Container-level SecurityContext

Applies settings to an individual container.

Example:

```yaml
containers:
  - name: app
    image: busybox:1.36
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
```

Container-level settings can override applicable Pod-level settings.

## 15. Important Security Context Fields

| Field | Purpose |
|---|---|
| runAsUser | Sets the process user ID |
| runAsGroup | Sets the primary group ID |
| runAsNonRoot | Requires the container to run as a non-root user |
| fsGroup | Sets the supplemental group for supported volume ownership behavior |
| allowPrivilegeEscalation | Controls whether a process can gain more privileges |
| privileged | Gives a container highly elevated privileges |
| readOnlyRootFilesystem | Makes the container root filesystem read-only |
| capabilities | Adds or drops Linux capabilities |
| seccompProfile | Configures syscall filtering |

### runAsNonRoot

Prevents a container from running as root.

```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 10001
```

The image and its entrypoint must support the selected non-root user.

### allowPrivilegeEscalation

```yaml
securityContext:
  allowPrivilegeEscalation: false
```

Prevents a process from gaining privileges through mechanisms such as setuid binaries, subject to Linux security behavior.

### readOnlyRootFilesystem

```yaml
securityContext:
  readOnlyRootFilesystem: true
```

Makes the container's root filesystem read-only.

Applications that need writable storage should use explicitly mounted writable volumes such as `emptyDir` or persistent volumes.

### Linux capabilities

Linux capabilities split traditional root privileges into smaller units.

Instead of running a container in privileged mode, grant only the specific capabilities required.

Example:

```yaml
securityContext:
  capabilities:
    drop:
      - ALL
```

This removes all Linux capabilities from the container.

### Seccomp

Seccomp restricts the system calls a process can make.

Example:

```yaml
securityContext:
  seccompProfile:
    type: RuntimeDefault
```

`RuntimeDefault` uses the container runtime's default seccomp profile.

## 16. Pod Security Standards

Kubernetes defines three Pod Security Standards:

1. Privileged
2. Baseline
3. Restricted

### Privileged

Provides the least restrictive policy.

It allows broad permissions and is intended for workloads requiring highly privileged behavior.

### Baseline

Prevents known privilege escalation and security risks while allowing common application workloads.

### Restricted

Applies stronger security controls and is intended for hardened application workloads.

It requires settings such as:

- Running as non-root.
- Disabling privilege escalation.
- Dropping Linux capabilities.
- Using an approved seccomp profile.
- Restricting privileged and host-level access.

### Comparison

| Standard | Security level | Use case |
|---|---|---|
| Privileged | Least restrictive | Trusted system-level workloads |
| Baseline | Moderate | General application workloads |
| Restricted | Strongest | Hardened application workloads |

## 17. Pod Security Admission

Pod Security Admission (PSA) is a built-in Kubernetes admission controller that enforces Pod Security Standards.

It supports three enforcement modes:

| Mode | Behavior |
|---|---|
| enforce | Rejects Pods that violate the selected policy |
| audit | Records policy violations in audit annotations |
| warn | Returns warnings to the API requester |

Example namespace labels:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: secure-production
  labels:
    pod-security.kubernetes.io/enforce: restricted
    pod-security.kubernetes.io/audit: restricted
    pod-security.kubernetes.io/warn: restricted
```

After this policy is applied, Pods violating the Restricted standard are rejected in that namespace.

You can also pin a policy to a Kubernetes version:

```yaml
pod-security.kubernetes.io/enforce-version: latest
```

For production, consider pinning to a tested Kubernetes minor version rather than relying indefinitely on `latest`.

**Important:** Pod Security Admission applies to Pod creation and updates through the API. It is not a replacement for RBAC, and it does not automatically make every application secure.

## 18. Privileged vs Non-Privileged Containers

A privileged container receives highly elevated access to host-level resources and capabilities.

Example:

```yaml
securityContext:
  privileged: true
```

Avoid privileged containers unless a trusted system workload genuinely requires them.

A hardened application container should generally:

- Run as non-root.
- Drop unnecessary capabilities.
- Disable privilege escalation.
- Use seccomp.
- Avoid hostPath mounts.
- Avoid host networking and host PID access unless necessary.
- Use a read-only root filesystem where practical.

## 19. RBAC and Security Troubleshooting

### Problem 1: User receives Forbidden error

Example:

```text
Error from server (Forbidden):
pods is forbidden: User "alex" cannot list resource "pods"
```

Possible reasons:

- No RoleBinding exists.
- Role does not include the required resource.
- Required verb is missing.
- Binding references the wrong Role.
- Request targets a namespace where the user has no permission.

Check:

```bash
kubectl get roles -A
kubectl get rolebindings -A
kubectl auth can-i list pods -n production
```

### Problem 2: ServiceAccount cannot access the API

Possible reasons:

- ServiceAccount does not exist.
- Pod uses the wrong ServiceAccount.
- No appropriate RoleBinding exists.
- ServiceAccount token mounting is disabled.
- Application uses an invalid or expired token.

Check:

```bash
kubectl get sa -n security-lab
kubectl describe pod POD_NAME -n security-lab
kubectl get rolebindings -n security-lab
```

### Problem 3: Pod rejected by Pod Security Admission

Example:

```text
violates PodSecurity "restricted"
```

Possible causes:

- Container runs as root.
- `allowPrivilegeEscalation` is not false.
- Capabilities are not dropped.
- Seccomp is not configured appropriately.
- Pod uses forbidden host-level access.

Inspect the Pod manifest and namespace security labels.

### Problem 4: Secret access denied

Possible causes:

- User or ServiceAccount lacks `get` permission on Secrets.
- RoleBinding is missing.
- Request is made in the wrong namespace.

Check:

```bash
kubectl auth can-i get secrets \
  --as=system:serviceaccount:security-lab:app-reader \
  -n security-lab
```

Do not grant broad Secret access just to fix an application error. Identify the exact Secret and permission the application needs.

## 20. Production Kubernetes Security Best Practices

### Access control

- Use RBAC with least privilege.
- Avoid unnecessary cluster-admin access.
- Separate human and workload identities.
- Use external identity providers for human authentication.
- Review permissions periodically.
- Avoid wildcard RBAC rules.

### Workload security

- Run containers as non-root.
- Set `allowPrivilegeEscalation: false`.
- Drop unnecessary Linux capabilities.
- Use seccomp profiles.
- Prefer read-only root filesystems.
- Avoid privileged containers.
- Avoid unnecessary hostPath and host namespace access.
- Use trusted and scanned container images.

### Secret management

- Enable encryption at rest for etcd.
- Restrict Secret access.
- Avoid committing credentials to Git.
- Use external secret managers where appropriate.
- Rotate credentials.

### Cluster security

- Keep Kubernetes components updated.
- Restrict access to the API server.
- Secure kubeconfig files.
- Enable and protect audit logging.
- Review admission policies.
- Monitor unusual API access and permission changes.
- Back up cluster data securely.

## 21. Practical Lab Execution

Apply the manifests in this order:

```bash
# Create namespace
kubectl apply -f manifests/namespace.yaml

# Create ServiceAccount
kubectl apply -f manifests/serviceaccount.yaml

# Create Role and RoleBinding
kubectl apply -f manifests/role.yaml
kubectl apply -f manifests/rolebinding.yaml

# Verify RBAC
kubectl auth can-i get pods \
  --as=system:serviceaccount:security-lab:app-reader \
  -n security-lab

kubectl auth can-i delete pods \
  --as=system:serviceaccount:security-lab:app-reader \
  -n security-lab

# Create the ServiceAccount workload
kubectl apply -f manifests/pod-serviceaccount.yaml

# Create ClusterRole and ClusterRoleBinding
kubectl apply -f manifests/clusterrole.yaml
kubectl apply -f manifests/clusterrolebinding.yaml

# Test cluster-scoped permission
kubectl auth can-i list nodes \
  --as=system:serviceaccount:security-lab:app-reader

# Apply Pod Security Admission namespace
kubectl apply -f manifests/namespace.yaml

# Apply hardened Pod
kubectl apply -f manifests/pod-restricted.yaml

# Inspect
kubectl get pods -n security-lab
kubectl describe pod secure-app -n security-lab
```

The intentionally insecure Pod manifest should be applied only after you understand the expected admission rejection. It is a negative test, not a production workload.

## 22. Interview Questions and Answers

### Beginner

**1. What is Kubernetes RBAC?**

RBAC stands for Role-Based Access Control. It controls what actions a user, group or ServiceAccount can perform on Kubernetes resources through roles and bindings.

**2. What is the difference between authentication and authorization?**

Authentication verifies who is making a request. Authorization checks whether that identity is allowed to perform the requested operation.

**3. What are the four main RBAC resources?**

Role, RoleBinding, ClusterRole and ClusterRoleBinding.

**4. What is a Role?**

A Role defines permissions on resources within a particular namespace.

**5. What is a RoleBinding?**

A RoleBinding connects a Role or ClusterRole to a user, group or ServiceAccount within a namespace.

**6. What is a ClusterRole?**

A ClusterRole defines permissions that can apply to cluster-scoped resources or be reused through namespace-scoped RoleBindings.

**7. What is a ClusterRoleBinding?**

It grants a ClusterRole's permissions to subjects at cluster scope.

**8. What is a ServiceAccount?**

A ServiceAccount is an identity used by Pods and applications to authenticate to the Kubernetes API.

**9. What is the default ServiceAccount?**

Every namespace has a default ServiceAccount. Pods use it when no other ServiceAccount is specified.

**10. What is the principle of least privilege?**

It means giving an identity only the minimum permissions required to perform its task, and no unnecessary access.

### Intermediate

**11. What is the difference between Role and ClusterRole?**

Role is namespaced. ClusterRole can define cluster-scoped permissions and reusable permissions that can be granted within individual namespaces.

**12. Can a RoleBinding reference a ClusterRole?**

Yes. The permissions granted by that RoleBinding remain limited to the namespace containing the RoleBinding.

**13. Can a Role grant permission to read Nodes?**

No. Nodes are cluster-scoped resources. A ClusterRole is needed to grant permissions on them.

**14. What are RBAC verbs?**

Verbs define the allowed operations, such as get, list, watch, create, update, patch and delete.

**15. What is the difference between get and list?**

`get` retrieves an individual resource, while `list` retrieves a collection of resources.

**16. How do you verify whether a user can delete Pods?**

Use:

```bash
kubectl auth can-i delete pods -n production
```

For another identity, use the `--as` option if the caller is authorized to impersonate that identity.

**17. How can you give an application permission to read ConfigMaps?**

Create a dedicated ServiceAccount, create a Role granting only the required ConfigMap read verbs, and bind the Role to the ServiceAccount using a RoleBinding.

**18. What is the purpose of a ServiceAccount token?**

It provides credentials that a workload can use to authenticate to the Kubernetes API. Modern clusters generally use projected, short-lived tokens.

**19. What is the difference between a Secret and a ConfigMap?**

ConfigMaps store non-sensitive configuration. Secrets are intended for sensitive data such as passwords, tokens and certificates, but still require appropriate encryption and access controls.

**20. Is Kubernetes Secret data encrypted by default?**

Secret values are base64-encoded in their API representation. Encryption at rest must be configured appropriately; base64 alone does not provide confidentiality.

### Advanced

**21. What is Pod Security Admission?**

It is a built-in admission controller that enforces Pod Security Standards at namespace level using enforce, audit and warn modes.

**22. What are the three Pod Security Standards?**

Privileged, Baseline and Restricted. Privileged is least restrictive; Restricted is the strongest standard.

**23. What is a SecurityContext?**

It defines security-related settings for a Pod or container, including user IDs, privilege escalation, capabilities, filesystem permissions and seccomp configuration.

**24. What is the difference between privileged and non-privileged containers?**

Privileged containers receive extensive host-level privileges. Non-privileged containers operate with more restricted access and should be preferred for normal applications.

**25. What are Linux capabilities?**

Capabilities divide traditional root privileges into individual permissions. They allow workloads to receive only specific privileges rather than full root-level access.

**26. What is seccomp?**

Seccomp restricts which system calls a process can execute. Kubernetes supports configuring seccomp profiles through the SecurityContext.

**27. Why should you set `allowPrivilegeEscalation: false`?**

It prevents processes from gaining additional privileges through mechanisms such as setuid binaries, helping reduce privilege escalation risks.

**28. Why should applications avoid using the default ServiceAccount?**

The default ServiceAccount is shared by Pods in the namespace that do not specify another identity. Dedicated ServiceAccounts allow more precise permission separation and auditing.

**29. How would you investigate an RBAC Forbidden error?**

I would identify the requesting identity, namespace, resource and verb. Then I would inspect Roles, ClusterRoles and bindings, and use `kubectl auth can-i` to verify the exact permission.

**30. How would you secure a production Kubernetes cluster?**

I would combine least-privilege RBAC, external identity management, workload security contexts, Pod Security Admission, encrypted Secrets, protected kubeconfigs, audit logging, network restrictions, trusted images and regular patching.

## 23. Command Cheat Sheet

| Task | Command |
|---|---|
| List ServiceAccounts | `kubectl get sa -A` |
| List Roles | `kubectl get roles -A` |
| List RoleBindings | `kubectl get rolebindings -A` |
| List ClusterRoles | `kubectl get clusterroles` |
| List ClusterRoleBindings | `kubectl get clusterrolebindings` |
| Create ServiceAccount | `kubectl create sa NAME -n NS` |
| Check permission | `kubectl auth can-i VERB RESOURCE -n NS` |
| Check as ServiceAccount | `kubectl auth can-i get pods --as=system:serviceaccount:NS:SA -n NS` |
| Describe Role | `kubectl describe role NAME -n NS` |
| Describe RoleBinding | `kubectl describe rolebinding NAME -n NS` |
| List Secrets | `kubectl get secrets -n NS` |
| Inspect Secret metadata | `kubectl describe secret NAME -n NS` |
| List namespace labels | `kubectl get ns --show-labels` |
| Check Pod events | `kubectl describe pod NAME -n NS` |

## 24. Completion Checklist

- [ ] Understand Kubernetes authentication and authorization.
- [ ] Understand the API request security flow.
- [ ] Understand Role and RoleBinding.
- [ ] Understand ClusterRole and ClusterRoleBinding.
- [ ] Create a ServiceAccount.
- [ ] Bind a Role to a ServiceAccount.
- [ ] Verify permissions using `kubectl auth can-i`.
- [ ] Understand namespace and cluster-level access.
- [ ] Understand Kubernetes Secrets and base64 encoding.
- [ ] Configure a Pod SecurityContext.
- [ ] Understand Linux capabilities and seccomp.
- [ ] Understand Pod Security Standards.
- [ ] Configure Pod Security Admission.
- [ ] Identify and troubleshoot RBAC Forbidden errors.
- [ ] Apply least-privilege principles.

## 25. Key Takeaways

1. Authentication identifies the requester.
2. Authorization determines permitted actions.
3. RBAC controls Kubernetes API access.
4. Roles and RoleBindings are namespace-scoped.
5. ClusterRoles can define cluster-wide or reusable permissions.
6. ServiceAccounts provide workload identities.
7. Secrets require encryption and access-control protections; base64 is not encryption.
8. SecurityContext controls important container security settings.
9. Pod Security Admission enforces Pod Security Standards.
10. Least privilege should be the default approach for both people and applications.

## Next Module

**Module 19 – Kubernetes Network Policies**

Topics: Pod-to-Pod communication, ingress and egress rules, default-deny policies, namespace selectors, Pod selectors, IP blocks, DNS access, CNI support and practical network-isolation labs.