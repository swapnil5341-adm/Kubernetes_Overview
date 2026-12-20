# Module 19: Kubernetes Network Policies

## 1. Introduction

Kubernetes NetworkPolicy is an API resource used to control network communication involving Pods.

It allows administrators to define which traffic is allowed into selected Pods and which traffic is allowed out of selected Pods.

Without network restrictions, a compromised application may be able to communicate with other workloads that it does not actually need to access.

For example:

Imagine a three-tier application:

```text
             Internet
                |
                v
          Frontend Pods
                |
                v
          Backend Pods
                |
                v
          Database Pods
```

The frontend needs to communicate with the backend.

The backend needs to communicate with the database.

But the frontend should not directly access the database.

NetworkPolicies help enforce this architecture.

### Why do we need NetworkPolicies?

Consider a cluster containing:

- Frontend application.
- Backend API.
- Database.
- Monitoring tools.
- Internal administration workloads.

Without suitable network restrictions, workloads may be able to communicate with one another unnecessarily.

NetworkPolicies help implement network segmentation and reduce the attack surface.

Common use cases:

1. Prevent frontend Pods from directly accessing database Pods.
2. Allow backend Pods to access database Pods only on a specific port.
3. Restrict communication between namespaces.
4. Allow monitoring systems to scrape selected applications.
5. Block all ingress traffic to a sensitive workload.
6. Restrict outbound traffic from application Pods.
7. Allow DNS queries while blocking other egress traffic.

## 2. Kubernetes Networking Fundamentals

Before learning NetworkPolicies, understand the basic Kubernetes networking model.

Kubernetes networking provides several types of communication:

### Pod-to-Pod communication

Pods can communicate with other Pods using their IP addresses.

Example:

```text
Pod A: 10.244.1.10
Pod B: 10.244.2.15

Pod A --------> Pod B
```

Pods may reside on the same node or different nodes.

The CNI networking implementation provides the underlying connectivity.

### Pod-to-Service communication

A Pod can communicate with a Service using its DNS name or ClusterIP.

Example:

```text
Frontend Pod
     |
     v
backend-service
     |
     v
Backend Pods
```

A Service provides a stable virtual IP and DNS name for accessing a set of Pods.

### External communication

Pods may communicate with external destinations depending on cluster routing, NAT, firewall and network configuration.

NetworkPolicies can restrict Pod egress, but they are not a complete replacement for external firewalls or cloud network security controls.

## 3. What is a NetworkPolicy?

NetworkPolicy is a Kubernetes API resource that specifies rules for controlling network traffic to and from selected Pods.

Example:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend
  namespace: production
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

This policy:

- Selects backend Pods.
- Controls their incoming traffic.
- Allows traffic from frontend Pods.
- Allows TCP traffic on port 8080.

Other ingress traffic to the selected Pods is denied, provided the policy is enforced by the CNI.

## 4. NetworkPolicy Architecture

```text
                 Kubernetes Cluster
                         |
                 +-------+-------+
                 |               |
             Frontend         Backend
                 |               |
                 |  Allowed      |
                 +-------------->|
                                 |
                            NetworkPolicy
                                 |
                         Only approved traffic
                                 |
                                 v
                             Database
```

A NetworkPolicy contains important fields:

| Field | Purpose |
|---|---|
| apiVersion | NetworkPolicy API version |
| kind | NetworkPolicy |
| metadata | Name and namespace |
| spec.podSelector | Selects Pods controlled by the policy |
| policyTypes | Specifies ingress and/or egress isolation |
| ingress | Defines allowed incoming traffic |
| egress | Defines allowed outgoing traffic |

## 5. Understanding Ingress and Egress

This is one of the most important concepts in NetworkPolicies.

### Ingress

Ingress means incoming traffic to a Pod.

Example:

```text
Frontend Pod
      |
      | TCP 8080
      v
Backend Pod
```

The backend Pod receives traffic.

Therefore, this is ingress traffic from the backend Pod's perspective.

### Egress

Egress means outgoing traffic from a Pod.

Example:

```text
Backend Pod
      |
      | TCP 3306
      v
Database Pod
```

The backend Pod sends traffic.

Therefore, this is egress traffic from the backend Pod's perspective.

### Important difference

| Direction | Meaning | Example |
|---|---|---|
| Ingress | Incoming to selected Pod | Frontend to Backend |
| Egress | Outgoing from selected Pod | Backend to Database |

A connection involves two directions:

- Source Pod egress.
- Destination Pod ingress.

If both the source and destination Pods are isolated for the corresponding direction, both sides must allow the connection.

For example, if backend egress is restricted and database ingress is restricted, the backend-to-database connection needs to satisfy both policies.

## 6. How NetworkPolicy Works

A NetworkPolicy has three important elements:

1. Which Pods should be selected?
2. Which direction should be restricted?
3. Which traffic should be allowed?

Example:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-policy
  namespace: production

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
```

Explanation:

- `podSelector` selects backend Pods.
- `policyTypes` declares ingress isolation.
- `ingress` defines allowed incoming sources.

Traffic from frontend Pods is allowed, subject to any port restrictions specified.

### What happens if no NetworkPolicy exists?

By default, Pods are non-isolated for ingress and egress.

This means traffic is generally allowed, subject to other network controls.

### What happens when a NetworkPolicy selects a Pod?

The Pod becomes isolated for the direction specified by the policy.

Only traffic allowed by applicable policies is permitted for that direction.

### Important: NetworkPolicies are additive

Kubernetes NetworkPolicy rules are additive.

If multiple policies select the same Pod, the allowed traffic is the union of the rules from all applicable policies for that direction.

A restrictive policy does not override an allow rule from another policy.

This is very important when troubleshooting.

## 7. Default-Deny NetworkPolicy

A default-deny policy blocks traffic in a selected direction unless another applicable policy allows it.

### Default-deny ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-ingress
  namespace: production

spec:
  podSelector: {}

  policyTypes:
    - Ingress
```

Explanation:

- `podSelector: {}` selects all Pods in the namespace.
- `Ingress` isolates incoming traffic.
- No ingress rules are defined.
- Therefore, no ingress traffic is allowed by NetworkPolicy.

### Default-deny egress

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-egress
  namespace: production

spec:
  podSelector: {}

  policyTypes:
    - Egress
```

This isolates all Pods in the namespace for outgoing traffic.

Because no egress rules are defined, no egress traffic is allowed by NetworkPolicy.

### Default-deny both ingress and egress

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-all
  namespace: production

spec:
  podSelector: {}

  policyTypes:
    - Ingress
    - Egress
```

This isolates all Pods in the namespace for both directions.

It does not define any allow rules.

**Warning:** Applying default-deny egress can break DNS resolution and application connectivity. Add the required allow policies before relying on workloads that need outbound connections.

## 8. Pod Selector

A Pod selector identifies which Pods should be selected by a NetworkPolicy.

Example:

```yaml
podSelector:
  matchLabels:
    app: backend
```

This selects Pods with the label:

```yaml
labels:
  app: backend
```

### Select all Pods

```yaml
podSelector: {}
```

This selects every Pod in the NetworkPolicy's namespace.

### Select Pods using multiple labels

```yaml
podSelector:
  matchLabels:
    app: backend
    environment: production
```

Both labels must match.

### matchExpressions

You can also use expressions.

```yaml
podSelector:
  matchExpressions:
    - key: environment
      operator: In
      values:
        - production
        - staging
```

Common operators:

| Operator | Meaning |
|---|---|
| In | Label value must be in the supplied list |
| NotIn | Label value must not be in the supplied list |
| Exists | Label key must exist |
| DoesNotExist | Label key must not exist |

## 9. Namespace Selector

Namespace selectors identify Pods based on the labels attached to their namespace.

Example:

```yaml
ingress:
  - from:
      - namespaceSelector:
          matchLabels:
            environment: production
```

This allows traffic from Pods in namespaces labelled:

```yaml
metadata:
  labels:
    environment: production
```

The namespace label is important. The namespace name is not automatically treated as a label selector.

Kubernetes namespaces have a built-in label:

```text
kubernetes.io/metadata.name
```

You can use it to select a namespace by name.

Example:

```yaml
namespaceSelector:
  matchLabels:
    kubernetes.io/metadata.name: frontend
```

### Pod Selector vs Namespace Selector

| Selector | Selects |
|---|---|
| podSelector | Pods in the policy namespace |
| namespaceSelector | Namespaces based on their labels |
| Both together in one peer | Pods with matching labels in matching namespaces |

### Important YAML structure

Consider:

```yaml
from:
  - namespaceSelector:
      matchLabels:
        environment: production
    podSelector:
      matchLabels:
        app: frontend
```

Both selectors are inside the same list item.

This means:

**Allow traffic from frontend Pods in production-labelled namespaces.**

Now consider:

```yaml
from:
  - namespaceSelector:
      matchLabels:
        environment: production

  - podSelector:
      matchLabels:
        app: frontend
```

These are separate list items.

This means:

**Allow traffic from all Pods in production-labelled namespaces OR matching frontend Pods in the policy's own namespace.**

The difference between AND and OR is a common interview topic.

## 10. IPBlock

IPBlock allows or denies traffic based on IP address ranges.

Example:

```yaml
egress:
  - to:
      - ipBlock:
          cidr: 192.168.10.0/24
```

This allows matching egress traffic to the specified CIDR range.

You can also exclude an address range:

```yaml
egress:
  - to:
      - ipBlock:
          cidr: 192.168.0.0/16
          except:
            - 192.168.10.0/24
```

This allows traffic within `192.168.0.0/16`, except for `192.168.10.0/24`.

Important considerations:

- IPBlock is intended for CIDR-based network destinations or sources.
- Pod and Service traffic may be affected by address translation and implementation details.
- Avoid assuming that the address seen by a NetworkPolicy rule is always the original client or Service IP.
- Test IPBlock behavior with your CNI and cluster networking design.

## 11. Port-Based NetworkPolicy Rules

You can restrict traffic to specific ports and protocols.

Example:

```yaml
ingress:
  - from:
      - podSelector:
          matchLabels:
            app: frontend

    ports:
      - protocol: TCP
        port: 8080
```

This allows traffic from frontend Pods to the selected Pods on TCP port 8080.

Common protocols:

- TCP
- UDP
- SCTP, where supported by the networking implementation

You can specify a named container port when supported by the NetworkPolicy API and networking implementation.

Example:

```yaml
ports:
  - protocol: TCP
    port: http
```

The named port must be defined on the destination Pod's container.

### Port vs targetPort

NetworkPolicy rules apply to the traffic's destination port as evaluated by the networking implementation.

Do not automatically copy a Service's `port` or `targetPort` into a policy without understanding the traffic path and any translation involved.

## 12. DNS and Egress NetworkPolicies

This is an especially important practical topic.

When you create a default-deny egress policy, Pods may lose DNS resolution.

For example:

```bash
nslookup kubernetes.default
```

It may fail because DNS traffic is blocked.

To allow DNS egress, create a policy allowing UDP and TCP port 53 to the cluster DNS Pods.

Example:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-dns
  namespace: production

spec:
  podSelector: {}

  policyTypes:
    - Egress

  egress:
    - to:
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: kube-system
          podSelector:
            matchLabels:
              k8s-app: kube-dns

      ports:
        - protocol: UDP
          port: 53

        - protocol: TCP
          port: 53
```

This example assumes the cluster DNS Pods are labelled `k8s-app=kube-dns` in `kube-system`.

Verify your actual DNS Pod labels first:

```bash
kubectl get pods -n kube-system --show-labels
```

Some distributions use different labels or DNS arrangements.

### Why allow both UDP and TCP?

DNS commonly uses UDP, but TCP is also used in situations such as large responses and fallback behavior.

Allowing both makes the rule more complete.

## 13. NetworkPolicy for a Three-Tier Application

Consider this architecture:

```text
                 Frontend
                    |
                    | TCP 8080
                    v
                  Backend
                    |
                    | TCP 3306
                    v
                 Database
```

Requirements:

1. Frontend can communicate with Backend on TCP 8080.
2. Backend can communicate with Database on TCP 3306.
3. Frontend cannot directly communicate with Database.
4. Database should not accept arbitrary incoming connections.
5. Other traffic should be denied where not explicitly allowed.

We can implement this using default-deny policies and targeted allow rules.

### Backend ingress

Allow only frontend Pods to access backend on port 8080.

### Database ingress

Allow only backend Pods to access database on port 3306.

### Egress controls

If default-deny egress is enabled, frontend, backend and database Pods need appropriate egress rules for their required connections.

For example:

- Frontend egress to backend.
- Backend egress to database.
- DNS egress to cluster DNS.

Remember that ingress and egress are separate controls.

## 14. NetworkPolicy and CNI Plugins

NetworkPolicy is a Kubernetes API specification.

The actual traffic enforcement is performed by the cluster networking implementation.

Examples of networking solutions that support NetworkPolicy include:

- Calico.
- Cilium.
- Antrea.
- Other compatible CNI implementations.

Not every CNI implementation supports NetworkPolicy enforcement.

### What happens if CNI does not support NetworkPolicy?

Kubernetes may still accept and store NetworkPolicy objects.

However, the rules may have no effect on actual network traffic.

This can create a dangerous false sense of security.

### Check your CNI

Inspect system Pods:

```bash
kubectl get pods -n kube-system
```

Look for your networking components.

For Calico:

```bash
kubectl get pods -n kube-system | grep calico
```

For Cilium:

```bash
kubectl get pods -n kube-system | grep cilium
```

For a kubeadm cluster, inspect the networking add-on you installed rather than assuming a specific CNI.

## 15. Important NetworkPolicy Limitations

Standard Kubernetes NetworkPolicy has some important limitations.

1. It is Pod-oriented, not a general firewall for every node process.
2. It does not provide a standard policy mechanism for filtering traffic to or from the node's own network namespace.
3. It does not provide a standard way to select Services directly.
4. It does not provide application-layer URL or HTTP path filtering.
5. It does not define a standard policy for all host-network traffic.
6. It does not automatically provide encryption.
7. It does not provide a standard way to express FQDN-based allow rules.
8. Its behavior for traffic involving Service NAT and external IPs can depend on the implementation.

For advanced requirements, implementations such as Cilium or Calico may provide additional policy features beyond the standard Kubernetes NetworkPolicy API.

## 16. Multiple NetworkPolicies

Multiple policies can select the same Pod.

Their allowed rules are additive for each direction.

Example:

```text
Policy A:
Allows frontend -> backend on TCP 8080

Policy B:
Allows monitoring -> backend on TCP 9090

Result:
Backend accepts both allowed traffic paths.
```

A default-deny policy does not cancel permissions granted by another policy.

This is important when designing and reviewing policy sets.

## 17. Troubleshooting NetworkPolicies

### Problem 1: Pod cannot communicate with another Pod

Check:

```bash
kubectl get networkpolicy -A
kubectl describe networkpolicy POLICY_NAME -n NAMESPACE
```

Check Pod labels:

```bash
kubectl get pods -n NAMESPACE --show-labels
```

Verify:

- Destination Pod is selected by the intended policy.
- Source selector matches the actual source Pod.
- Namespace selector matches namespace labels.
- Port and protocol are correct.
- The source Pod's egress is allowed if egress-isolated.
- The destination Pod's ingress is allowed if ingress-isolated.
- Your CNI enforces NetworkPolicy.

### Problem 2: DNS resolution fails

Check:

```bash
kubectl get pods -n kube-system
kubectl get pods -n kube-system --show-labels
```

Check whether egress policy allows DNS on UDP and TCP port 53.

Test from a Pod:

```bash
kubectl exec -it POD_NAME -n NAMESPACE -- nslookup kubernetes.default
```

### Problem 3: NetworkPolicy exists but traffic is still allowed

Possible reasons:

- CNI does not enforce NetworkPolicy.
- Policy selects the wrong Pods.
- An additional NetworkPolicy allows the traffic.
- The traffic does not traverse the path covered by the standard Pod policy model.
- The test is using an unexpected network path or address.

### Problem 4: NetworkPolicy blocks all application traffic

Possible reasons:

- Default-deny ingress or egress was applied.
- Required allow rules are missing.
- DNS egress is blocked.
- Required external API destinations are not allowed.
- A selector does not match the intended workload.

### Problem 5: Namespace selector does not work

Check namespace labels:

```bash
kubectl get namespaces --show-labels
```

Remember that namespace selectors use namespace labels, not Pod labels.

## 18. Production NetworkPolicy Best Practices

1. Start with an application communication diagram.
2. Identify required ingress and egress connections.
3. Use default-deny policies for sensitive namespaces where practical.
4. Add explicit allow rules for application dependencies.
5. Allow DNS when restricting egress.
6. Use specific Pod and namespace selectors.
7. Avoid overly broad CIDR ranges.
8. Test policies in a non-production environment.
9. Review all policies together because permissions are additive.
10. Validate actual network behavior, not just YAML creation.
11. Keep policy manifests in version control.
12. Monitor network connectivity after policy changes.
13. Understand CNI-specific behavior before relying on advanced filtering.
14. Use application-level authentication and encryption in addition to network isolation.

## 19. Practical Lab

The practical exercises in this repository build a simple network security environment.

### Lab 1: Create namespaces and Pods

Create frontend, backend and database namespaces and test connectivity.

### Lab 2: Default-deny ingress

Apply a default-deny ingress policy and observe that unsolicited inbound traffic is blocked.

### Lab 3: Frontend-to-backend access

Allow frontend Pods to access backend Pods on TCP 8080.

### Lab 4: Backend-to-database access

Allow backend Pods to access database Pods on TCP 3306.

### Lab 5: Default-deny egress

Block outbound connections and observe the impact on DNS and application communication.

### Lab 6: Allow DNS

Add an egress policy to permit DNS traffic to the cluster DNS Pods.

### Lab 7: Namespace isolation

Allow communication from a selected namespace while blocking other namespaces.

### Lab 8: IPBlock

Allow traffic to a specific external CIDR range.

### Lab 9: Monitoring access

Allow monitoring Pods to scrape selected application Pods on a monitoring port.

## 20. Interview Questions and Answers

### Beginner

**1. What is Kubernetes NetworkPolicy?**

NetworkPolicy is a Kubernetes resource that controls ingress and egress traffic for selected Pods. It helps restrict communication between workloads and implement network segmentation.

**2. What is ingress traffic?**

Ingress is incoming traffic to a Pod. For example, traffic from a frontend Pod to a backend Pod is ingress traffic from the backend Pod's perspective.

**3. What is egress traffic?**

Egress is outgoing traffic from a Pod. For example, traffic from a backend Pod to a database Pod is egress traffic from the backend Pod's perspective.

**4. What happens if no NetworkPolicy exists?**

Pods are non-isolated by default for ingress and egress, so communication is generally allowed unless another network control restricts it.

**5. What is a default-deny policy?**

It selects Pods and isolates them for a direction without defining any allow rules for that direction. As a result, that direction is denied by NetworkPolicy unless another applicable policy allows traffic.

**6. What is a Pod selector?**

A Pod selector identifies Pods using their labels. A NetworkPolicy uses it to determine which Pods it applies to.

**7. What is a namespace selector?**

A namespace selector selects namespaces using their labels. It can be used to allow traffic from or to Pods belonging to selected namespaces.

**8. What is the purpose of `policyTypes`?**

It specifies whether the policy isolates Pods for ingress, egress or both directions.

**9. What is the purpose of `ipBlock`?**

It specifies an IP CIDR range that can be used as a source or destination in NetworkPolicy rules.

**10. Does Kubernetes enforce NetworkPolicies by itself?**

The API stores NetworkPolicy objects, but enforcement requires a compatible networking implementation or CNI plugin.

### Intermediate

**11. What happens if two NetworkPolicies select the same Pod?**

Their allowed rules are additive for each direction. Traffic allowed by either applicable policy is permitted for that direction.

**12. What is the difference between PodSelector and NamespaceSelector?**

PodSelector selects Pods in the policy namespace when used at the policy's top level or in a peer without a namespace selector. NamespaceSelector selects Pods by selecting their namespaces. When both appear in the same peer, both conditions must match.

**13. What is the difference between AND and OR in NetworkPolicy selectors?**

Selectors combined in the same peer are AND conditions. Separate peer entries in the `from` or `to` list are OR alternatives.

**14. Why might DNS stop working after applying a default-deny egress policy?**

DNS requests are outbound traffic. If the policy blocks egress, Pods cannot reach DNS unless an appropriate DNS allow rule is added.

**15. Why should DNS rules allow both TCP and UDP port 53?**

DNS commonly uses UDP, but TCP is also used for large responses and other DNS operations. Allowing both avoids unnecessary resolution failures.

**16. Can NetworkPolicy control traffic based on an HTTP URL path?**

Standard Kubernetes NetworkPolicy works at the network and transport layers. It does not provide HTTP URL or path-based filtering. An application-aware gateway, proxy or extended CNI policy may be required.

**17. Can NetworkPolicy select a Kubernetes Service directly?**

No. Standard NetworkPolicy selects Pods and uses IP blocks, not Service objects. Policies generally control traffic to the selected backend Pods.

**18. Does a default-deny ingress policy block outgoing traffic?**

No. Ingress and egress isolation are independent. An ingress-only policy does not automatically restrict egress.

**19. If backend egress is allowed but database ingress is denied, will the connection work?**

No. If the database is ingress-isolated, its applicable ingress policies must allow the connection. Both sides' applicable isolation rules must permit the traffic.

**20. How do you check whether a NetworkPolicy selects the intended Pods?**

Inspect the Pod labels and the policy's `podSelector`:

```bash
kubectl get pods -n NAMESPACE --show-labels
kubectl describe networkpolicy POLICY_NAME -n NAMESPACE
```

### Advanced

**21. How would you implement a three-tier network architecture?**

I would use separate Pod labels for frontend, backend and database workloads. Then I would implement default-deny policies and allow only frontend-to-backend and backend-to-database communication on the required ports. I would also define required DNS and monitoring rules.

**22. Why might a NetworkPolicy object exist but traffic remain unrestricted?**

The CNI may not support or enforce NetworkPolicies. Other possibilities include incorrect selectors, another policy allowing the traffic, or a traffic path outside the standard Pod policy model.

**23. Are NetworkPolicy rules deny rules or allow rules?**

Standard Kubernetes NetworkPolicy expresses allowed traffic. Once a Pod is isolated for a direction, traffic not allowed by applicable policies is denied for that direction.

**24. What happens when multiple policies apply to one Pod?**

Their allowed traffic is combined additively for ingress and egress independently. A more restrictive policy does not negate an allow rule from another applicable policy.

**25. Can NetworkPolicy block traffic to the Kubernetes API server?**

It can restrict Pod egress to destinations according to the policy model, but the API server's address, routing and implementation behavior must be considered. Do not assume that a simple Pod selector covers all API-server paths.

**26. What is the difference between Kubernetes NetworkPolicy and a traditional firewall?**

NetworkPolicy is primarily a Pod-oriented ingress and egress control mechanism. Traditional firewalls can operate at broader network boundaries and may support additional features such as stateful filtering, host protection and application-aware inspection.

**27. Does NetworkPolicy encrypt Pod-to-Pod traffic?**

No. NetworkPolicy controls permitted communication; it does not provide encryption. Use TLS, service mesh security or other encryption mechanisms when confidentiality is required.

**28. Can you use FQDNs in standard NetworkPolicy rules?**

No. Standard NetworkPolicy does not provide FQDN-based rules. Some CNI products provide extended policy features for domain-based egress controls.

**29. How would you troubleshoot a connection that works before applying NetworkPolicy but fails afterward?**

I would inspect policies selecting the source and destination Pods, check ingress and egress isolation, validate labels and namespace selectors, verify ports and protocols, check DNS rules and review CNI enforcement and network events or logs.

**30. What is your approach to implementing NetworkPolicies in production?**

I would map the application's required communication first, introduce policies in a test environment, begin with controlled isolation, add explicit allow rules for application dependencies, validate DNS and monitoring, and test both allowed and denied connections before production rollout.

## 21. Command Cheat Sheet

| Task | Command |
|---|---|
| List all NetworkPolicies | `kubectl get networkpolicy -A` |
| List policies in namespace | `kubectl get netpol -n NS` |
| Describe policy | `kubectl describe netpol NAME -n NS` |
| Get Pod labels | `kubectl get pods -n NS --show-labels` |
| Get namespace labels | `kubectl get ns --show-labels` |
| Apply policy | `kubectl apply -f policy.yaml` |
| Delete policy | `kubectl delete -f policy.yaml` |
| List Pods with IPs | `kubectl get pods -o wide -n NS` |
| Inspect CNI Pods | `kubectl get pods -n kube-system` |
| Check DNS Pods | `kubectl get pods -n kube-system --show-labels` |
| View namespace policies | `kubectl get netpol -n NS -o yaml` |

## 22. Completion Checklist

- [ ] Understand Kubernetes networking fundamentals.
- [ ] Understand ingress and egress.
- [ ] Understand NetworkPolicy structure.
- [ ] Create a default-deny ingress policy.
- [ ] Create a default-deny egress policy.
- [ ] Create a default-deny all policy.
- [ ] Use Pod selectors.
- [ ] Use namespace selectors.
- [ ] Understand AND and OR selector behavior.
- [ ] Use IPBlock and CIDR rules.
- [ ] Restrict traffic using ports and protocols.
- [ ] Allow DNS traffic.
- [ ] Implement three-tier application isolation.
- [ ] Understand additive NetworkPolicy behavior.
- [ ] Verify that the CNI actually enforces policies.
- [ ] Troubleshoot blocked connectivity.

## 23. Key Takeaways

1. NetworkPolicy controls traffic to and from selected Pods.
2. Ingress means incoming traffic; egress means outgoing traffic.
3. Pods are non-isolated by default.
4. Default-deny policies isolate selected Pods.
5. Allow rules from multiple policies are additive.
6. Pod and namespace selectors are central to policy design.
7. DNS must be considered when restricting egress.
8. A compatible CNI is necessary for enforcement.
9. Standard NetworkPolicy does not provide application-layer filtering or encryption.
10. Always test real network traffic, not just successful manifest creation.

## Next Module

**Module 20 – Kubernetes Autoscaling**

Topics:

- Horizontal Pod Autoscaler (HPA).
- Vertical Pod Autoscaler (VPA).
- Cluster Autoscaler.
- Metrics Server.
- CPU and memory-based scaling.
- Custom and external metrics.
- Scaling behavior and stabilization.
- Practical autoscaling deployments.
- Production autoscaling strategies.