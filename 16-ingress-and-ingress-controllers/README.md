# Module 16: Kubernetes Ingress and Ingress Controllers

## 1. Introduction

In Kubernetes, a Service provides a stable endpoint to access a group of Pods. However, exposing every application through a separate NodePort or LoadBalancer Service can become difficult to manage.

For example, imagine running three applications:

- `app.example.com` – frontend application
- `api.example.com` – backend API
- `admin.example.com` – admin dashboard

Instead of exposing each application independently, we can use an **Ingress** to route HTTP/HTTPS traffic to different Kubernetes Services based on hostname and URL path.

### What is Ingress?

Ingress is a Kubernetes API resource that manages external HTTP and HTTPS access to Services inside a cluster.

It supports capabilities such as:

- Host-based routing
- Path-based routing
- TLS termination
- Routing requests to different Services
- Centralized HTTP/HTTPS entry point

Ingress is not a Service type. It is a separate Kubernetes resource.

### What is an Ingress Controller?

An Ingress resource only defines routing rules. An Ingress Controller watches those resources and implements the rules using a reverse proxy, load balancer, or another supported networking implementation.

Examples of controllers include:

- Traefik
- F5 NGINX Ingress Controller
- HAProxy Kubernetes Ingress Controller
- Kong Ingress Controller
- Cloud-provider-specific controllers

**Important:** The community `ingress-nginx` controller was retired in March 2026. Do not select it for a new production deployment. Existing installations may continue to function, but they no longer receive security fixes or maintenance. This module uses Traefik for its practical lab.

## 2. Ingress Architecture

Typical request flow:

```text
                 Internet / Client
                         |
                         | HTTP / HTTPS
                         v
               External Load Balancer
                         |
                         v
                Ingress Controller
                    (Traefik)
                         |
                Reads Ingress rules
                         |
              +----------+----------+
              |                     |
        app.example.com        api.example.com
              |                     |
              v                     v
        frontend-service        api-service
              |                     |
              v                     v
         Frontend Pods           API Pods
```

The components have different responsibilities:

| Component | Responsibility |
|---|---|
| External Load Balancer | Provides an external network entry point |
| Ingress Controller | Processes requests and implements routing |
| Ingress Resource | Defines host, path, TLS and backend rules |
| Service | Provides a stable endpoint for backend Pods |
| Pods | Run the actual application |

The exact external traffic path depends on the cluster environment and controller configuration.

## 3. Ingress vs Service

| Feature | Service | Ingress |
|---|---|---|
| Purpose | Exposes a group of Pods | Routes HTTP/HTTPS traffic to Services |
| Main use | Internal or external connectivity | HTTP/HTTPS entry point |
| Layer | Primarily L4 networking | Layer 7 HTTP routing |
| Host-based routing | No native HTTP host routing | Yes |
| Path-based routing | No native HTTP path routing | Yes |
| TLS termination | Depends on implementation | Commonly supported by controller |
| Requires controller | Kubernetes Service implementation | Yes, an Ingress Controller |

Common Service types:

- ClusterIP: Internal cluster access.
- NodePort: Exposes a port on cluster nodes.
- LoadBalancer: Requests an external load balancer when supported by the environment.

Ingress commonly routes to ClusterIP Services.

## 4. Ingress API Structure

Ingress uses:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: example-ingress
spec:
  ingressClassName: traefik
  rules:
    - host: app.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: frontend-service
                port:
                  number: 80
```

Important fields:

| Field | Description |
|---|---|
| `apiVersion` | Ingress API version |
| `kind` | Must be Ingress |
| `metadata.name` | Resource name |
| `spec.ingressClassName` | Selects the IngressClass/controller |
| `rules` | Defines routing rules |
| `host` | Hostname to match |
| `paths` | URL paths to match |
| `pathType` | Defines how the path is matched |
| `backend.service.name` | Destination Service |
| `backend.service.port.number` | Destination Service port |

The backend Service must exist in the same namespace as the Ingress.

## 5. IngressClass

An IngressClass identifies which controller should implement an Ingress.

Check existing classes:

```bash
kubectl get ingressclass
kubectl describe ingressclass traefik
```

An Ingress can reference a class:

```yaml
spec:
  ingressClassName: traefik
```

If multiple controllers are installed, the class helps ensure the intended controller handles the resource.

Avoid relying on an implicit default class in a cluster with multiple controllers. Explicitly set `ingressClassName` in your application manifests.

## 6. Path Types

Kubernetes supports three path types.

### Prefix

Matches a URL path by path elements.

```yaml
path: /api
pathType: Prefix
```

Examples:

| Request | Match |
|---|---|
| `/api` | Yes |
| `/api/users` | Yes |
| `/api/v1/orders` | Yes |
| `/apiv2` | No |

### Exact

Matches the complete path exactly.

```yaml
path: /login
pathType: Exact
```

`/login` matches, but `/login/` and `/login/user` do not.

### ImplementationSpecific

The matching behavior depends on the selected Ingress Controller.

```yaml
path: /custom
pathType: ImplementationSpecific
```

Prefer `Prefix` or `Exact` when portable behavior is important.

## 7. Host-Based Routing

Host-based routing sends requests to different Services depending on the HTTP Host header.

Example:

```yaml
spec:
  ingressClassName: traefik
  rules:
    - host: app.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: frontend-service
                port:
                  number: 80

    - host: api.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: api-service
                port:
                  number: 80
```

Both hostnames can use the same external entry point while routing to different Services.

The DNS records for these hostnames must resolve to the external address of the Ingress Controller.

## 8. Path-Based Routing

Path-based routing sends requests to different Services based on the URL path.

Example:

```yaml
spec:
  ingressClassName: traefik
  rules:
    - host: example.com
      http:
        paths:
          - path: /api
            pathType: Prefix
            backend:
              service:
                name: api-service
                port:
                  number: 80

          - path: /
            pathType: Prefix
            backend:
              service:
                name: frontend-service
                port:
                  number: 80
```

Examples:

| URL | Backend |
|---|---|
| `example.com/` | frontend-service |
| `example.com/products` | frontend-service |
| `example.com/api` | api-service |
| `example.com/api/users` | api-service |

The controller evaluates matching rules according to the Ingress specification and its implementation.

**Important:** Standard Ingress path routing does not automatically remove a matched path prefix. For example, a request to `/api/users` may reach the backend with `/api/users` still in its path. Rewriting requires controller-specific configuration.

## 9. TLS and HTTPS

Ingress Controllers can terminate TLS and forward traffic to backend Services.

TLS termination means:

1. The client connects to the controller over HTTPS.
2. The controller presents a certificate.
3. The controller decrypts the request.
4. The controller forwards the request to the backend Service.

Kubernetes commonly stores the certificate and private key in a TLS Secret.

Create a TLS Secret:

```bash
kubectl create secret tls app-tls \
  --cert=tls.crt \
  --key=tls.key \
  -n ingress-lab
```

Reference it in an Ingress:

```yaml
spec:
  tls:
    - hosts:
        - app.example.com
      secretName: app-tls
```

The Secret must be in the same namespace as the Ingress.

For production, use a trusted certificate issued by an approved CA. cert-manager can automate certificate issuance and renewal with supported issuers.

A self-signed certificate is useful for a local lab but will generate browser trust warnings.

## 10. Installing an Ingress Controller

For this module, we use Traefik.

Prerequisites:

- A working Kubernetes cluster
- `kubectl`
- Helm 3
- Network access to retrieve the chart and container images

Add the official Traefik chart repository:

```bash
helm repo add traefik https://traefik.github.io/charts
helm repo update
```

Install Traefik in its own namespace:

```bash
helm upgrade --install traefik traefik/traefik \
  --namespace traefik \
  --create-namespace \
  --wait
```

Verify:

```bash
kubectl get pods -n traefik
kubectl get svc -n traefik
kubectl get ingressclass
helm list -n traefik
```

Check that the controller is running and identify its Service type and exposed ports.

The external access method depends on the cluster:

- Cloud cluster: A LoadBalancer Service may receive a cloud load balancer.
- Minikube: Use a supported tunnel or local access method.
- kind: Configure host port mappings or use an appropriate local exposure method.
- Single-node VM: Configure a suitable node-level or external load-balancing path and firewall rules.

A `LoadBalancer` Service may remain pending if the environment has no load-balancer implementation.

### Port-forward for a simple local test

If the controller Service exposes port 80:

```bash
kubectl port-forward -n traefik \
  svc/traefik 8080:80
```

Keep this command running in a terminal. In another terminal, send a request to `localhost:8080` with the hostname expected by your Ingress rule.

## 11. Practical Lab

We will deploy two Nginx applications and expose them through Traefik.

### Step 1: Create namespace

```bash
kubectl apply -f manifests/namespace.yaml
```

### Step 2: Deploy applications and Services

```bash
kubectl apply -f manifests/deployment.yaml
kubectl apply -f manifests/clusterip-service.yaml
```

Verify:

```bash
kubectl get deployments -n ingress-lab
kubectl get pods -n ingress-lab
kubectl get svc -n ingress-lab
```

### Step 3: Apply basic Ingress

```bash
kubectl apply -f manifests/ingress.yaml
```

Verify:

```bash
kubectl get ingress -n ingress-lab
kubectl describe ingress app-ingress -n ingress-lab
```

### Step 4: Test host-based routing

With the Traefik port-forward running:

```bash
curl -H "Host: app.local.test" http://127.0.0.1:8080/
curl -H "Host: api.local.test" http://127.0.0.1:8080/
```

The requests should reach their respective backend applications.

For a browser-based test, add appropriate hostname entries to your local hosts file, pointing those hostnames to the address through which you access the controller.

### Step 5: Test path-based routing

```bash
kubectl apply -f manifests/ingress-path-based.yaml

curl -H "Host: app.local.test" \
  http://127.0.0.1:8080/

curl -H "Host: app.local.test" \
  http://127.0.0.1:8080/api
```

The two paths should route to the configured Services.

### Step 6: Test TLS

Generate a temporary self-signed certificate:

```bash
openssl req -x509 -nodes -days 365 \
  -newkey rsa:2048 \
  -keyout tls.key \
  -out tls.crt \
  -subj "/CN=secure.local.test"
```

Create the Secret:

```bash
kubectl create secret tls app-tls \
  --cert=tls.crt \
  --key=tls.key \
  -n ingress-lab
```

Apply the TLS Ingress:

```bash
kubectl apply -f manifests/ingress-tls.yaml
```

Test using the appropriate HTTPS entry point and certificate configuration. A self-signed certificate is expected to fail normal trust validation; use `curl -k` only for this lab.

```bash
curl -k --resolve secure.local.test:8443:127.0.0.1 \
  https://secure.local.test:8443/
```

For this exact command, first create a port-forward from the Traefik HTTPS Service port to local port `8443`.

## 12. Useful Ingress Commands

```bash
# List Ingress resources
kubectl get ingress -A

# Describe an Ingress
kubectl describe ingress app-ingress -n ingress-lab

# List Ingress classes
kubectl get ingressclass

# Describe an IngressClass
kubectl describe ingressclass traefik

# List Services
kubectl get svc -n ingress-lab

# List endpoints
kubectl get endpoints -n ingress-lab

# List EndpointSlices
kubectl get endpointslices -n ingress-lab

# Check controller Pods
kubectl get pods -n traefik

# Controller logs
kubectl logs -n traefik deployment/traefik

# Follow controller logs
kubectl logs -n traefik deployment/traefik -f

# Inspect TLS Secret
kubectl describe secret app-tls -n ingress-lab
```

## 13. Troubleshooting

### Problem 1: Ingress has no address

Possible causes:

- Controller Service is not exposed externally.
- Cloud load balancer provisioning is pending.
- The environment does not provide a LoadBalancer implementation.
- Controller installation is incomplete.

Check:

```bash
kubectl get svc -n traefik
kubectl get pods -n traefik
kubectl describe svc traefik -n traefik
```

### Problem 2: Ingress returns 404

Possible causes:

- Host header does not match.
- URL path does not match.
- Wrong IngressClass.
- Controller is not watching the Ingress.
- Controller-specific routing configuration is missing.

Check:

```bash
kubectl describe ingress -n ingress-lab
kubectl get ingressclass
kubectl logs -n traefik deployment/traefik
```

### Problem 3: Ingress returns 503 or 502

Possible causes:

- Backend Service has no ready endpoints.
- Service selector does not match Pod labels.
- Service port is incorrect.
- Application is not listening on the expected target port.
- Controller cannot reach the backend.

Check:

```bash
kubectl get svc -n ingress-lab
kubectl get endpointslices -n ingress-lab
kubectl get pods -n ingress-lab --show-labels
kubectl describe svc frontend-service -n ingress-lab
```

### Problem 4: TLS certificate error

Possible causes:

- Secret does not exist.
- Secret is not in the Ingress namespace.
- Secret is not of type `kubernetes.io/tls`.
- Certificate does not cover the requested hostname.
- The client does not trust the issuing CA.

Check:

```bash
kubectl get secret app-tls -n ingress-lab
kubectl describe ingress -n ingress-lab
```

### Problem 5: Ingress resource is ignored

Possible causes:

- `ingressClassName` does not match an installed IngressClass.
- Controller is configured to watch a different class.
- Controller is not healthy.
- Ingress has invalid or unsupported configuration.

Check:

```bash
kubectl get ingressclass
kubectl describe ingress app-ingress -n ingress-lab
kubectl logs -n traefik deployment/traefik
```

## 14. Ingress Security Best Practices

- Use HTTPS for public application traffic.
- Use certificates issued by a trusted CA in production.
- Keep the Ingress Controller updated.
- Restrict access to administrative endpoints and dashboards.
- Avoid exposing internal Services unnecessarily.
- Apply NetworkPolicies where supported by the CNI.
- Use RBAC to control who can create or modify Ingress resources.
- Validate controller-specific annotations and configuration.
- Avoid putting credentials or private keys directly into YAML committed to Git.
- Monitor controller logs, request rates, latency and error responses.
- Review controller-specific security advisories and supported versions.

## 15. Ingress vs Gateway API

Ingress is stable, but its API is frozen. Gateway API is the modern Kubernetes project direction for more expressive traffic management.

| Feature | Ingress | Gateway API |
|---|---|---|
| Main resources | Ingress, IngressClass | GatewayClass, Gateway, HTTPRoute and others |
| Routing | Basic host and path rules | More expressive routing |
| Role separation | Limited | Designed for infrastructure and application role separation |
| Extensibility | Controller-specific annotations | Structured API resources and extension points |
| API evolution | Frozen | Actively developed |

Gateway API does not automatically exist in every Kubernetes cluster. It requires the relevant CRDs and a compatible implementation.

Learn Ingress because it remains widely encountered in existing clusters, but understand Gateway API for new platform designs.

## 16. Interview Questions and Answers

### Beginner

**1. What is Kubernetes Ingress?**

Ingress is a Kubernetes API resource that defines rules for routing external HTTP and HTTPS traffic to Services inside a cluster. It supports host-based routing, path-based routing and TLS configuration.

**2. What is an Ingress Controller?**

An Ingress Controller is the component that watches Ingress resources and implements their routing rules. It commonly uses a reverse proxy or load balancer to route incoming requests to backend Services.

**3. Does creating an Ingress resource automatically expose an application?**

No. A working Ingress Controller must be installed and configured. The controller also needs a reachable network entry point.

**4. What is the difference between Ingress and Service?**

A Service provides a stable network endpoint for Pods. Ingress provides HTTP/HTTPS routing rules that direct external requests to Services.

**5. Which API version is used for modern Ingress resources?**

`networking.k8s.io/v1`.

**6. What is IngressClass?**

IngressClass identifies the controller implementation that should handle an Ingress. The Ingress references it through `spec.ingressClassName`.

**7. What is host-based routing?**

It routes requests according to the hostname. For example, `app.example.com` can route to a frontend Service while `api.example.com` routes to an API Service.

**8. What is path-based routing?**

It routes requests according to the URL path. For example, `/api` can route to an API Service while `/` routes to a frontend Service.

**9. What are the supported Ingress path types?**

`Prefix`, `Exact` and `ImplementationSpecific`.

**10. Can Ingress expose TCP or UDP services directly?**

The standard Ingress API is designed for HTTP and HTTPS. Other protocols generally require a Service such as NodePort or LoadBalancer, or controller-specific capabilities.

### Intermediate

**11. What is TLS termination in Ingress?**

TLS termination occurs when the Ingress Controller receives an HTTPS connection, presents a certificate, decrypts the traffic and forwards the request to the backend according to its configuration.

**12. Where should the TLS Secret be created?**

In the same namespace as the Ingress resource that references it.

**13. What is the difference between Prefix and Exact path types?**

Prefix matches a path prefix on path-element boundaries. Exact matches the complete path, including case.

**14. What happens if the backend Service does not have ready endpoints?**

The controller has no ready backend Pod to route to. Depending on the controller, the client may receive an error such as 503.

**15. Can multiple Ingress resources use the same hostname?**

Yes. Controllers may combine compatible rules, but overlapping host/path rules and conflicting configuration can behave differently across implementations. Design rules carefully and inspect the controller's behavior.

**16. Does Ingress automatically rewrite `/api/users` to `/users`?**

No. Standard Ingress routing does not define automatic prefix removal. Rewriting is generally configured through controller-specific features or another routing API.

**17. What is the role of DNS in Ingress?**

DNS resolves the application hostname to the external address of the Ingress Controller or its load balancer. The controller then uses the HTTP Host header and path to select a backend.

**18. What is a default backend?**

A default backend handles requests that do not match the configured host or path rules, if one is configured. Otherwise, unmatched request behavior depends on the controller.

**19. Can we use multiple Ingress Controllers in one cluster?**

Yes. Different controllers can serve different IngressClasses. Each Ingress should reference the intended class.

**20. Why might an Ingress return 404 even when its resource exists?**

The hostname or path may not match, the wrong controller may be handling it, or the controller may not have accepted the resource.

### Advanced

**21. Explain the request flow from a client to a Kubernetes Pod through Ingress.**

The client resolves the hostname through DNS and connects to the external entry point. The request reaches the Ingress Controller, which evaluates its routing configuration and forwards the request to a backend Service. The Service directs traffic to an eligible Pod endpoint.

**22. What is the difference between Ingress and an API Gateway?**

Ingress provides standard Kubernetes HTTP/HTTPS routing. An API Gateway commonly offers additional API-focused capabilities such as authentication, rate limiting, request transformation, API keys and analytics. Some Ingress Controllers provide some of these capabilities through extensions.

**23. What is the difference between Ingress and Gateway API?**

Ingress offers a relatively simple, frozen API for HTTP/HTTPS routing. Gateway API introduces more expressive resources and clearer role separation between infrastructure providers and application teams.

**24. Why is ingress-nginx no longer recommended for new deployments?**

The community Kubernetes ingress-nginx project was retired in March 2026. It no longer receives releases, bug fixes or security updates. New deployments should use a maintained alternative or a suitable Gateway API implementation.

**25. How would you troubleshoot an Ingress returning 502 or 503?**

I would verify the Ingress rule and class, inspect the backend Service and EndpointSlices, check Pod readiness, confirm Service ports and target ports, and inspect controller logs. I would also test backend connectivity from inside the cluster.

**26. How would you expose multiple microservices using one Ingress Controller?**

I would create a ClusterIP Service for each application and configure host-based or path-based Ingress rules that route to the appropriate Service. DNS records would point the application hostnames to the controller's external endpoint.

**27. What is the difference between TLS passthrough and TLS termination?**

With TLS termination, the controller decrypts HTTPS traffic and handles the certificate. With TLS passthrough, encrypted traffic is forwarded without the controller terminating the TLS session. Passthrough is not a standard Ingress API capability and depends on controller-specific support.

**28. How would you secure a production Ingress setup?**

I would use trusted TLS certificates, restrict administrative access, maintain the controller, apply appropriate RBAC and NetworkPolicies, avoid unnecessary exposure, validate controller-specific configuration, and monitor access and error logs.

**29. Does Ingress replace a LoadBalancer Service?**

Not completely. Ingress defines HTTP/HTTPS routing, while a LoadBalancer Service can provide the external network entry point for the controller. They often work together.

**30. What would you consider when selecting an Ingress Controller?**

I would evaluate maintenance status, security history, Kubernetes compatibility, Gateway API support, observability, TLS automation, performance, operational complexity, cloud integration and the organization's support requirements.

## 17. Completion Checklist

- [ ] Understand Ingress and Ingress Controller.
- [ ] Understand the difference between Service and Ingress.
- [ ] Understand IngressClass.
- [ ] Understand Prefix, Exact and ImplementationSpecific.
- [ ] Install Traefik using Helm.
- [ ] Deploy frontend and API applications.
- [ ] Configure host-based routing.
- [ ] Configure path-based routing.
- [ ] Configure TLS using a Kubernetes Secret.
- [ ] Test routing using curl.
- [ ] Inspect controller logs.
- [ ] Troubleshoot 404, 502, 503 and TLS errors.
- [ ] Understand the direction of Gateway API.

## 18. Key Takeaways

1. Ingress is a Kubernetes API resource, not a controller.
2. An Ingress Controller is required to implement Ingress rules.
3. Ingress routes HTTP/HTTPS traffic to Kubernetes Services.
4. Host-based and path-based routing are core capabilities.
5. TLS certificates are commonly stored in Kubernetes Secrets.
6. Ingress is not a replacement for every Service type.
7. The community ingress-nginx project is retired; choose a maintained implementation.
8. Gateway API is the recommended direction for more advanced new traffic-management designs.

## Next Module

**Module 17 – To be confirmed:** Scheduling and Node Management was mentioned earlier, but the final numbering note also repeated Health Checks and Probes, which we already completed as Module 13. Confirm the intended Module 17 before we continue.