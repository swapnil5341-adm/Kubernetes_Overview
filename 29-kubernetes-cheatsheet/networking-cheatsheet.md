# Kubernetes Networking Cheatsheet

## 1. Kubernetes Networking Model

Kubernetes networking supports:

1. Pod-to-Pod communication.
2. Pod-to-Service communication.
3. External-to-Service communication.
4. DNS-based service discovery.

A CNI implementation provides Pod networking.

## 2. Service Types

| Type | Purpose |
|---|---|
| ClusterIP | Internal cluster access |
| NodePort | Exposes a port on nodes |
| LoadBalancer | External load balancer integration |
| ExternalName | DNS alias to external hostname |

## 3. Service DNS Format

```text
<service-name>.<namespace>.svc.cluster.local
```

Example:

```text
backend.production.svc.cluster.local
```

Short names can be resolved within the same namespace.

## 4. Important Commands

```bash
kubectl get svc -A
kubectl describe svc <service-name>
kubectl get endpointslices -A

kubectl get ingress -A
kubectl describe ingress <ingress-name>

kubectl get networkpolicy -A
```

## 5. Service Troubleshooting

Check:

```bash
kubectl get pods --show-labels
kubectl get svc
kubectl describe svc <service-name>
kubectl get endpointslices \
  -l kubernetes.io/service-name=<service-name>
```

Common problems:

- Selector mismatch.
- Pod not Ready.
- Wrong targetPort.
- Application listening on the wrong interface.
- NetworkPolicy blocking traffic.

## 6. DNS Troubleshooting

```bash
kubectl get pods -n kube-system
kubectl get svc -n kube-system
```

Run a DNS test:

```bash
kubectl run dns-test \
  --image=busybox:stable \
  --restart=Never \
  --command -- sleep 3600

kubectl exec dns-test -- nslookup kubernetes.default

kubectl delete pod dns-test
```

## 7. Ingress

Ingress handles HTTP/HTTPS routing based on host and path rules.

Example:

```text
app.example.com       -> frontend-service
api.example.com       -> backend-service
```

Remember:

- Ingress resource defines routing.
- Ingress Controller implements routing.
- DNS must resolve to the controller's reachable address.
- TLS configuration is needed for HTTPS termination.

## 8. NetworkPolicy

NetworkPolicy can restrict ingress and egress traffic.

Useful fields:

- `podSelector`
- `policyTypes`
- `ingress`
- `egress`
- `namespaceSelector`
- `ipBlock`

Remember that NetworkPolicy enforcement depends on CNI support.

## 9. Important Networking Concepts

| Concept | Description |
|---|---|
| Pod IP | IP assigned to a Pod |
| ClusterIP | Virtual Service IP |
| NodePort | Port exposed on cluster nodes |
| CNI | Container networking integration |
| CoreDNS | Kubernetes DNS service |
| EndpointSlice | Stores Service endpoint information |
| Ingress | HTTP/HTTPS routing resource |
| NetworkPolicy | Pod traffic restrictions |
| kube-proxy | Service networking implementation in many clusters |

## 10. Troubleshooting Traffic Flow

Follow this sequence:

```text
Client
  |
  v
Ingress / LoadBalancer
  |
  v
Service
  |
  v
EndpointSlice
  |
  v
Ready Pod
  |
  v
Application Container
```

At every layer verify that the configuration and connectivity are correct.

## 11. Port Terminology

- `containerPort`: Declares a container port in the Pod specification.
- `targetPort`: Port on the selected Pod that the Service forwards to.
- `port`: Service port.
- `nodePort`: Port exposed on cluster nodes for NodePort Services.

Declaring `containerPort` does not itself open a firewall or expose a container externally.
