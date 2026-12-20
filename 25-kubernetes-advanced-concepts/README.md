# Module 25 – Kubernetes Advanced Concepts

## Overview

Kubernetes provides built-in resources such as Pods, Deployments, Services, ConfigMaps, Secrets and StatefulSets. However, real-world platforms often need application-specific resources and automated operational workflows.

Kubernetes can be extended through:

- **Custom Resource Definitions (CRDs):** Extend the Kubernetes API with new resource types.
- **Custom Resources (CRs):** Instances of those custom resource types.
- **Operators:** Controllers that automate application-specific operations.
- **Admission Controllers:** Intercept API requests to validate or modify objects before they are stored.

This module explains how these components work and how they fit into the Kubernetes control plane.

---

# 1. Understanding the Kubernetes API

Kubernetes exposes an HTTP API through the API server. Users and controllers interact with Kubernetes resources through this API.

Examples of built-in resources:

```bash
kubectl get pods
kubectl get deployments
kubectl get services
kubectl get nodes
```

Every Kubernetes object has common fields:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx
spec:
  containers:
    - name: nginx
      image: nginx:stable
```

Important fields:

| Field | Purpose |
|---|---|
| apiVersion | API group and version |
| kind | Resource type |
| metadata | Name, namespace, labels, annotations |
| spec | Desired configuration |
| status | Observed state, usually maintained by controllers |

## 1.1 API groups and versions

Kubernetes resources belong to API groups.

Examples:

| Resource | API group/version |
|---|---|
| Pod | v1 |
| Deployment | apps/v1 |
| Job | batch/v1 |
| Ingress | networking.k8s.io/v1 |
| Role | rbac.authorization.k8s.io/v1 |

Check available API resources:

```bash
kubectl api-resources
kubectl api-versions
kubectl explain deployment
kubectl explain deployment.spec
```

Inspect a particular API resource:

```bash
kubectl get --raw /api/v1
kubectl get --raw /apis/apps/v1
```

The API server is responsible for authenticating, authorizing and processing API requests.

---

# 2. Custom Resource Definitions (CRDs)

## 2.1 What is a CRD?

A Custom Resource Definition allows you to extend the Kubernetes API by defining a new resource type.

For example, Kubernetes already supports Deployments, but it does not provide a built-in resource called `DatabaseCluster`.

You can define your own `DatabaseCluster` resource using a CRD.

After creating the CRD, you can interact with the new resource using kubectl:

```bash
kubectl get databaseclusters
kubectl describe databasecluster production-db
```

A CRD defines the structure and validation rules of a custom resource type. It does not, by itself, provide application-specific automation.

## 2.2 CRD vs Custom Resource

| CRD | Custom Resource |
|---|---|
| Defines a new resource type | An instance of that type |
| Extends the Kubernetes API | Uses the extended API |
| Defines schema and validation | Contains actual configuration |
| Usually installed once per resource type | Can have multiple instances |

Example:

- CRD: Defines `DatabaseCluster`.
- Custom Resource: Creates an actual `DatabaseCluster` named `production-db`.

## 2.3 Creating a CRD

A CRD typically contains:

- API group
- Resource names
- Scope
- Version
- OpenAPI v3 schema
- Optional subresources such as status and scale

Example:

```yaml
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: databaseclusters.platform.example.com
spec:
  group: platform.example.com

  scope: Namespaced

  names:
    plural: databaseclusters
    singular: databasecluster
    kind: DatabaseCluster
    shortNames:
      - dbc

  versions:
    - name: v1
      served: true
      storage: true

      schema:
        openAPIV3Schema:
          type: object
          properties:
            spec:
              type: object
              required:
                - engine
                - replicas
              properties:
                engine:
                  type: string
                  enum:
                    - mysql
                    - postgresql

                replicas:
                  type: integer
                  minimum: 1
                  maximum: 10

                storage:
                  type: string
```

Apply it:

```bash
kubectl apply -f 01-crd.yaml
```

Verify:

```bash
kubectl get crd
kubectl get crd databaseclusters.platform.example.com
kubectl api-resources | grep databasecluster
```

## 2.4 Creating a Custom Resource

Once the CRD is registered, create an object using its API group and kind.

```yaml
apiVersion: platform.example.com/v1
kind: DatabaseCluster
metadata:
  name: production-db
  namespace: default
spec:
  engine: postgresql
  replicas: 3
  storage: 20Gi
```

Apply:

```bash
kubectl apply -f 02-custom-resource.yaml
```

Check:

```bash
kubectl get databaseclusters
kubectl get dbc
kubectl describe databasecluster production-db
kubectl get databasecluster production-db -o yaml
```

**Important:** This resource is stored by Kubernetes, but it will not automatically create a database or Pods. A controller or Operator must implement that behavior.

## 2.5 CRD schema validation

CRDs can define validation rules using an OpenAPI v3 schema.

For example:

```yaml
replicas:
  type: integer
  minimum: 1
  maximum: 10
```

This prevents an invalid value such as:

```yaml
replicas: 0
```

Other useful schema capabilities include:

- `required`
- `enum`
- `minimum` and `maximum`
- `minLength` and `maxLength`
- `pattern`
- Nested object and array validation

Use structural schemas and explicitly describe the fields that your custom resource supports. Avoid relying on untyped or unspecified fields.

## 2.6 CRD lifecycle

Typical lifecycle:

1. Design the resource API.
2. Define the CRD and validation schema.
3. Apply the CRD.
4. Create Custom Resources.
5. Develop a controller or Operator if automation is required.
6. Upgrade the CRD schema when the API evolves.
7. Migrate existing resources when necessary.
8. Remove the CRD only after considering its existing Custom Resources.

**Warning:** Deleting a CRD also deletes the custom resources stored under that CRD. Treat CRD deletion as a potentially destructive operation.

## 2.7 CRD versioning

A CRD can expose multiple API versions.

Example:

```yaml
versions:
  - name: v1
    served: true
    storage: true
  - name: v1beta1
    served: true
    storage: false
```

Important concepts:

- `served: true` means clients can use that API version.
- `storage: true` identifies the version used for storing objects.
- Only one version can be the storage version.
- Changing the storage version does not automatically rewrite every existing stored object.
- Conversion webhooks can convert objects between versions when the schemas differ.

Plan version migrations carefully. Do not remove an old served version until clients have migrated and stored data has been handled.

---

# 3. Operators in Kubernetes

## 3.1 What is an Operator?

An Operator is a Kubernetes controller that understands how to manage a particular application or service.

It combines:

- Custom Resource Definitions
- Custom Resources
- Controllers
- Application-specific operational knowledge

For example, a database Operator can automate:

- Database deployment
- Configuration
- Scaling
- Backup
- Failover
- Recovery
- Version upgrades

The exact features depend on the Operator implementation.

## 3.2 Controller pattern

Kubernetes controllers continuously observe the cluster and try to make the actual state match the desired state.

Example:

You define:

```yaml
spec:
  replicas: 3
```

But only two Pods are running.

A controller detects the difference and attempts to create another Pod.

The controller repeatedly reconciles the desired and actual states.

## 3.3 Reconciliation loop

Typical workflow:

```text
User creates or updates a Custom Resource
                 |
                 v
        Kubernetes API Server
                 |
                 v
          Custom Controller
                 |
                 v
       Read desired state
                 |
                 v
       Check actual state
                 |
                 v
        Compare both states
                 |
                 v
       Take corrective action
                 |
                 v
       Update resource status
                 |
                 v
       Reconcile again when needed
```

The controller should be designed to handle repeated reconciliation safely.

## 3.4 Desired state vs actual state

| Desired state | Actual state |
|---|---|
| Defined in spec | Observed in cluster |
| What the user wants | What currently exists |
| Example: 3 replicas | Example: 2 running Pods |

The controller attempts to eliminate the difference between them.

## 3.5 Idempotency

A reconciliation operation should be idempotent.

This means that running the same operation repeatedly should not create duplicate resources or produce unintended changes.

For example, if the desired Deployment already exists with the correct configuration, the controller should not create another Deployment every time it reconciles.

A well-designed controller:

- Checks whether resources already exist.
- Updates only what needs to change.
- Handles missing resources.
- Handles deleted or modified dependent resources.
- Reports errors and retries appropriately.

## 3.6 Operator architecture

```text
        Custom Resource
               |
               v
        Kubernetes API
               |
               v
         Operator Pod
               |
               v
        Custom Controller
               |
       Reconciliation Loop
               |
       +-------+-------+
       |       |       |
       v       v       v
   Deployment Service ConfigMap
       |
       v
      Pods
```

An Operator normally runs as a controller workload inside the cluster, although the controller can also run outside the cluster.

## 3.7 CRD vs Operator

| CRD | Operator |
|---|---|
| Defines a custom API type | Automates application operations |
| Stores and validates custom configuration | Watches and reconciles resources |
| Does not automatically deploy applications | Can create and manage workloads |
| Can exist without a controller | Usually uses CRDs and controllers |

**Remember:** A CRD defines the API. An Operator provides the operational intelligence.

## 3.8 Common Operator use cases

Examples include:

- Database lifecycle management
- Certificate management
- Monitoring stack management
- Message broker management
- Backup and restore automation
- Application-specific failover and recovery

Operators are particularly useful when an application requires more than simply creating a Deployment and Service.

---

# 4. Admission Controllers

## 4.1 What are Admission Controllers?

Admission controllers intercept requests to the Kubernetes API server after authentication and authorization, but before the object is persisted.

They can:

- Reject invalid requests.
- Enforce organizational policies.
- Modify incoming objects.
- Apply security requirements.

For example, an organization may require every production container to have CPU and memory limits.

An admission mechanism can reject a Deployment that does not meet this requirement.

## 4.2 Kubernetes API request flow

```text
       kubectl / API Client
                |
                v
         Authentication
                |
                v
         Authorization
                |
                v
        Admission Control
                |
       +--------+--------+
       |                 |
       v                 v
   Mutation          Validation
       |                 |
       +--------+--------+
                |
                v
         Object Persistence
                |
                v
          etcd Storage
```

Admission processing is part of API request handling. Admission controllers are not a replacement for authentication or authorization.

## 4.3 Authentication vs Authorization vs Admission

| Mechanism | Main question |
|---|---|
| Authentication | Who are you? |
| Authorization | Are you allowed to perform this action? |
| Admission | Should this requested object change be accepted or modified? |

Example:

- Authentication: Identify the user.
- Authorization: Check whether the user can create Deployments.
- Admission: Check whether the requested Deployment complies with cluster policies.

## 4.4 Types of admission controllers

### A. Mutating admission controllers

These can modify an incoming object.

Examples:

- Add default values.
- Inject sidecar containers.
- Add labels or annotations.
- Modify resource settings.

Mutating admission runs before validating admission in the normal admission sequence.

### B. Validating admission controllers

These inspect an object and accept or reject the request.

Examples:

- Reject privileged containers.
- Require approved image registries.
- Enforce mandatory labels.
- Reject invalid resource configurations.

Validating admission should not modify the object.

## 4.5 Built-in admission plugins

Kubernetes includes built-in admission plugins.

Examples include:

- `NamespaceLifecycle`
- `LimitRanger`
- `ResourceQuota`
- `ServiceAccount`
- `NodeRestriction`
- `DefaultStorageClass`

The available and enabled plugins depend on the Kubernetes distribution and API server configuration.

For kubeadm-managed control planes, inspect the API server static Pod manifest:

```bash
sudo grep -n "enable-admission-plugins" \
  /etc/kubernetes/manifests/kube-apiserver.yaml

sudo grep -n "disable-admission-plugins" \
  /etc/kubernetes/manifests/kube-apiserver.yaml
```

Do not change admission plugin configuration on a production control plane without understanding the impact.

## 4.6 Admission webhooks

Kubernetes supports external admission webhooks.

Two important types:

**MutatingAdmissionWebhook**
- Calls an external service to modify an object.
- Can return a JSON patch.

**ValidatingAdmissionWebhook**
- Calls an external service to approve or reject an object.
- Cannot modify the object.

Webhook configurations define:

- Which API operations and resources match.
- Which webhook service should be called.
- Timeout behavior.
- Failure policy.
- Namespace and object selectors.
- TLS configuration.

### Important webhook settings

| Setting | Meaning |
|---|---|
| failurePolicy | What happens if the webhook call fails |
| timeoutSeconds | Maximum time allowed for the webhook response |
| matchPolicy | How API version matching is handled |
| namespaceSelector | Filters requests by namespace labels |
| objectSelector | Filters requests by object labels |
| sideEffects | Declares whether the webhook has side effects |
| rules | Specifies which operations and resources are intercepted |

A webhook configured with `failurePolicy: Fail` can block matching API requests if the webhook is unavailable. This is safer for strict enforcement but introduces an availability dependency.

Use short timeouts, reliable endpoints, correct TLS certificates and careful matching rules.

## 4.7 ValidatingAdmissionPolicy and CEL

Kubernetes also supports `ValidatingAdmissionPolicy`, which allows validation rules to be written using Common Expression Language (CEL).

This can enforce policies without deploying a separate external webhook service.

Example policy:

- Require a label named `environment`.
- Require the label to have a non-empty value.
- Reject objects that do not satisfy the expression.

A policy is associated with a `ValidatingAdmissionPolicyBinding`, which determines where and how it is enforced.

The enforcement action can be:

- `Deny`
- `Warn`
- `Audit`

Use the policy and binding manifests in the `admission-controllers` folder for the hands-on lab.

---

# 5. Practical Labs

Complete the following exercises in a disposable or development cluster.

## Lab 1 – Create a Custom Resource Definition

Files:

```text
custom-resources/
├── 01-crd.yaml
└── 02-custom-resource.yaml
```

Steps:

```bash
kubectl apply -f custom-resources/01-crd.yaml

kubectl get crd
kubectl api-resources | grep databasecluster

kubectl apply -f custom-resources/02-custom-resource.yaml

kubectl get databaseclusters
kubectl describe databasecluster production-db
```

Expected result:

- The API server registers a new resource type.
- You can create and retrieve instances of that type.
- Kubernetes validates fields against the CRD schema.

Try changing `replicas` to `0` and apply the resource again. The schema should reject the invalid value.

Cleanup:

```bash
kubectl delete -f custom-resources/02-custom-resource.yaml
kubectl delete -f custom-resources/01-crd.yaml
```

Deleting the CRD removes its custom resources, so remove the test resources first.

## Lab 2 – Understand the Operator pattern

Read:

```text
operators/operator-pattern.md
```

Exercise:

1. Create a Custom Resource.
2. Identify its desired state in `spec`.
3. Describe what a controller would need to observe.
4. Identify the Kubernetes objects it would need to create.
5. Describe how it would detect and correct drift.
6. Explain what status information it should report.

This exercise focuses on controller design. The sample CRD alone does not implement a working Operator.

## Lab 3 – Enforce a validation policy

Apply:

```bash
kubectl apply -f admission-controllers/01-validating-admission-policy.yaml
```

Inspect:

```bash
kubectl get validatingadmissionpolicies
kubectl get validatingadmissionpolicybindings
kubectl describe validatingadmissionpolicy require-environment-label
```

Try creating a Pod with the required `environment` label, then create another Pod without it.

The second request should be rejected when the policy is enforced and the API server supports the required feature.

Cleanup:

```bash
kubectl delete -f admission-controllers/01-validating-admission-policy.yaml
```

---

# 6. Troubleshooting

## CRD is not appearing

Check:

```bash
kubectl get crd
kubectl describe crd databaseclusters.platform.example.com
kubectl api-resources
```

Possible causes:

- Invalid CRD YAML.
- Schema validation errors.
- CRD has not reached the Established condition.
- Incorrect API group or resource name.

## Custom Resource creation fails

Check:

```bash
kubectl describe crd databaseclusters.platform.example.com
kubectl get crd databaseclusters.platform.example.com -o yaml
```

Possible causes:

- Incorrect `apiVersion`.
- Incorrect `kind`.
- Missing required fields.
- Invalid field types.
- Values outside schema constraints.

## Operator is not reconciling resources

Check the controller Pod and its logs:

```bash
kubectl get pods -A
kubectl logs -n operator-system deployment/example-operator
```

Possible causes:

- Controller is not running.
- Missing RBAC permissions.
- Watch configuration is incorrect.
- Reconciliation errors.
- Custom Resource is not being watched.

The namespace, Deployment and controller name above are examples; replace them with the actual Operator installation details.

## Admission webhook blocks requests

Check:

```bash
kubectl get validatingwebhookconfigurations
kubectl get mutatingwebhookconfigurations
kubectl get pods -A
kubectl get events -A --sort-by=.lastTimestamp
```

Possible causes:

- Webhook Service unavailable.
- Incorrect service reference or port.
- TLS certificate errors.
- Incorrect CA bundle.
- Webhook timeout.
- `failurePolicy: Fail` and an unavailable webhook.

Do not immediately change the failure policy to `Ignore` in production. First identify why the webhook is unavailable and understand the security implications.

---

# 7. Best Practices

## CRDs

- Use clear API group names.
- Define structural OpenAPI schemas.
- Add validation for important fields.
- Plan API versions before releasing a CRD.
- Use status and scale subresources when appropriate.
- Avoid deleting CRDs without checking their Custom Resources.
- Document the supported fields and expected behavior.

## Operators

- Design reconciliation to be idempotent.
- Handle retries and transient errors.
- Use least-privilege RBAC.
- Report useful status conditions.
- Avoid unnecessary updates that trigger endless reconciliation.
- Handle dependent resource deletion and drift.
- Test upgrades and recovery scenarios.

## Admission Controllers

- Keep webhook processing fast.
- Use TLS for admission webhooks.
- Avoid unnecessarily broad matching rules.
- Configure timeouts appropriately.
- Understand the consequences of `failurePolicy`.
- Monitor webhook availability and latency.
- Test policy changes before production rollout.
- Avoid relying on admission validation as the only layer of security.

---

# 8. Interview Questions and Answers

### Q1. What is a Custom Resource Definition?

A CRD extends the Kubernetes API by introducing a new resource type. Once registered, users can create and manage objects of that type using Kubernetes API tools such as kubectl.

### Q2. What is a Custom Resource?

A Custom Resource is an instance of a resource type defined by a CRD. For example, `production-db` can be an instance of the `DatabaseCluster` custom resource type.

### Q3. What is the difference between a CRD and a Custom Resource?

A CRD defines the resource type, including its schema and validation. A Custom Resource is an actual object created using that definition.

### Q4. Does creating a CRD automatically deploy an application?

No. A CRD defines and stores a custom API object. A controller or Operator must implement the logic to create and manage application resources.

### Q5. What is an Operator in Kubernetes?

An Operator is a controller that uses application-specific knowledge to automate deployment and lifecycle management. It commonly uses CRDs and Custom Resources to expose application operations through the Kubernetes API.

### Q6. What is the reconciliation loop?

It is the repeated process through which a controller observes desired and actual states, compares them and takes corrective action to make the actual state match the desired state.

### Q7. What is the difference between a controller and an Operator?

A controller is a general Kubernetes control-loop component. An Operator is a controller pattern that applies application-specific operational knowledge, commonly through custom resources.

### Q8. What does idempotency mean in Operator development?

Idempotency means repeated reconciliation should not create duplicate resources or unintended changes. A controller should safely handle the same desired state multiple times.

### Q9. What is the purpose of the `spec` field?

The `spec` field represents the desired configuration of a Kubernetes object. Controllers use it to determine what state they should maintain.

### Q10. What is the purpose of the `status` field?

The `status` field reports the observed state of an object, such as readiness, conditions and the current number of replicas. Controllers generally update it as they observe the system.

### Q11. What is an API group in Kubernetes?

An API group organizes related Kubernetes resources and provides versioning for their APIs. For example, Deployments belong to `apps`, while Ingress belongs to `networking.k8s.io`.

### Q12. What is the purpose of `served` in a CRD version?

`served: true` means that the API server exposes that version of the custom resource API to clients.

### Q13. What is the purpose of `storage` in a CRD version?

`storage: true` identifies the version used to store custom resources in the backing storage. Only one version can be marked as the storage version.

### Q14. What is a conversion webhook?

A conversion webhook converts custom resource objects between different CRD API versions when the schemas or representations differ.

### Q15. What happens if you delete a CRD?

Deleting a CRD removes the custom resource API and deletes the Custom Resources associated with it. This can cause data loss, so CRD deletion must be handled carefully.

### Q16. What is an admission controller?

An admission controller intercepts API requests after authentication and authorization but before persistence. It can validate requests or modify incoming objects.

### Q17. What is the difference between mutating and validating admission?

Mutating admission can change an incoming object, such as adding a default label. Validating admission checks whether an object is allowed and can reject it, but does not modify it.

### Q18. What is the difference between authentication, authorization and admission?

Authentication identifies the requester. Authorization checks whether the requester is permitted to perform an action. Admission determines whether the requested object operation should be accepted or modified.

### Q19. What is an admission webhook?

An admission webhook is an external HTTP service called by the Kubernetes API server during admission processing. It can mutate or validate matching API requests.

### Q20. What is `failurePolicy` in a webhook configuration?

It controls how the API server behaves if a webhook call fails. `Fail` rejects the matching request, while `Ignore` allows it to continue without a successful webhook response.

### Q21. Why can a webhook become a cluster availability risk?

If a webhook is unavailable and configured with `failurePolicy: Fail`, matching API operations can be rejected. A poorly designed webhook can therefore disrupt deployments and other API operations.

### Q22. What is `ValidatingAdmissionPolicy`?

It is a Kubernetes API resource that defines validation rules, commonly using CEL expressions, to evaluate incoming API requests without requiring an external validation webhook.

### Q23. What is CEL in Kubernetes?

Common Expression Language is used in Kubernetes for expressing validation and policy logic. It can evaluate object fields and conditions to determine whether a request meets a policy.

### Q24. What is a ValidatingAdmissionPolicyBinding?

It connects a ValidatingAdmissionPolicy to the requests where it should be applied and specifies the enforcement action, such as Deny, Warn or Audit.

### Q25. Can a CRD have multiple versions?

Yes. A CRD can expose multiple versions. Each version has its own `served` setting, and one version must be selected as the storage version.

### Q26. Why should controllers be idempotent?

Controllers reconcile repeatedly, including after retries and restarts. Idempotency ensures that repeated processing does not create duplicate resources or cause unexpected state changes.

### Q27. What is the difference between a built-in controller and a custom controller?

Built-in controllers manage standard Kubernetes resources and behaviors, such as Deployments and ReplicaSets. Custom controllers implement additional reconciliation logic for custom resources or application-specific workflows.

### Q28. How would you troubleshoot a Custom Resource that is not creating Pods?

First verify that the CRD and Custom Resource exist and are valid. Then check whether the Operator is running, inspect its logs, verify its RBAC permissions and confirm that its controller watches the resource. The CRD itself does not create Pods.

### Q29. Why are admission webhooks configured with TLS?

TLS protects communication between the API server and the webhook service and allows the API server to verify the webhook server's identity using the configured CA bundle.

### Q30. When would you use an Operator instead of a normal Deployment?

A normal Deployment is sufficient for many stateless applications. An Operator is useful when an application needs specialized lifecycle automation, such as database failover, backup, restore, upgrades or application-specific recovery.

---

# 9. Command Cheat Sheet

| Command | Purpose |
|---|---|
| `kubectl api-resources` | List API resources |
| `kubectl api-versions` | List supported API versions |
| `kubectl explain deployment` | Inspect resource documentation |
| `kubectl get crd` | List CRDs |
| `kubectl describe crd NAME` | Inspect a CRD |
| `kubectl get crd NAME -o yaml` | View CRD definition |
| `kubectl get <plural>` | List Custom Resources |
| `kubectl describe <kind> NAME` | Inspect a Custom Resource |
| `kubectl get validatingadmissionpolicies` | List validation policies |
| `kubectl get validatingwebhookconfigurations` | List validating webhooks |
| `kubectl get mutatingwebhookconfigurations` | List mutating webhooks |
| `kubectl logs POD -n NAMESPACE` | Inspect controller logs |

---

# 10. Key Takeaways

1. CRDs extend the Kubernetes API.
2. Custom Resources are instances of CRDs.
3. A CRD alone does not implement application automation.
4. Operators combine custom resources with controllers and application-specific logic.
5. Controllers use reconciliation loops to maintain desired state.
6. Reconciliation should be idempotent.
7. Admission controllers intercept API requests before persistence.
8. Mutating admission modifies objects; validating admission accepts or rejects them.
9. Admission webhooks introduce external service and availability dependencies.
10. ValidatingAdmissionPolicy can enforce rules using CEL without an external webhook.

---

# 11. Module Completion Checklist

- [ ] Understand Kubernetes API groups and versions.
- [ ] Understand CRD vs Custom Resource.
- [ ] Create and apply a CRD.
- [ ] Create a Custom Resource.
- [ ] Test schema validation.
- [ ] Understand CRD versioning and conversion.
- [ ] Understand the Operator pattern.
- [ ] Explain the reconciliation loop.
- [ ] Understand idempotency.
- [ ] Explain mutating vs validating admission.
- [ ] Understand admission webhooks and failure policies.
- [ ] Create and test a ValidatingAdmissionPolicy.
- [ ] Review all 30 interview questions and answers.

## Next Module

**Module 26 – Kubernetes CI/CD and GitOps**

Topics:
- Kubernetes deployment automation using Jenkins.
- Building and pushing Docker images.
- Updating Kubernetes manifests through CI/CD.
- Argo CD architecture and installation.
- GitOps principles and workflows.
- Automated synchronization and self-healing.
- Rollbacks, deployment strategies and troubleshooting.