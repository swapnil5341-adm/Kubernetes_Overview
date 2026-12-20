**File:** `operators/operator-pattern.md`

# Understanding the Kubernetes Operator Pattern

## 1. What problem does an Operator solve?

A Deployment can maintain a desired number of application replicas, but some applications need more specialized operational behavior.

Consider a PostgreSQL cluster. Its operational requirements might include:

- Initializing database instances.
- Configuring replication.
- Monitoring database health.
- Promoting a replica after primary failure.
- Creating backups.
- Restoring data.
- Managing database upgrades.

A standard Deployment does not understand these database-specific operations.

An Operator implements that application-specific knowledge in a Kubernetes controller.

## 2. Main components

| Component | Responsibility |
|---|---|
| CRD | Defines the custom API |
| Custom Resource | Describes the desired application configuration |
| Controller | Watches resources and reconciles state |
| Reconciliation loop | Compares desired and actual state |
| RBAC | Allows the controller to access required API resources |
| Status | Reports observed state and conditions |

## 3. Example desired state

A user creates a custom resource:

```yaml
apiVersion: platform.example.com/v1
kind: DatabaseCluster
metadata:
  name: production-db
spec:
  engine: postgresql
  replicas: 3
  storage: 20Gi
```

The controller reads the resource and determines what needs to exist.

A simplified controller workflow might be:

```text
1. Watch DatabaseCluster resources.
2. Receive an event for production-db.
3. Read the desired configuration.
4. Check whether the managed StatefulSet exists.
5. Create it if missing.
6. Update it if its configuration differs.
7. Check the number of ready replicas.
8. Update the Custom Resource status.
9. Reconcile again when relevant changes occur.
```

## 4. Reconciliation pseudocode

The following is conceptual pseudocode, not a working Kubernetes controller:

```python
def reconcile(database_cluster):

    desired_replicas = database_cluster.spec.replicas

    statefulset = get_statefulset(
        database_cluster.metadata.name
    )

    if statefulset is None:
        create_statefulset(
            replicas=desired_replicas
        )
    else:
        if statefulset.spec.replicas != desired_replicas:
            update_statefulset(
                replicas=desired_replicas
            )

    ready = get_ready_replicas(
        database_cluster.metadata.name
    )

    update_custom_resource_status(
        ready_replicas=ready
    )
```

A real controller must additionally handle API errors, retries, ownership, concurrency, resource deletion, RBAC, status conditions and other lifecycle concerns.

## 5. Desired state and actual state

Example:

```text
Desired replicas: 3
Actual ready replicas: 2

Controller detects difference
             |
             v
Controller investigates and reconciles
             |
             v
Attempts to restore desired state
             |
             v
Actual ready replicas: 3
```

The controller does not simply execute once and exit. It keeps observing and reconciling.

## 6. Idempotency example

Bad controller behavior:

```text
Every reconciliation:
    Create a new Deployment
```

This can repeatedly create resources or fail because a resource already exists.

Better behavior:

```text
Every reconciliation:
    Get the Deployment.

    If it does not exist:
        Create it.

    If it exists but differs:
        Update the required fields.

    If it already matches:
        Do nothing.
```

## 7. Ownership and cleanup

Controllers commonly use owner references to associate managed resources with their owning Custom Resource.

This helps Kubernetes garbage collection understand resource ownership. However, owner references must be used carefully, especially when resources have different scopes or independent lifecycles.

An Operator should define what happens when its Custom Resource is deleted. Some applications need finalizers to perform cleanup before Kubernetes removes the custom object.

## 8. Useful tools and frameworks

- Kubebuilder – Framework for building Kubernetes APIs and controllers.
- Operator SDK – Framework and tooling for building Operators.
- controller-runtime – Go libraries commonly used to implement controllers.
- Helm – Useful for packaging and installing an Operator, but Helm alone is not an Operator.

## 9. Practical design exercise

For the `DatabaseCluster` CRD from this module, write down:

1. Which StatefulSet should the controller create?
2. Which Service should it create?
3. How should it detect a failed replica?
4. What should happen when `spec.replicas` changes?
5. What status fields should it report?
6. What should happen when the Custom Resource is deleted?

Do not describe this sample as a functioning database Operator: the CRD and pseudocode are learning material, not a complete implementation.