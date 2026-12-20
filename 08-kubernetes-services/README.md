# 08 - Kubernetes Services

## Overview

A Kubernetes Service is an abstraction that provides a stable network endpoint to access a group of Pods.

Pods are temporary resources. They can be deleted, recreated, rescheduled, or scaled up and down. Their IP addresses can change during these operations.

A Service solves this problem by providing:
- A stable virtual IP address.
- A stable DNS name.
- Load distribution across selected backend Pods.
- A consistent way for applications to communicate.
- Different exposure methods for internal and external traffic.

### What we will learn

- What Kubernetes Services are and why they are needed.
- How Services communicate with Pods.
- Service selectors and labels.
- ClusterIP.
- NodePort.
- LoadBalancer.
- ExternalName.
- Headless Services.
- Service ports, targetPort, and nodePort.
- Kubernetes DNS and service discovery.
- EndpointSlices.
- Service troubleshooting.
- Practical service deployment and testing.

---

## 1. Why do we need Kubernetes Services?

Imagine you have deployed an Nginx application using a Deployment with three replicas.

```text
                  Kubernetes Cluster
                         |
                    Deployment
                         |
                 3 Nginx Pods
                /     |      \
               /      |       \
          Pod 1      Pod 2     Pod 3
          IP:        IP:       IP:
          10.0.1.5   10.0.1.6  10.0.1.7
```

Suppose another application needs to communicate with these Pods.

If it directly uses Pod IP addresses, it creates a problem:
- Pod 1 may be deleted.
- Kubernetes may create a replacement Pod.
- The replacement Pod may receive a different IP.
- The application may still try to communicate with the old IP.

This is where a Service helps.

A Service provides a stable virtual IP and DNS name. It selects matching Pods and directs traffic to the available backend endpoints.

### Architecture with Service

```text
                Kubernetes Cluster
                       |
                 Nginx Service
                 10.96.10.100
                       |
                Service Selector
                       |
             ___________________
            |         |         |
            |         |         |
          Pod 1     Pod 2     Pod 3
          Nginx     Nginx     Nginx
```

The application communicates with the Service instead of maintaining individual Pod IP addresses.

### Important

A Service does not normally create Pods. It discovers matching Pods through labels and selectors and maintains the corresponding backend endpoints.

---

## 2. How does a Kubernetes Service work?

A Service uses labels and selectors to identify the Pods that should receive traffic.

Consider this Pod label:

```yaml
metadata:
  labels:
    app: nginx
```

The Service selector must match that label:

```yaml
spec:
  selector:
    app: nginx
```

When a matching Pod becomes available, Kubernetes updates the Service's EndpointSlices to represent the backend endpoints.

### Traffic flow

```text
          Client Application
                  |
                  |
            Service IP
                  |
                  |
           Service Selector
                  |
                  |
             EndpointSlice
                  |
          ________|________
         |        |        |
         |        |        |
       Pod 1    Pod 2    Pod 3
```

The Service provides a stable endpoint while the backend Pod membership can change.

### What is EndpointSlice?

EndpointSlice is a Kubernetes API resource that tracks network endpoints associated with a Service.

It contains information such as:
- Backend IP addresses.
- Ports.
- Endpoint readiness.
- Node association.
- Endpoint conditions.

Inspect EndpointSlices:

```bash
kubectl get endpointslices
```

For a particular Service:

```bash
kubectl get endpointslices \
  -l kubernetes.io/service-name=nginx-service
```

You can also inspect the older Endpoints resource:

```bash
kubectl get endpoints
```

EndpointSlices are the modern scalable mechanism for tracking Service backends.

---

## 3. Types of Kubernetes Services

Kubernetes provides four primary Service types:

| Service Type | Purpose | Typical Use Case |
|---|---|---|
| ClusterIP | Exposes Service inside the cluster | Internal application communication |
| NodePort | Exposes Service through a port on each node | Development, testing, external access |
| LoadBalancer | Exposes Service through an external load balancer | Production external access |
| ExternalName | Maps a Service DNS name to an external DNS name | Accessing external services through Kubernetes DNS |

Kubernetes also supports Headless Services, which are configured using `clusterIP: None`.

---

## 4. ClusterIP Service

ClusterIP is the default Service type in Kubernetes.

It exposes an application using an internal virtual IP address accessible from within the cluster.

It is generally not directly accessible from outside the cluster.

### Architecture

```text
             Kubernetes Cluster
                     |
               ClusterIP
              10.96.10.100
                     |
              Nginx Service
                     |
            _________________
           |        |        |
         Pod 1    Pod 2    Pod 3
```

### Use cases

- Frontend communicating with backend.
- Backend communicating with database.
- Internal microservices communication.
- Application-to-application communication.

### ClusterIP YAML

File: `manifests/clusterip.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-clusterip
  namespace: services-lab
spec:
  type: ClusterIP
  selector:
    app: nginx
  ports:
    - name: http
      protocol: TCP
      port: 80
      targetPort: 80
```

### Understanding the configuration

| Field | Meaning |
|---|---|
| type | Service type |
| selector | Identifies matching Pods |
| protocol | Network protocol |
| port | Port exposed by the Service |
| targetPort | Port on the backend Pod |

### Apply the Service

```bash
kubectl apply -f manifests/clusterip.yaml
```

Verify:

```bash
kubectl get services -n services-lab
```

Get detailed information:

```bash
kubectl describe service nginx-clusterip -n services-lab
```

Get the Service IP:

```bash
kubectl get service nginx-clusterip -n services-lab
```

### Test ClusterIP

Create a temporary client Pod:

```bash
kubectl run curl-client \
  --image=curlimages/curl:8.12.1 \
  -n services-lab \
  --restart=Never \
  -it --rm \
  -- sh
```

Inside the container:

```bash
curl http://nginx-clusterip
```

You should receive the Nginx welcome page HTML.

Exit the container:

```bash
exit
```

---

## 5. NodePort Service

NodePort exposes a Service through a port on every node in the Kubernetes cluster.

Traffic can reach the Service using:

```text
http://<Node-IP>:<NodePort>
```

The default NodePort allocation range is:

```text
30000 - 32767
```

The range can be changed through API server configuration.

### Architecture

```text
             External Client
                    |
                    |
              Node Public IP
                    |
                NodePort
                Port 30080
                    |
             Kubernetes Service
                    |
              ClusterIP
                    |
             _________________
            |        |        |
          Pod 1    Pod 2    Pod 3
```

### NodePort YAML

File: `manifests/nodeport.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-nodeport
  namespace: services-lab
spec:
  type: NodePort
  selector:
    app: nginx
  ports:
    - name: http
      protocol: TCP
      port: 80
      targetPort: 80
      nodePort: 30080
```

### Understanding NodePort configuration

| Field | Value | Meaning |
|---|---|---|
| port | 80 | Service port |
| targetPort | 80 | Backend container port |
| nodePort | 30080 | Port exposed on cluster nodes |

### Apply

```bash
kubectl apply -f manifests/nodeport.yaml
```

Verify:

```bash
kubectl get svc -n services-lab
```

Get node IP addresses:

```bash
kubectl get nodes -o wide
```

Test from a machine that can reach the node:

```bash
curl http://<NODE-IP>:30080
```

### AWS EC2 consideration

If your Kubernetes nodes run on AWS EC2, check:
- Security Group inbound rules.
- Network ACLs.
- Routing and reachability.
- Host firewall rules, if configured.

For a test, allow TCP port `30080` only from your trusted client IP rather than exposing it to the entire internet.

### Important

NodePort generally creates a corresponding ClusterIP Service as well. You can access the application through either the internal Service IP or the NodePort path.

---

## 6. LoadBalancer Service

LoadBalancer exposes an application through an external load balancer.

In cloud environments, Kubernetes can integrate with a cloud controller or load balancer controller to provision the external load balancer.

### Architecture

```text
              Internet
                  |
                  |
          External Load Balancer
                  |
                  |
           LoadBalancer Service
                  |
             ClusterIP
                  |
          _________________
         |        |        |
       Pod 1    Pod 2    Pod 3
```

### Use cases

- Public web applications.
- Public APIs.
- External access to applications.
- Production workloads that require cloud load balancer integration.

### LoadBalancer YAML

File: `manifests/loadbalancer.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-loadbalancer
  namespace: services-lab
spec:
  type: LoadBalancer
  selector:
    app: nginx
  ports:
    - name: http
      protocol: TCP
      port: 80
      targetPort: 80
```

### Apply

```bash
kubectl apply -f manifests/loadbalancer.yaml
```

Verify:

```bash
kubectl get services -n services-lab
```

Watch for the external address:

```bash
kubectl get svc nginx-loadbalancer -n services-lab -w
```

Once provisioned, test:

```bash
curl http://<EXTERNAL-IP>
```

### Important AWS consideration

On AWS, creating a LoadBalancer Service requires a compatible cloud integration or controller.

Depending on your cluster setup, this may involve AWS Load Balancer Controller or another supported load balancer integration.

A `LoadBalancer` Service does not guarantee that an external load balancer will appear automatically on every Kubernetes cluster.

On local clusters such as kind or Minikube, the external IP may remain pending unless an appropriate load balancer implementation is configured.

**Cost warning:** Cloud load balancers may incur charges. Delete the test LoadBalancer Service after the exercise and verify that the cloud load balancer has been removed.

---

## 7. ExternalName Service

ExternalName maps a Kubernetes Service DNS name to an external DNS name.

It does not create a proxy, ClusterIP, or load balancer for the external application.

It returns a DNS CNAME record pointing to the configured external hostname.

### Example use case

Suppose an application inside Kubernetes needs to access an external database:

```text
database.example.com
```

Instead of hardcoding that hostname throughout the application, you can create a Kubernetes Service alias.

### ExternalName YAML

File: `manifests/externalname.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: external-database
  namespace: services-lab
spec:
  type: ExternalName
  externalName: database.example.com
```

Apply:

```bash
kubectl apply -f manifests/externalname.yaml
```

Verify:

```bash
kubectl get svc external-database -n services-lab
```

From a Pod inside the cluster, the DNS name:

```text
external-database.services-lab.svc.cluster.local
```

resolves as an alias to:

```text
database.example.com
```

### Important

ExternalName is DNS aliasing, not traffic forwarding. The client must still be able to resolve and reach the external destination.

---

## 8. Headless Service

A Headless Service is a Service without a ClusterIP.

It is configured using:

```yaml
clusterIP: None
```

Unlike a normal ClusterIP Service, it does not provide a virtual IP for routing traffic to backend Pods.

Instead, DNS can return the IP addresses of the individual matching Pods.

### Architecture

Normal ClusterIP:

```text
          Service DNS
                |
             Service IP
                |
           Backend Pods
```

Headless Service:

```text
          Headless Service DNS
                   |
            _______________
           |       |       |
         Pod IP  Pod IP  Pod IP
```

### Use cases

- Stateful applications.
- Database clusters.
- Applications that need to discover individual Pod addresses.
- StatefulSets.

### Headless Service YAML

File: `manifests/headless.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-headless
  namespace: services-lab
spec:
  clusterIP: None
  selector:
    app: nginx
  ports:
    - name: http
      port: 80
      targetPort: 80
      protocol: TCP
```

Apply:

```bash
kubectl apply -f manifests/headless.yaml
```

Verify:

```bash
kubectl get svc nginx-headless -n services-lab
```

The ClusterIP should show `None`.

Test DNS from a Pod:

```bash
kubectl run dns-client \
  --image=busybox:1.36 \
  -n services-lab \
  --restart=Never \
  -it --rm \
  -- sh
```

Inside:

```bash
nslookup nginx-headless
```

Depending on DNS timing and the ready backend Pods, DNS should return their individual IP addresses.

---

## 9. Understanding Service Ports

One of the most important Kubernetes Service concepts is understanding the difference between `port`, `targetPort`, and `nodePort`.

Consider this configuration:

```yaml
ports:
  - port: 80
    targetPort: 8080
    nodePort: 30080
```

### Port

The port exposed by the Kubernetes Service.

Clients accessing the Service use this port.

### TargetPort

The destination port on the backend Pod.

The Service forwards traffic to this port.

### NodePort

The port exposed on each node for external access when using a NodePort Service.

### Traffic flow example

```text
         External Client
                |
                |
          Node IP:30080
                |
                |
          NodePort:30080
                |
                |
          Service Port:80
                |
                |
         TargetPort:8080
                |
                |
         Application Pod
```

### Port comparison

| Field | Example | Purpose |
|---|---|---|
| port | 80 | Service-facing port |
| targetPort | 8080 | Backend Pod port |
| nodePort | 30080 | Node-facing external port |

### Important note about containerPort

The `containerPort` field in a Pod specification documents the port a container is expected to use. It does not itself open a firewall port or make the application accessible.

The application must actually listen on the target port.

---

## 10. Kubernetes Service Discovery and DNS

Kubernetes provides internal DNS-based service discovery through CoreDNS in a typical cluster.

Applications can communicate with Services using DNS names rather than hardcoding IP addresses.

### Service DNS format

```text
<service-name>.<namespace>.svc.cluster.local
```

Example:

```text
nginx-clusterip.services-lab.svc.cluster.local
```

### Short DNS names

From a Pod in the same Namespace:

```bash
curl http://nginx-clusterip
```

From a different Namespace:

```bash
curl http://nginx-clusterip.services-lab
```

Fully qualified DNS name:

```bash
curl http://nginx-clusterip.services-lab.svc.cluster.local
```

### Why DNS is useful

Suppose a backend application needs to access a database Service.

Instead of configuring the database Pod IP:

```text
10.0.1.15
```

Configure the stable Service DNS name:

```text
mysql.database.svc.cluster.local
```

If the database Pods are replaced, the Service continues to provide a stable name.

### Check CoreDNS

```bash
kubectl get pods -n kube-system
```

Look for CoreDNS Pods.

Check their logs:

```bash
kubectl logs -n kube-system -l k8s-app=kube-dns
```

The exact labels can vary by installation. If the selector does not match, list the Pods and inspect their labels.

---

## 11. Service Load Distribution

A Service can distribute traffic among multiple backend endpoints.

For example, a Deployment with three replicas can be selected by one Service.

```text
              Client
                 |
                 |
           Nginx Service
                 |
        ___________________
       |         |         |
       |         |         |
     Pod 1     Pod 2     Pod 3
```

The actual packet handling is performed by the cluster's Service networking implementation.

Depending on the cluster, this may use:
- kube-proxy with iptables.
- kube-proxy with IPVS.
- An eBPF-based networking implementation.

### Important

Do not assume every Service implementation uses a traditional round-robin algorithm. Traffic distribution behavior depends on the networking implementation, connection tracking, and traffic patterns.

### Session Affinity

By default, Service traffic is not configured for ClientIP session affinity.

You can configure:

```yaml
spec:
  sessionAffinity: ClientIP
```

This attempts to direct traffic from the same client IP to the same backend endpoint for the configured session-affinity timeout.

It is not a replacement for proper application session management.

---

## 12. EndpointSlices and Endpoints

When a Service selects matching Pods, Kubernetes maintains backend endpoint information.

### View Services

```bash
kubectl get services -n services-lab
```

### View Endpoints

```bash
kubectl get endpoints -n services-lab
```

### View EndpointSlices

```bash
kubectl get endpointslices -n services-lab
```

### Describe EndpointSlice

```bash
kubectl describe endpointslice <endpoint-slice-name> -n services-lab
```

### Common issue: No endpoints

Suppose the Service exists, but the application is not reachable.

Check:

```bash
kubectl get svc nginx-clusterip -n services-lab
kubectl get pods -n services-lab --show-labels
kubectl get endpointslices -n services-lab
```

Possible reasons:
- Service selector does not match Pod labels.
- Pods are not Ready.
- Pods are not running.
- The targetPort is incorrect.
- Network connectivity is blocked.

---

## 13. Service Troubleshooting

### Problem 1: Service is created but application is not reachable

Check:

```bash
kubectl get svc -n services-lab
kubectl describe svc nginx-clusterip -n services-lab
```

Then verify the backend Pods:

```bash
kubectl get pods -n services-lab -o wide
```

### Problem 2: Service has no endpoints

Check:

```bash
kubectl get pods -n services-lab --show-labels
kubectl get endpoints nginx-clusterip -n services-lab
```

Compare the Pod labels with the Service selector.

### Problem 3: Incorrect targetPort

For example:

```yaml
ports:
  - port: 80
    targetPort: 8080
```

If the application listens on port 80 instead of 8080, the Service cannot deliver traffic successfully to the expected application port.

Check the application configuration and correct `targetPort`.

### Problem 4: NodePort is not accessible externally

Check:
- Node IP address.
- NodePort configuration.
- AWS Security Groups.
- Network ACLs.
- Routing.
- Host firewall.
- Pod and Service health.

### Problem 5: LoadBalancer external IP is pending

Check:

```bash
kubectl describe svc nginx-loadbalancer -n services-lab
kubectl get events -n services-lab
```

Verify that the cluster has a compatible cloud provider or load balancer controller.

### Problem 6: DNS resolution fails

Check:

```bash
kubectl get pods -n kube-system
kubectl get svc -n kube-system
```

Test DNS from a temporary Pod:

```bash
nslookup nginx-clusterip.services-lab.svc.cluster.local
```

### General troubleshooting sequence

```bash
# 1. Check Service
kubectl get svc -n services-lab

# 2. Describe Service
kubectl describe svc nginx-clusterip -n services-lab

# 3. Check backend Pods
kubectl get pods -n services-lab -o wide

# 4. Check labels
kubectl get pods -n services-lab --show-labels

# 5. Check EndpointSlices
kubectl get endpointslices -n services-lab

# 6. Check application logs
kubectl logs <pod-name> -n services-lab

# 7. Check namespace events
kubectl get events -n services-lab
```

---

## 14. Hands-on Practical Lab

### Scenario

You are working as a DevOps Engineer.

You have deployed an Nginx application with three replicas. Your requirement is to expose it using different Kubernetes Service types.

### Tasks

1. Create a Namespace called `services-lab`.
2. Deploy an Nginx application with three replicas.
3. Expose the application using ClusterIP.
4. Access the application from another Pod.
5. Create a NodePort Service.
6. Access the application using the Node IP and NodePort.
7. Create a LoadBalancer Service if your cluster supports it.
8. Create a Headless Service.
9. Create an ExternalName Service.
10. Inspect EndpointSlices.
11. Test DNS-based Service discovery.
12. Delete the test resources.

### Expected architecture

```text
                   Kubernetes Cluster
                          |
                     Nginx Deployment
                       Replicas: 3
                          |
              ____________|____________
             |            |            |
           Pod 1        Pod 2        Pod 3
             |            |            |
             |____________|____________|
                          |
                    Nginx Services
                          |
          ________________|________________
         |                |                |
      ClusterIP        NodePort       LoadBalancer
         |
    Internal Access
```

---

## 15. Kubernetes Services Interview Questions with Answers

### Q1. What is a Kubernetes Service?

**Answer:**

A Kubernetes Service is an abstraction that provides a stable network endpoint to access a group of Pods.

Pods are temporary and their IP addresses can change. A Service provides a stable IP and DNS name so applications can communicate without tracking individual Pod IP addresses.

### Q2. Why do we need Services in Kubernetes?

**Answer:**

We need Services because Pods are ephemeral. If a Pod is deleted and recreated, it may receive a different IP address.

A Service provides a stable endpoint and routes traffic to matching backend Pods.

### Q3. What are the different types of Kubernetes Services?

**Answer:**

The four primary Service types are:

1. ClusterIP – Internal cluster access.
2. NodePort – Exposes the Service through a port on each node.
3. LoadBalancer – Exposes the Service using an external load balancer.
4. ExternalName – Maps a Service DNS name to an external DNS name.

Kubernetes also supports Headless Services using `clusterIP: None`.

### Q4. What is ClusterIP?

**Answer:**

ClusterIP is the default Kubernetes Service type. It exposes an application through an internal virtual IP address accessible from within the cluster.

It is commonly used for internal communication between microservices.

### Q5. What is NodePort?

**Answer:**

NodePort exposes a Service through a static port on each node.

Clients can access the application using:

`http://<Node-IP>:<NodePort>`

The default NodePort range is 30000–32767.

### Q6. What is LoadBalancer Service?

**Answer:**

A LoadBalancer Service exposes an application through an external load balancer.

In supported cloud environments, Kubernetes integrates with a cloud provider or load balancer controller to provision the load balancer.

It is commonly used to expose public applications and APIs.

### Q7. What is ExternalName Service?

**Answer:**

ExternalName maps a Kubernetes Service DNS name to an external DNS hostname using a CNAME record.

It does not create a proxy or forward traffic itself. The client resolves the external hostname and connects to that destination.

### Q8. What is a Headless Service?

**Answer:**

A Headless Service is a Service configured with `clusterIP: None`.

It does not provide a virtual ClusterIP. Instead, DNS can return the individual IP addresses of matching backend Pods.

It is commonly used with StatefulSets and distributed applications.

### Q9. What is the difference between ClusterIP and NodePort?

**Answer:**

ClusterIP exposes an application internally using a virtual IP.

NodePort exposes the application through a port on each Kubernetes node and can be accessed using the node's IP address.

NodePort generally also creates a ClusterIP Service.

### Q10. What is the difference between NodePort and LoadBalancer?

**Answer:**

NodePort exposes a Service using a port on each node.

LoadBalancer provisions or integrates with an external load balancer, where supported, to provide external access.

LoadBalancer is generally more convenient for cloud-hosted public applications.

### Q11. What is the difference between port and targetPort?

**Answer:**

`port` is the port exposed by the Service.

`targetPort` is the port on the backend Pod to which the Service forwards traffic.

For example, a Service can expose port 80 and forward traffic to a container listening on port 8080.

### Q12. What is nodePort?

**Answer:**

`nodePort` is the port exposed on each node for a NodePort Service.

For example, clients can access:

`http://<Node-IP>:30080`

The default allocation range is 30000–32767.

### Q13. How does a Service identify its backend Pods?

**Answer:**

A Service uses label selectors to identify matching Pods.

For example, if the Service selector is `app: nginx`, it selects Pods with the matching label.

Kubernetes then maintains backend endpoint information through EndpointSlices.

### Q14. What happens if a Service selector does not match any Pod?

**Answer:**

The Service is created successfully, but it has no backend endpoints.

Traffic cannot reach the intended application because there are no matching Pods.

We can troubleshoot using:

```bash
kubectl get pods --show-labels
kubectl get endpointslices
```

### Q15. What are Endpoints and EndpointSlices?

**Answer:**

They represent the backend network endpoints associated with a Service.

EndpointSlices are the modern scalable mechanism for storing backend endpoint information. They contain IP addresses, ports, and endpoint conditions.

### Q16. How does Service discovery work in Kubernetes?

**Answer:**

Kubernetes uses cluster DNS, typically CoreDNS, to provide DNS records for Services.

Applications can access Services using DNS names instead of hardcoding Service IP addresses.

For example:

`nginx.services-lab.svc.cluster.local`

### Q17. What is the full DNS format of a Kubernetes Service?

**Answer:**

The standard Service DNS format is:

`<service-name>.<namespace>.svc.cluster.local`

For example:

`mysql.database.svc.cluster.local`

### Q18. How does Kubernetes distribute traffic across Pods?

**Answer:**

The Service networking implementation directs traffic to eligible backend endpoints.

This may be implemented using kube-proxy with iptables or IPVS, or through an eBPF-based networking solution.

Traffic distribution behavior depends on the implementation and connection patterns.

### Q19. Does a Kubernetes Service create Pods?

**Answer:**

No. A Service does not create or manage Pods.

A Deployment, StatefulSet, DaemonSet, Job, or another workload controller creates and manages Pods. The Service provides a stable endpoint to access matching Pods.

### Q20. What is sessionAffinity?

**Answer:**

SessionAffinity controls whether traffic from the same client IP should continue to reach the same backend endpoint.

Kubernetes supports `None` and `ClientIP`.

It can be useful for certain applications but should not replace proper application-level session management.

### Q21. Can a Service target Pods in another Namespace?

**Answer:**

A Service selector selects Pods in its own Namespace. It does not directly select Pods across multiple Namespaces.

For cross-Namespace communication, applications can use the DNS name of a Service in the destination Namespace.

### Q22. What happens when a Pod behind a Service is deleted?

**Answer:**

The workload controller may create a replacement Pod if the desired replica count requires it.

Kubernetes updates the Service's EndpointSlices as the matching backend Pods change.

Clients continue using the stable Service endpoint.

### Q23. What is the difference between containerPort and targetPort?

**Answer:**

`containerPort` is a field in the Pod specification that documents the container's expected listening port.

`targetPort` is configured in a Service and identifies the backend Pod port receiving Service traffic.

Defining `containerPort` alone does not expose the application.

### Q24. How do you troubleshoot a Service that is not working?

**Answer:**

I would follow this sequence:

1. Check whether the Service exists.
2. Describe the Service.
3. Check whether the selector matches Pod labels.
4. Verify that backend Pods are running and Ready.
5. Inspect EndpointSlices.
6. Verify the targetPort and application listening port.
7. Check DNS and network connectivity.
8. Review Pod logs and Kubernetes events.

Useful commands:

```bash
kubectl get svc
kubectl describe svc <service-name>
kubectl get pods --show-labels
kubectl get endpointslices
kubectl logs <pod-name>
```

### Q25. What is the difference between a Service and an Ingress?

**Answer:**

A Service provides network access to Pods, generally at Layer 4 for TCP and UDP traffic.

Ingress is an HTTP/HTTPS routing API that can route external web traffic to Services based on hostnames and paths.

Ingress requires an Ingress Controller to implement the routing.

For example:
- `example.com/api` can route to a backend Service.
- `example.com` can route to a frontend Service.

### Q26. Does a LoadBalancer Service always create an AWS load balancer?

**Answer:**

No. The cluster must have compatible cloud integration or a load balancer controller.

On AWS, this may involve an appropriate cloud provider integration or AWS Load Balancer Controller, depending on the configuration.

Without a compatible implementation, the external IP may remain pending.

### Q27. What is the purpose of `clusterIP: None`?

**Answer:**

It creates a Headless Service.

Instead of providing a virtual ClusterIP, DNS can return the individual IP addresses of matching Pods.

This is useful when applications need to discover and communicate with individual backend instances.

### Q28. Can multiple Services select the same Pods?

**Answer:**

Yes. Multiple Services can select the same Pods.

For example, the same Nginx Pods could be exposed through a ClusterIP Service and a NodePort Service.

Each Service provides a different network access method.

### Q29. What is the role of kube-proxy in Service networking?

**Answer:**

In clusters using kube-proxy, it watches Service and EndpointSlice changes and configures network rules to direct traffic to backend endpoints.

It can use iptables or IPVS modes.

Some Kubernetes networking implementations use eBPF and do not rely on kube-proxy.

### Q30. How would you expose a production application running in Kubernetes?

**Answer:**

The design depends on the application and infrastructure.

For a typical HTTP/HTTPS application, I would use:
- Deployment to manage application replicas.
- ClusterIP Service to expose Pods internally.
- Ingress Controller or Gateway API implementation for host- and path-based routing.
- A suitable external load balancer for internet-facing traffic.
- TLS termination and appropriate security controls.

For non-HTTP workloads, I would choose an appropriate LoadBalancer or NodePort design based on the network architecture.

---

## 16. Important Commands Cheat Sheet

```bash
# List Services
kubectl get services

# List Services across all Namespaces
kubectl get svc -A

# Create ClusterIP Service
kubectl expose deployment nginx --port=80 --target-port=80

# Create NodePort Service
kubectl expose deployment nginx --type=NodePort --port=80

# Describe Service
kubectl describe svc <service-name>

# Get Service IP
kubectl get svc <service-name>

# Get Endpoints
kubectl get endpoints

# Get EndpointSlices
kubectl get endpointslices

# List Pods with labels
kubectl get pods --show-labels

# Get Service YAML
kubectl get svc <service-name> -o yaml

# Delete Service
kubectl delete svc <service-name>

# Test Service using port-forward
kubectl port-forward svc/<service-name> 8080:80

# Check CoreDNS Pods
kubectl get pods -n kube-system

# Check Service DNS
nslookup <service-name>.<namespace>.svc.cluster.local

# View Service events
kubectl get events -n <namespace>
```

---

## Key Takeaways

- A Service provides a stable endpoint for accessing Pods.
- Services use selectors and labels to identify backend Pods.
- ClusterIP is used for internal communication.
- NodePort exposes applications through node IP addresses and ports.
- LoadBalancer integrates with external load balancer implementations.
- ExternalName provides DNS aliasing for external destinations.
- Headless Services expose individual backend Pod addresses through DNS.
- `port`, `targetPort`, and `nodePort` have different purposes.
- EndpointSlices maintain backend endpoint information.
- CoreDNS enables DNS-based Service discovery.
- Services do not create or manage Pods.