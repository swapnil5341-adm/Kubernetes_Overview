# Module 13 – Kubernetes Health Checks and Probes

## 1. Introduction

Kubernetes continuously monitors the state of Pods and containers.

However, Kubernetes cannot automatically understand whether your application is functioning correctly just because its container is running.

Consider an application container:

```text
Container Status: Running
Application Status: Unhealthy
```

The container process is still running, but the application might be stuck, unresponsive, or unable to serve requests.

This is where Kubernetes health checks come into the picture.

Kubernetes provides three primary probes:

| Probe | Purpose |
|---|---|
| Liveness | Determines whether a container should be restarted |
| Readiness | Determines whether a container should receive traffic |
| Startup | Determines whether the application has finished starting |

These probes help Kubernetes maintain application availability and recover from certain failures automatically.

---

# Part 1 – Understanding Kubernetes Probes

## 2. What is a Kubernetes Probe?

A probe is a periodic health check performed by the kubelet against a container.

The kubelet uses the result to decide whether the container is healthy, ready to serve traffic, or still starting.

### Basic architecture

```text
                  Kubernetes Control Plane
                            |
                            |
                         Kubelet
                            |
                     Runs Health Checks
                            |
                    +-------+-------+
                    |       |       |
                 Liveness Readiness Startup
                    |       |       |
                    +-------+-------+
                            |
                       Container
                            |
                       Application
```

The kubelet executes configured probes on containers running on its node.

## 3. Why do we need health checks?

Imagine you deploy a web application with three replicas.

```text
             Kubernetes Service
                      |
           +----------+----------+
           |          |          |
         Pod-1      Pod-2      Pod-3
           |          |          |
        Healthy    Healthy    Unhealthy
```

If Pod-3 becomes unhealthy, Kubernetes readiness checks can mark it not ready.

The Service then stops using that Pod as a normal traffic destination, assuming it is configured with the usual readiness-based endpoint behavior.

The application continues running in the other healthy Pods.

Without readiness checks, Kubernetes might send traffic to an application that is not ready to serve requests.

## 4. Liveness Probe

A Liveness Probe determines whether a container's application is still alive.

If the liveness probe repeatedly fails beyond its configured threshold, Kubernetes restarts the container.

### Example scenario

Suppose a Java application has become deadlocked.

The container process is still running, but the application cannot process requests.

```text
             Liveness Probe
                    |
              Health Check
                    |
             Application Status
                    |
             +------+------+
             |             |
           Healthy       Failed
             |             |
        Continue       Threshold
         Running        Exceeded
                           |
                    Container Restart
```

### Example YAML

```yaml
livenessProbe:
  httpGet:
    path: /health
    port: 8080
  initialDelaySeconds: 10
  periodSeconds: 10
  timeoutSeconds: 2
  failureThreshold: 3
```

### Explanation

| Field | Meaning |
|---|---|
| httpGet | Performs an HTTP request |
| path | Endpoint to check |
| port | Application port |
| initialDelaySeconds | Delay before the initial probe |
| periodSeconds | Interval between probes |
| timeoutSeconds | Maximum time allowed for a probe |
| failureThreshold | Consecutive failures required to mark the probe failed |

If three consecutive liveness checks fail, Kubernetes restarts the container.

Important: A failed liveness probe does not immediately restart the container. Kubernetes waits until the configured failure threshold is reached.

## 5. Readiness Probe

A Readiness Probe determines whether an application is ready to receive traffic.

If the readiness probe fails, Kubernetes marks the container as not ready.

The container is not restarted just because its readiness probe fails.

### Example scenario

Suppose an application needs 30 seconds to connect to its database and load configuration.

During this initialization period, it should not receive application traffic.

```text
                  Pod Started
                       |
                  Application
                   Starting
                       |
                Readiness Probe
                       |
                 +-----+-----+
                 |           |
              Not Ready    Ready
                 |           |
            No Normal     Service Can
            Service       Route Traffic
            Traffic
```

### Example YAML

```yaml
readinessProbe:
  httpGet:
    path: /ready
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 5
  timeoutSeconds: 2
  failureThreshold: 3
```

### Important points

- Readiness failure does not restart the container.
- The Pod is marked not ready for normal Service traffic.
- The readiness probe continues running.
- When the probe succeeds again, the Pod can become ready.

Readiness checks are particularly important for rolling deployments and applications that depend on external services.

## 6. Startup Probe

A Startup Probe determines whether an application has successfully started.

It is useful for applications that take a long time to initialize.

Examples:

- Java Spring Boot applications.
- Applications loading large configuration files.
- Applications performing database migrations during startup.
- Applications initializing caches.

### Example scenario

Suppose a Java application needs 90 seconds to start.

If the liveness probe starts checking too early, Kubernetes might restart the container before initialization finishes.

A Startup Probe solves this problem.

```text
                  Container Starts
                         |
                    Startup Probe
                         |
                  Application Loading
                         |
                  +------+------+
                  |             |
              Probe Fails     Probe Succeeds
                  |             |
              Keep Checking   Startup Complete
                                |
                      Liveness and Readiness
                         Probes Begin
```

### Example YAML

```yaml
startupProbe:
  httpGet:
    path: /startup
    port: 8080
  periodSeconds: 10
  failureThreshold: 18
```

This allows approximately three minutes of failed startup checks before the startup probe is considered failed, subject to probe execution timing.

### Important behavior

When a Startup Probe is configured, Kubernetes does not run the container's liveness and readiness probes until the startup probe succeeds.

If the startup probe fails beyond its configured threshold, the kubelet restarts the container.

## 7. Difference between Liveness, Readiness, and Startup

This is one of the most frequently asked Kubernetes interview questions.

| Feature | Liveness | Readiness | Startup |
|---|---|---|---|
| Purpose | Detect application failure | Detect traffic readiness | Detect successful startup |
| Failure action | Restart container | Mark container not ready | Restart container after threshold |
| Removes normal Service traffic | Usually through resulting readiness state during restart | Yes | Not ready until startup succeeds |
| Useful for | Deadlocks, stuck processes | Dependencies, initialization | Slow startup |
| Runs during startup | After startup probe succeeds, if configured | After startup probe succeeds, if configured | During startup |

### Remember this:

- Liveness: Should Kubernetes restart the container?
- Readiness: Should Kubernetes send traffic to the container?
- Startup: Has the application finished starting?

## 8. Probe execution methods

Kubernetes supports three primary probe mechanisms.

### A. HTTP GET probe

Kubernetes sends an HTTP GET request to the configured endpoint.

Example:

```yaml
livenessProbe:
  httpGet:
    path: /health
    port: 8080
```

A response status code from 200 through 399 is considered successful.

Use cases:

- Nginx
- Node.js applications
- Java Spring Boot
- REST APIs

### B. TCP Socket probe

Kubernetes attempts to establish a TCP connection to a specified port.

Example:

```yaml
livenessProbe:
  tcpSocket:
    port: 3306
  initialDelaySeconds: 10
  periodSeconds: 10
```

If the TCP connection succeeds, the probe succeeds.

Use cases:

- MySQL
- PostgreSQL
- Redis
- Applications that expose a TCP port but do not provide an HTTP health endpoint.

Important: A successful TCP connection does not prove that the application can successfully execute queries or serve valid requests.

### C. Exec probe

Kubernetes executes a command inside the container.

Example:

```yaml
livenessProbe:
  exec:
    command:
      - sh
      - -c
      - test -f /tmp/healthy
```

If the command exits with status code 0, the probe succeeds.

Otherwise, it fails.

Use cases:

- Custom shell scripts.
- File-based health checks.
- Application-specific health validation.

Exec probes should be lightweight because they execute processes inside containers.

## 9. Probe timing parameters

Understanding probe timing is important for production troubleshooting.

| Parameter | Description |
|---|---|
| initialDelaySeconds | Delay before the initial probe |
| periodSeconds | How frequently probes run |
| timeoutSeconds | Maximum duration of a probe |
| successThreshold | Consecutive successes required to mark a failed probe successful again |
| failureThreshold | Consecutive failures required to mark the probe failed |

### Example

```yaml
livenessProbe:
  httpGet:
    path: /health
    port: 8080

  initialDelaySeconds: 15
  periodSeconds: 10
  timeoutSeconds: 3
  successThreshold: 1
  failureThreshold: 3
```

Interpretation:

- Wait before starting checks.
- Check periodically.
- Each check has a timeout.
- Three consecutive failures cause the liveness probe to fail.

Important rules:

- `successThreshold` must be 1 for liveness and startup probes.
- `failureThreshold` must be at least 1.
- Probe timing is not an exact guarantee of the total time before a restart because probe execution, scheduling, and termination behavior also matter.

## 10. Startup Probe with Liveness and Readiness

In production, you may configure all three probes together.

Example:

```yaml
containers:
  - name: application
    image: my-application:1.0

    startupProbe:
      httpGet:
        path: /startup
        port: 8080
      periodSeconds: 10
      failureThreshold: 30

    livenessProbe:
      httpGet:
        path: /health
        port: 8080
      periodSeconds: 10
      failureThreshold: 3

    readinessProbe:
      httpGet:
        path: /ready
        port: 8080
      periodSeconds: 5
      failureThreshold: 3
```

The startup probe gives the application time to initialize.

After it succeeds, the liveness and readiness probes take over.

This prevents premature restarts of slow-starting applications.

## 11. How probes interact with Services

Readiness probes play an important role in Service traffic routing.

Consider a Deployment with three replicas.

```text
                ClusterIP Service
                        |
              +---------+---------+
              |         |         |
            Pod-1     Pod-2     Pod-3
              |         |         |
             Ready     Ready    Not Ready
              |         |         |
           Traffic    Traffic   Excluded
```

The Kubernetes Service uses the endpoints associated with ready Pods by default.

Check the Service and EndpointSlices:

```bash
kubectl get svc
kubectl get endpointslices
```

Check Pod readiness:

```bash
kubectl get pods
```

A Pod can be Running but not Ready.

For example:

```text
NAME       READY   STATUS    RESTARTS
web-1      1/1     Running   0
web-2      0/1     Running   0
web-3      1/1     Running   0
```

Here, web-2 is running, but its container is not ready.

## 12. Probe failure and container restart behavior

Suppose a liveness probe repeatedly fails.

The kubelet terminates the container and restarts it according to the Pod's restart policy.

For a Deployment-managed Pod, the usual restart policy is Always.

The container restart count increases.

Check:

```bash
kubectl get pods
```

Detailed information:

```bash
kubectl describe pod <POD_NAME>
```

You may see events similar to:

```text
Liveness probe failed
Container failed liveness probe, will be restarted
```

Check previous container logs:

```bash
kubectl logs <POD_NAME> --previous
```

The `--previous` option is particularly useful when a container is restarting repeatedly.

## 13. Common production mistakes

### Mistake 1: Using liveness to check external dependencies

Suppose your application depends on a database.

If the database becomes temporarily unavailable, a liveness endpoint that checks the database might fail.

Kubernetes may then restart every application Pod even though the application itself is functioning correctly.

This can create a restart storm.

Better approach:

- Use liveness to detect whether the application itself is stuck.
- Use readiness to determine whether it can serve requests.
- Design dependency checks carefully.

### Mistake 2: Setting aggressive thresholds

Example:

```yaml
periodSeconds: 2
failureThreshold: 1
timeoutSeconds: 1
```

This can cause unnecessary restarts during temporary CPU pressure or brief network delays.

Use reasonable thresholds based on application behavior.

### Mistake 3: No Startup Probe for slow applications

A slow-starting Java application might be restarted before initialization finishes.

Use a Startup Probe when startup duration is significantly longer than normal probe timing.

### Mistake 4: Using the wrong HTTP endpoint

An application might return HTTP 200 from `/` even though its backend is unavailable.

Use meaningful health endpoints.

### Mistake 5: Confusing Running with Ready

A Running container is not necessarily ready to serve traffic.

Always check both Pod status and readiness.

---

# Part 2 – Practical Labs

## 14. Lab 1: HTTP Liveness Probe

Create a Deployment with an HTTP liveness check.

Apply:

```bash
kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/liveness-http.yaml
```

Check:

```bash
kubectl get pods -n probe-lab
kubectl describe pod <POD_NAME> -n probe-lab
```

Inspect the probe configuration and events.

## 15. Lab 2: Readiness Probe

Deploy an application with a readiness endpoint.

```bash
kubectl apply -f manifests/readiness-http.yaml
```

Check:

```bash
kubectl get pods -n probe-lab
kubectl get svc -n probe-lab
kubectl get endpointslices -n probe-lab
```

Observe the readiness state.

The Pod should not be included as a normal ready Service endpoint until its readiness check succeeds.

## 16. Lab 3: Startup Probe

Apply:

```bash
kubectl apply -f manifests/startup-http.yaml
```

Check:

```bash
kubectl describe pod <POD_NAME> -n probe-lab
```

Observe startup probe events.

## 17. Lab 4: TCP Probe

Apply:

```bash
kubectl apply -f manifests/tcp-probe.yaml
```

Check:

```bash
kubectl get pods -n probe-lab
kubectl describe pod <POD_NAME> -n probe-lab
```

Understand how Kubernetes tests TCP connectivity.

## 18. Lab 5: Exec Probe

Apply:

```bash
kubectl apply -f manifests/exec-probe.yaml
```

Check:

```bash
kubectl get pods -n probe-lab
kubectl describe pod <POD_NAME> -n probe-lab
```

This demonstrates how Kubernetes can run a command inside the container as a health check.

## 19. Lab 6: Combined Probes

Apply:

```bash
kubectl apply -f manifests/combined-probes.yaml
```

Inspect:

```bash
kubectl describe pod <POD_NAME> -n probe-lab
```

Understand how startup, readiness, and liveness work together.

## 20. Lab 7: Troubleshooting unhealthy applications

Apply the intentionally failing probe example:

```bash
kubectl apply -f manifests/probe-failure.yaml
```

Watch Pod status:

```bash
kubectl get pods -n probe-lab -w
```

Check restart count:

```bash
kubectl get pods -n probe-lab
```

Describe the Pod:

```bash
kubectl describe pod <POD_NAME> -n probe-lab
```

Check current logs:

```bash
kubectl logs <POD_NAME> -n probe-lab
```

Check previous logs:

```bash
kubectl logs <POD_NAME> -n probe-lab --previous
```

Observe how repeated liveness failures lead to container restarts.

## 21. Troubleshooting guide

### Problem 1: Pod is Running but not Ready

Check:

```bash
kubectl get pods -n probe-lab
kubectl describe pod <POD_NAME> -n probe-lab
```

Possible causes:

- Readiness endpoint returning an error.
- Wrong HTTP path.
- Wrong port.
- Application initialization incomplete.
- Application dependency unavailable.

### Problem 2: Container keeps restarting

Check:

```bash
kubectl describe pod <POD_NAME> -n probe-lab
kubectl logs <POD_NAME> -n probe-lab --previous
```

Possible causes:

- Liveness probe failure.
- Application crash.
- Incorrect command.
- Memory limit exceeded.
- Startup takes longer than the configured allowance.

### Problem 3: Liveness probe connection refused

Possible causes:

- Application is not listening on the configured port.
- Wrong port configured.
- Application has not finished starting.
- HTTP server is bound incorrectly.

Verify the application:

```bash
kubectl exec -it <POD_NAME> -n probe-lab -- sh
```

Then inspect available processes and network listeners using tools available inside the image.

### Problem 4: Service is not sending traffic to a Pod

Check:

```bash
kubectl get pods -n probe-lab
kubectl get svc -n probe-lab
kubectl get endpointslices -n probe-lab
```

Possible causes:

- Pod readiness probe failing.
- Service selector mismatch.
- Wrong targetPort.
- Application is not listening on the expected interface or port.

---

# Part 3 – Interview Questions and Answers

## 22. Basic Probe Questions

### Q1. What are Kubernetes probes?

Kubernetes probes are health checks performed by the kubelet to determine whether a container is alive, ready to receive traffic, or has completed startup.

### Q2. What are the three types of Kubernetes probes?

- Liveness Probe
- Readiness Probe
- Startup Probe

### Q3. What is a Liveness Probe?

It checks whether an application is still functioning. If it repeatedly fails beyond the configured threshold, Kubernetes restarts the container.

### Q4. What is a Readiness Probe?

It checks whether an application is ready to receive traffic. If it fails, the container is marked not ready and is excluded from normal Service traffic.

### Q5. What is a Startup Probe?

It determines whether an application has successfully started. It is useful for slow-starting applications.

### Q6. What is the difference between Liveness and Readiness?

Liveness determines whether a container should be restarted. Readiness determines whether it should receive traffic.

### Q7. Does a failed Readiness Probe restart a container?

No. It marks the container not ready. The container continues running unless another failure causes it to restart.

### Q8. Does a failed Liveness Probe restart a container immediately?

No. The configured failure threshold must be reached before Kubernetes restarts the container.

### Q9. Why do we need a Startup Probe?

It protects slow-starting applications from premature liveness failures and restarts.

### Q10. Can we configure all three probes together?

Yes. A common production configuration uses a Startup Probe for initialization, a Liveness Probe for ongoing health, and a Readiness Probe for traffic readiness.

## 23. Probe Configuration Questions

### Q11. What is initialDelaySeconds?

It specifies how long Kubernetes waits after the container starts before performing the initial probe.

### Q12. What is periodSeconds?

It specifies how frequently the probe is executed.

### Q13. What is timeoutSeconds?

It specifies how long Kubernetes waits for the probe to complete before treating it as failed.

### Q14. What is failureThreshold?

It specifies how many consecutive failures are required before the probe is considered failed.

### Q15. What is successThreshold?

It specifies how many consecutive successful checks are required to mark a previously failed probe successful again.

### Q16. What is the difference between HTTP, TCP, and Exec probes?

- HTTP: Sends an HTTP request to an endpoint.
- TCP: Attempts to establish a TCP connection.
- Exec: Executes a command inside the container.

### Q17. Can we use a TCP probe for MySQL?

Yes. A TCP probe can verify whether the MySQL port is accepting connections. However, it does not prove that the database can execute queries successfully.

### Q18. What happens if the readiness endpoint returns HTTP 500?

The HTTP probe fails, and Kubernetes marks the container not ready after the configured failure threshold is reached.

### Q19. What happens if the liveness endpoint returns HTTP 500?

The liveness probe fails. After the configured failure threshold is reached, Kubernetes restarts the container.

### Q20. Can we use an Exec probe to check a file?

Yes. For example:

```yaml
exec:
  command:
    - sh
    - -c
    - test -f /tmp/healthy
```

An exit code of zero indicates success.

## 24. Scenario-Based Interview Questions

### Q21. Your application container is Running, but users cannot access it. What would you check?

I would check Pod readiness, application logs, Service selectors, EndpointSlices, network policies, and application listening ports.

```bash
kubectl get pods
kubectl describe pod <POD_NAME>
kubectl get svc
kubectl get endpointslices
kubectl logs <POD_NAME>
```

### Q22. Your Java application takes two minutes to start. How would you configure health checks?

I would configure a Startup Probe with enough time for the application to initialize. Once startup succeeds, the liveness and readiness probes begin running.

### Q23. Your application is restarting repeatedly because its database is temporarily unavailable. What might be wrong?

The liveness probe may be checking database connectivity. A temporary database outage could cause the application container to restart repeatedly.

I would separate application liveness from dependency readiness checks.

### Q24. How do readiness probes help during rolling updates?

They prevent Kubernetes from treating a newly created Pod as ready until its application is capable of serving traffic. This helps prevent traffic from being sent to an application that is still initializing.

### Q25. What is the difference between a Pod being Running and Ready?

Running indicates that the Pod has been scheduled and its containers are running. Ready indicates that the Pod's containers have passed their readiness requirements and can receive normal Service traffic.

### Q26. A Pod is not receiving Service traffic even though its container is running. What could be the reason?

The readiness probe may be failing, the Service selector may not match the Pod labels, or the target port may be incorrect.

### Q27. How do you troubleshoot CrashLoopBackOff caused by liveness probes?

I would inspect Pod events and previous container logs, then validate the probe endpoint, port, timeout, period, and failure threshold.

```bash
kubectl describe pod <POD_NAME>
kubectl logs <POD_NAME> --previous
```

### Q28. Should a liveness probe check external dependencies?

Generally, no. A temporary external dependency failure should not necessarily restart a healthy application process. Dependency availability is often better represented through readiness.

### Q29. Can a Startup Probe replace a Liveness Probe?

Not entirely. A Startup Probe protects application initialization. A Liveness Probe continues monitoring the application after startup and can detect failures that occur later.

### Q30. Which probe would you use for an application that starts slowly but must be removed from traffic whenever its database connection is unavailable?

I would use all three:

- Startup Probe to protect slow initialization.
- Liveness Probe to detect application-level failures.
- Readiness Probe to prevent traffic when the application cannot serve requests because its database connection is unavailable.

---

# 25. Command Cheat Sheet

| Task | Command |
|---|---|
| List Pods | `kubectl get pods` |
| Describe Pod | `kubectl describe pod NAME` |
| Check restart count | `kubectl get pods` |
| Current container logs | `kubectl logs NAME` |
| Previous container logs | `kubectl logs NAME --previous` |
| Check events | `kubectl get events --sort-by=.lastTimestamp` |
| Check Services | `kubectl get svc` |
| Check EndpointSlices | `kubectl get endpointslices` |
| Execute into Pod | `kubectl exec -it NAME -- sh` |
| Watch Pod status | `kubectl get pods -w` |

---

# 26. Key Takeaways

- Liveness detects whether a container should be restarted.
- Readiness determines whether a container should receive traffic.
- Startup protects slow-starting applications.
- Probes are executed by the kubelet.
- HTTP, TCP, and Exec are supported probe mechanisms.
- A failed readiness probe does not restart the container.
- A failed liveness or startup probe can cause a container restart.
- Readiness probes help Kubernetes Services avoid sending normal traffic to unready Pods.
- Probe thresholds and timing should be selected based on real application behavior.
- Health endpoints should be designed carefully to avoid unnecessary restarts.

---

# 27. Module Completion Checklist

- [ ] Understand Kubernetes health checks.
- [ ] Configure HTTP liveness probe.
- [ ] Configure HTTP readiness probe.
- [ ] Configure startup probe.
- [ ] Configure TCP probe.
- [ ] Configure Exec probe.
- [ ] Understand probe timing parameters.
- [ ] Configure all three probes together.
- [ ] Observe container restart behavior.
- [ ] Troubleshoot failed health checks.
- [ ] Understand how readiness affects Service traffic.
- [ ] Review all interview questions and answers.

---

# 28. What's Next?

## Module 14 – Kubernetes Resource Management

Next, we'll cover how Kubernetes manages CPU and memory resources:

- CPU and memory requests.
- CPU and memory limits.
- Resource allocation and scheduling.
- CPU throttling.
- OOMKilled containers.
- Quality of Service (QoS) classes.
- LimitRanges.
- ResourceQuotas.
- Practical resource management labs.
- Interview questions with answers.