# Module 22 – Kubernetes Monitoring and Logging

## 1. Learning Objectives

By the end of this module, you should be able to:

- Explain monitoring and observability in Kubernetes.
- Understand the difference between Metrics Server, Prometheus and Grafana.
- Deploy Prometheus and Grafana using Helm.
- Understand Node Exporter and kube-state-metrics.
- Write PromQL queries for Kubernetes metrics.
- Create Grafana dashboards and alerts.
- Understand Kubernetes container logging.
- Deploy Loki and Fluent Bit for centralized logging.
- Query logs using LogQL.
- Troubleshoot monitoring and logging problems.

---

## 2. What Is Kubernetes Monitoring?

Kubernetes monitoring is the process of collecting and analyzing information about the health, performance and availability of a Kubernetes cluster and the applications running inside it.

A Kubernetes environment contains multiple layers:

1. **Infrastructure:** CPU, memory, disk, network and node health.
2. **Cluster components:** API Server, Scheduler, Controller Manager, etcd and kubelet.
3. **Kubernetes resources:** Pods, Deployments, Services, StatefulSets and PVCs.
4. **Applications:** Application response time, errors, requests and failures.

Without monitoring, it becomes difficult to identify why an application is slow, why a Pod is restarting, or why a node is running out of memory.

### Monitoring vs Observability

Monitoring tells us whether known conditions are healthy or unhealthy.

Observability helps us investigate why a system behaves in a particular way using its outputs.

The three commonly discussed observability signals are:

| Signal | What it tells us | Example |
|---|---|---|
| Metrics | Numerical measurements over time | CPU utilization |
| Logs | Events and messages | Application error |
| Traces | Request journey across services | API request latency |

Metrics, logs and traces complement each other. None replaces the others.

---

## 3. Monitoring Architecture

A common Kubernetes monitoring architecture looks like this:

```text
                   Kubernetes Cluster
                           |
          +----------------+----------------+
          |                |                |
       Nodes             Pods          Kubernetes API
          |                |                |
    Node Exporter      Application       kube-state-
       Metrics           Metrics          metrics
          |                |                |
          +----------------+----------------+
                           |
                       Prometheus
                    (Metrics Storage)
                           |
                +----------+----------+
                |                     |
             Grafana              Alertmanager
           (Dashboards)          (Notifications)
```

Logging architecture:

```text
Kubernetes Pods
      |
      | stdout / stderr
      v
Container Runtime Log Files
      |
      v
Fluent Bit DaemonSet
      |
      | Kubernetes metadata
      v
     Loki
      |
      v
Grafana Explore
      |
      v
     LogQL
```

### Main Components

| Component | Responsibility |
|---|---|
| Prometheus | Scrapes and stores metrics |
| Grafana | Visualizes metrics and logs |
| Alertmanager | Groups, routes and manages alerts |
| Node Exporter | Exposes Linux host metrics |
| kube-state-metrics | Exposes Kubernetes object-state metrics |
| Metrics Server | Provides resource metrics to Kubernetes APIs |
| Loki | Stores and indexes log-stream labels |
| Fluent Bit | Collects, processes and forwards logs |

---

## 4. Metrics Server vs Prometheus

These two components are often confused.

### Metrics Server

Metrics Server collects resource usage data from Kubernetes nodes and containers.

It provides metrics through the Kubernetes Metrics API.

Common commands:

```bash
kubectl top nodes
kubectl top pods
kubectl top pods -A
```

Metrics Server is commonly used by:

- `kubectl top`
- Horizontal Pod Autoscaler resource metrics
- Other consumers of the Kubernetes Metrics API

It is not intended to be a long-term metrics database or a complete monitoring solution.

### Prometheus

Prometheus is a monitoring and time-series database system.

It collects metrics from configured targets at regular intervals and stores them with timestamps.

Prometheus supports:

- Historical metrics.
- PromQL queries.
- Alert rule evaluation.
- Service discovery.
- Integration with Grafana.
- Monitoring of infrastructure and applications.

### Comparison

| Feature | Metrics Server | Prometheus |
|---|---|---|
| Main purpose | Current resource metrics | Full monitoring |
| Historical storage | No long-term storage | Yes |
| Query language | Metrics API | PromQL |
| Grafana dashboards | Not its primary purpose | Yes |
| HPA resource metrics | Commonly used | Requires an adapter for custom/external metrics |
| Alert rules | No built-in alerting system | Yes |
| `kubectl top` | Yes | Not directly |

**Remember:** Metrics Server and Prometheus solve different problems. Installing Prometheus does not automatically make `kubectl top` work.

---

## 5. Prometheus Architecture

Prometheus follows a pull-based monitoring model.

It periodically scrapes metrics from HTTP endpoints exposed by monitored services.

Example:

```text
Prometheus
    |
    | HTTP GET /metrics
    v
Application:8080
    |
    v
Metrics response
```

A metrics endpoint may expose:

```text
http_requests_total{method="GET",status="200"} 1250
http_requests_total{method="POST",status="500"} 12
```

### Important Prometheus Components

- **Prometheus Server:** Scrapes and stores time-series metrics.
- **Exporters:** Expose metrics from systems that do not natively expose Prometheus metrics.
- **Service Discovery:** Finds monitoring targets dynamically.
- **PromQL:** Queries time-series data.
- **Alerting Rules:** Evaluate conditions and generate alerts.
- **Alertmanager:** Handles alert grouping, routing, silencing and notifications.

### What Is a Scrape?

A scrape is a periodic HTTP request made by Prometheus to a target's metrics endpoint.

Example configuration:

```yaml
scrape_configs:
  - job_name: "my-application"
    scrape_interval: 15s
    static_configs:
      - targets:
          - "application-service:8080"
```

Prometheus will request:

```text
http://application-service:8080/metrics
```

The target must be reachable and expose a compatible metrics endpoint.

### What Is a Time Series?

A time series is a sequence of measurements identified by a metric name and a set of labels.

Example:

```text
http_requests_total{method="GET",status="200"}
```

The labels distinguish one time series from another.

Be careful with high-cardinality labels. Avoid using unique user IDs, request IDs or other unbounded values as metric labels.

---

## 6. Important Kubernetes Monitoring Components

### Node Exporter

Node Exporter exposes Linux machine-level metrics.

Examples:

- CPU usage.
- Memory availability.
- Disk utilization.
- Filesystem statistics.
- Network statistics.

It is normally deployed as a DaemonSet so that each eligible node runs an exporter.

### kube-state-metrics

kube-state-metrics watches Kubernetes API objects and exposes their state as metrics.

Examples:

- Number of available replicas.
- Pod phase.
- Deployment desired replicas.
- Node conditions.
- PVC status.

It does not measure actual CPU usage of a container. It exposes the state of Kubernetes objects.

### cAdvisor and kubelet

The kubelet exposes container-related metrics, including resource usage metrics collected through the container runtime and cAdvisor-related mechanisms.

Prometheus can scrape kubelet endpoints when configured with appropriate access and authentication.

---

## 7. Install Prometheus and Grafana Using Helm

For a practical Kubernetes environment, the `kube-prometheus-stack` chart is a convenient way to deploy an integrated monitoring stack.

It includes the Prometheus Operator, Prometheus, Alertmanager, Grafana and commonly enabled exporters and supporting components.

### Step 1: Check prerequisites

```bash
kubectl get nodes
kubectl get pods -A
helm version
```

### Step 2: Add the Helm repository

```bash
helm repo add prometheus-community \
  https://prometheus-community.github.io/helm-charts

helm repo update
```

### Step 3: Inspect chart information

```bash
helm search repo prometheus-community/kube-prometheus-stack
helm show values prometheus-community/kube-prometheus-stack
```

### Step 4: Create a namespace

```bash
kubectl create namespace monitoring
```

### Step 5: Install the monitoring stack

```bash
helm install monitoring \
  prometheus-community/kube-prometheus-stack \
  --namespace monitoring
```

For repeatable installations, save your chart configuration in a version-controlled values file and pin a chart version after testing it.

### Step 6: Verify installation

```bash
helm list -n monitoring

kubectl get pods -n monitoring

kubectl get svc -n monitoring

kubectl get prometheus -n monitoring
kubectl get servicemonitors -n monitoring
```

Wait for all expected components to become ready.

### Step 7: Access Grafana

Find the Grafana Service:

```bash
kubectl get svc -n monitoring
```

Start port forwarding. The exact Service name can vary:

```bash
kubectl port-forward \
  -n monitoring svc/monitoring-grafana \
  3000:80
```

Open:

```text
http://localhost:3000
```

The default chart commonly creates an admin account with a generated password. Retrieve it from the Kubernetes Secret:

```bash
kubectl get secret monitoring-grafana \
  -n monitoring \
  -o jsonpath="{.data.admin-user}" | base64 -d

echo

kubectl get secret monitoring-grafana \
  -n monitoring \
  -o jsonpath="{.data.admin-password}" | base64 -d

echo
```

Do not expose Grafana publicly with default credentials. Change credentials and use suitable authentication before production deployment.

### Step 8: Access Prometheus

Find the Prometheus Service:

```bash
kubectl get svc -n monitoring
```

Port-forward using the actual Service name shown:

```bash
kubectl port-forward \
  -n monitoring svc/monitoring-kube-prometheus-prometheus \
  9090:9090
```

Open:

```text
http://localhost:9090
```

Open **Status → Targets** to inspect scrape targets and their health.

---

## 8. Understanding PromQL

PromQL is Prometheus Query Language.

It is used to retrieve and calculate metrics stored in Prometheus.

### Basic Queries

Show all available series for a metric:

```promql
up
```

Show CPU usage rate:

```promql
rate(container_cpu_usage_seconds_total[5m])
```

Show memory usage:

```promql
container_memory_working_set_bytes
```

Show Pod information:

```promql
kube_pod_info
```

Show container restarts:

```promql
kube_pod_container_status_restarts_total
```

Show nodes that are ready:

```promql
kube_node_status_condition{
  condition="Ready",
  status="true"
}
```

### Useful Aggregation Queries

CPU usage by Pod:

```promql
sum by (namespace, pod) (
  rate(container_cpu_usage_seconds_total{
    container!="",
    container!="POD"
  }[5m])
)
```

Memory usage by Pod:

```promql
sum by (namespace, pod) (
  container_memory_working_set_bytes{
    container!="",
    container!="POD"
  }
)
```

Total running Pods:

```promql
sum(kube_pod_status_phase{phase="Running"})
```

Pods with container restarts:

```promql
sum by (namespace, pod) (
  increase(kube_pod_container_status_restarts_total[1h])
)
```

Deployment desired replicas:

```promql
kube_deployment_spec_replicas
```

Deployment available replicas:

```promql
kube_deployment_status_replicas_available
```

### Important PromQL Functions

| Function | Purpose |
|---|---|
| `rate()` | Calculates average per-second counter increase |
| `irate()` | Calculates an instant rate using recent samples |
| `increase()` | Calculates counter increase over a range |
| `sum()` | Adds values |
| `avg()` | Calculates average |
| `max()` | Returns maximum |
| `min()` | Returns minimum |
| `count()` | Counts series |
| `by()` | Groups aggregation by labels |
| `without()` | Aggregates while excluding specified labels |

**Important:** `rate()` is generally used with counters. For gauges such as memory usage, query the gauge directly or aggregate it.

Metric names and labels can vary by Kubernetes version, exporter and chart configuration. Check available metrics in Prometheus before relying on a query.

---

## 9. Grafana Dashboards

Grafana is a visualization platform that can query Prometheus and Loki.

### Important Concepts

- **Data Source:** The backend from which Grafana reads data.
- **Dashboard:** A collection of panels.
- **Panel:** A visualization such as a graph, table or stat.
- **Variable:** A reusable filter such as namespace or cluster.
- **Alert:** A condition evaluated against a query.

The kube-prometheus-stack chart commonly provisions a Prometheus data source and Kubernetes dashboards.

### Useful Dashboard Panels

| Panel | Metric or query |
|---|---|
| CPU by Pod | `rate(container_cpu_usage_seconds_total[5m])` |
| Memory by Pod | `container_memory_working_set_bytes` |
| Pod restarts | `kube_pod_container_status_restarts_total` |
| Node readiness | `kube_node_status_condition` |
| Available replicas | `kube_deployment_status_replicas_available` |
| Desired replicas | `kube_deployment_spec_replicas` |

### Practical Grafana Lab

1. Open Grafana.
2. Navigate to Dashboards.
3. Inspect the Kubernetes dashboards provisioned by the chart.
4. Open a dashboard and select a namespace.
5. Change the time range.
6. Inspect CPU, memory, Pod and node metrics.
7. Open Explore and run a PromQL query.

---

## 10. Alerting and Alertmanager

Monitoring is useful, but a production monitoring system should also notify the team when important conditions occur.

Prometheus evaluates alert rules. Alertmanager handles alert notifications and routing.

Typical alerts:

- Node is down.
- Pod is repeatedly restarting.
- Deployment has unavailable replicas.
- CPU usage is high.
- Memory usage is close to its limit.
- Persistent volume is running out of space.

### Example Prometheus Alert Rule

Save the following as `prometheus/alert-rules.yaml`:

```yaml
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: kubernetes-basic-alerts
  namespace: monitoring
  labels:
    release: monitoring
spec:
  groups:
    - name: kubernetes-alerts
      rules:
        - alert: KubernetesPodRestarting
          expr: |
            increase(
              kube_pod_container_status_restarts_total[10m]
            ) > 3
          for: 5m
          labels:
            severity: warning
          annotations:
            summary: "Container is restarting frequently"
            description: >
              A container in Pod {{ $labels.pod }}
              in namespace {{ $labels.namespace }}
              has restarted more than three times in ten minutes.

        - alert: DeploymentReplicasUnavailable
          expr: |
            kube_deployment_spec_replicas
            >
            kube_deployment_status_replicas_available
          for: 5m
          labels:
            severity: warning
          annotations:
            summary: "Deployment has unavailable replicas"
            description: >
              Deployment {{ $labels.deployment }}
              in namespace {{ $labels.namespace }}
              has fewer available replicas than desired.
```

Apply:

```bash
kubectl apply -f prometheus/alert-rules.yaml
```

Verify:

```bash
kubectl get prometheusrules -n monitoring
```

The `release: monitoring` label is intended to match the Prometheus Operator selector created by the example Helm release. If your chart configuration uses a different rule selector, adjust the label or selector accordingly.

### Alert Lifecycle

```text
Prometheus evaluates rule
          |
          v
Condition becomes true
          |
          v
Alert enters Pending
          |
          | for duration passes
          v
Alert becomes Firing
          |
          v
Alertmanager receives alert
          |
          v
Routing / Grouping / Silencing
          |
          v
Notification receiver
```

Alertmanager can integrate with email, Slack, PagerDuty and other notification systems through configured receivers.

---

## 11. Kubernetes Logging

Logging is the process of collecting and analyzing messages generated by applications and system components.

Applications running in containers should generally write logs to:

- Standard output (`stdout`)
- Standard error (`stderr`)

The container runtime and kubelet manage container log files on the node.

### View Logs Using kubectl

Get Pods:

```bash
kubectl get pods -A
```

View logs:

```bash
kubectl logs nginx-pod
```

View logs from a specific namespace:

```bash
kubectl logs -n default nginx-pod
```

Follow logs:

```bash
kubectl logs -f nginx-pod
```

View previous container logs:

```bash
kubectl logs nginx-pod --previous
```

View logs from a specific container:

```bash
kubectl logs nginx-pod -c nginx
```

View logs from a Deployment:

```bash
kubectl logs deployment/nginx-deployment
```

### Why Centralized Logging?

`kubectl logs` is useful for troubleshooting individual workloads, but it is not a complete centralized logging solution.

Problems include:

- Logs are distributed across nodes.
- Logs may be rotated or lost when containers are removed.
- Searching across many Pods is difficult.
- Historical retention requires additional storage.
- Logs from multiple applications need correlation.

Centralized logging collects logs from different Pods and nodes into one searchable system.

---

## 12. Loki and Fluent Bit

### What Is Loki?

Loki is a log aggregation system designed to store and query logs.

Unlike traditional full-text indexing systems, Loki primarily indexes labels associated with log streams rather than indexing every word in each log line.

### What Is Fluent Bit?

Fluent Bit is a lightweight log processor and forwarder.

It can:

- Read container log files.
- Parse log records.
- Add Kubernetes metadata.
- Filter and transform records.
- Send logs to Loki and other destinations.

Fluent Bit is commonly deployed as a DaemonSet so that each eligible node runs a log collector.

### Logging Flow

```text
Application Container
        |
        v
stdout / stderr
        |
        v
Node Container Log Files
        |
        v
Fluent Bit DaemonSet
        |
        v
Kubernetes Metadata Filter
        |
        v
Loki Service
        |
        v
Grafana Explore
```

### Loki Deployment Modes

Loki supports different deployment modes:

- **Monolithic:** Simple deployment for development and smaller installations.
- **Distributed:** Separate components for larger production deployments.
- **Simple Scalable:** A deployment mode that is being deprecated in the current Loki chart documentation.

For this learning module, use monolithic mode for a small test environment. Production architecture should be selected based on traffic, availability and storage requirements.

---

## 13. Deploy Loki Using Helm

The Loki chart is maintained in the Grafana Community Helm repository.

Add the repository:

```bash
helm repo add grafana-community \
  https://grafana-community.github.io/helm-charts

helm repo update
```

Inspect available versions:

```bash
helm search repo grafana-community/loki
```

Create a namespace:

```bash
kubectl create namespace logging
```

Create `logging/loki-values.yaml` with the example configuration provided in this module.

Validate the configuration against the chart version you selected:

```bash
helm show values grafana-community/loki
helm template loki grafana-community/loki \
  --namespace logging \
  -f logging/loki-values.yaml
```

Install Loki:

```bash
helm upgrade --install loki \
  grafana-community/loki \
  --namespace logging \
  --create-namespace \
  -f logging/loki-values.yaml
```

Verify:

```bash
kubectl get pods -n logging
kubectl get svc -n logging
```

The chart configuration and storage requirements change over time. Always validate the values file against the exact chart version before installing.

---

## 14. Deploy Fluent Bit

Fluent Bit can be installed using its official Helm chart.

```bash
helm repo add fluent \
  https://fluent.github.io/helm-charts

helm repo update

helm search repo fluent/fluent-bit
```

Inspect the chart values:

```bash
helm show values fluent/fluent-bit
```

Use the example `logging/fluent-bit-values.yaml` in this module and verify its fields against the chart version you select.

Install:

```bash
helm upgrade --install fluent-bit \
  fluent/fluent-bit \
  --namespace logging \
  --create-namespace \
  -f logging/fluent-bit-values.yaml
```

Verify:

```bash
kubectl get daemonset -n logging
kubectl get pods -n logging -o wide
kubectl logs -n logging daemonset/fluent-bit
```

The Fluent Bit configuration must point to the actual Loki Service DNS name and port.

---

## 15. LogQL – Querying Logs in Loki

LogQL is the query language used by Loki.

### Select Logs by Namespace

```logql
{namespace="default"}
```

### Select Logs by Pod

```logql
{pod="nginx-pod"}
```

### Search for Errors

```logql
{namespace="default"} |= "error"
```

### Search for a String Case-Insensitively

```logql
{namespace="default"} |~ "(?i)error"
```

### Exclude Health Check Messages

```logql
{namespace="default"} != "health check"
```

### Parse JSON Logs

```logql
{namespace="default"} | json
```

### Count Error Logs Over Five Minutes

```logql
sum(
  count_over_time(
    {namespace="default"} |= "error" [5m]
  )
)
```

Use labels to narrow the log stream before filtering log content. Avoid creating high-cardinality labels such as unique request IDs.

---

## 16. Practical Lab 1 – Deploy Monitoring Stack

### Objective

Deploy Prometheus and Grafana and inspect Kubernetes metrics.

### Steps

1. Confirm Kubernetes and Helm are working.
2. Create the `monitoring` namespace.
3. Install kube-prometheus-stack.
4. Verify Prometheus, Grafana and Alertmanager Pods.
5. Port-forward Grafana.
6. Open a Kubernetes dashboard.
7. Query Pod CPU and memory metrics.
8. Open Prometheus Targets and check scrape health.

Commands:

```bash
kubectl get nodes
helm version

kubectl create namespace monitoring

helm install monitoring \
  prometheus-community/kube-prometheus-stack \
  -n monitoring

kubectl get pods -n monitoring
kubectl get svc -n monitoring
```

### Expected Result

You should be able to access Grafana and Prometheus and see metrics from your Kubernetes environment.

---

## 17. Practical Lab 2 – Generate Metrics and Observe Them

Create a test Deployment:

```bash
kubectl create deployment nginx \
  --image=nginx \
  --replicas=2

kubectl get pods
kubectl scale deployment nginx --replicas=4
kubectl get deployment nginx
```

Observe Pod and Deployment metrics in Grafana.

Check restart metrics:

```promql
kube_pod_container_status_restarts_total
```

Check Deployment replicas:

```promql
kube_deployment_spec_replicas
```

```promql
kube_deployment_status_replicas_available
```

Delete the test workload:

```bash
kubectl delete deployment nginx
```

---

## 18. Practical Lab 3 – Create an Alert

1. Create the PrometheusRule manifest from this module.
2. Apply it.
3. Verify the PrometheusRule resource.
4. Create a test workload.
5. Cause a test condition, such as repeated container failures, in a controlled environment.
6. Inspect the alert state in Prometheus.
7. Inspect the alert in Alertmanager.

Commands:

```bash
kubectl apply -f prometheus/alert-rules.yaml

kubectl get prometheusrules -n monitoring

kubectl port-forward \
  -n monitoring svc/monitoring-kube-prometheus-prometheus \
  9090:9090
```

Open:

```text
http://localhost:9090/alerts
```

An alert rule being accepted does not guarantee that it will fire. Confirm that its metric exists and that the expression evaluates to the expected result.

---

## 19. Practical Lab 4 – Centralized Logging

### Objective

Collect container logs and query them through Grafana.

1. Deploy Loki.
2. Deploy Fluent Bit.
3. Confirm the Fluent Bit DaemonSet is running.
4. Generate application logs.
5. Check Fluent Bit logs for delivery errors.
6. Configure Loki as a Grafana data source if it is not already configured.
7. Open Grafana Explore.
8. Select Loki.
9. Run a LogQL query.

Example:

```logql
{namespace="default"}
```

Filter errors:

```logql
{namespace="default"} |= "error"
```

### Expected Result

You should be able to search logs from Kubernetes workloads in Grafana without connecting to each node individually.

---

## 20. Monitoring Best Practices

### Metrics

- Monitor node CPU, memory, disk and network.
- Monitor Pod restarts and unavailable replicas.
- Monitor application latency, request rate and error rate.
- Configure alerts for actionable conditions.
- Avoid unnecessary high-cardinality labels.
- Define retention and storage requirements.

### Logging

- Write application logs to stdout and stderr.
- Prefer structured JSON logs for application workloads.
- Include useful context such as timestamp, severity and service name.
- Avoid logging passwords, tokens, credentials or sensitive information.
- Configure log retention and storage limits.
- Ensure collectors can access node log files securely.

### Security

- Restrict Prometheus, Grafana and Loki access.
- Use authentication and TLS for exposed endpoints.
- Apply least-privilege RBAC.
- Protect Grafana credentials and notification secrets.
- Avoid exposing Loki directly to untrusted networks.
- Restrict access to logs that may contain sensitive data.

### Reliability

- Use persistent storage where historical data must survive Pod recreation.
- Monitor monitoring-system health itself.
- Test alert delivery.
- Document alert ownership and escalation.
- Plan for storage growth and retention.

---

## 21. Troubleshooting

### Problem 1: `kubectl top` Returns Metrics API Not Available

Check:

```bash
kubectl get pods -n kube-system
kubectl get apiservices | grep metrics
kubectl describe apiservice v1beta1.metrics.k8s.io
```

If Metrics Server is missing or unhealthy, install and configure it according to the Kubernetes distribution and network environment.

Do not assume Prometheus installation fixes this problem.

### Problem 2: Prometheus Target Is Down

Check:

```bash
kubectl get pods -A
kubectl get svc -A
kubectl get endpointslices -A
```

In Prometheus, open:

```text
Status → Targets
```

Check:

- Is the target reachable?
- Is the metrics path correct?
- Is the Service selecting the intended Pods?
- Is the port correct?
- Are authentication or TLS settings required?
- Is a NetworkPolicy blocking traffic?

### Problem 3: Grafana Shows No Data

Check:

1. Is Prometheus running?
2. Is the Grafana data source configured correctly?
3. Is the selected time range appropriate?
4. Does the metric exist in Prometheus?
5. Does the query use correct labels?
6. Are there scrape errors?

### Problem 4: Fluent Bit Is Not Sending Logs

Check:

```bash
kubectl get pods -n logging
kubectl logs -n logging daemonset/fluent-bit
kubectl get svc -n logging
```

Investigate:

- Loki Service DNS name.
- Loki port.
- Fluent Bit output configuration.
- Network connectivity.
- Authentication.
- Log file permissions and mount paths.

### Problem 5: Loki Has No Logs

Check:

- Is Loki healthy?
- Is Fluent Bit running on the node?
- Is Fluent Bit reading the expected files?
- Is the Loki push endpoint correct?
- Are labels present in the stream?
- Is Grafana querying the correct Loki data source?

### Problem 6: Prometheus Storage Is Filling Up

Check:

- Retention duration.
- Scrape interval.
- Number of targets.
- Metric cardinality.
- Persistent volume capacity.
- Prometheus resource limits.

Do not solve storage problems by blindly increasing retention or disk size without investigating ingestion volume.

---

## 22. Useful Commands Cheat Sheet

### Kubernetes

```bash
kubectl top nodes
kubectl top pods -A

kubectl get pods -A
kubectl get events -A --sort-by=.lastTimestamp

kubectl logs POD_NAME
kubectl logs POD_NAME --previous
kubectl logs -f POD_NAME

kubectl describe pod POD_NAME
```

### Helm

```bash
helm repo list
helm repo update
helm search repo prometheus
helm list -A

helm status monitoring -n monitoring
helm history monitoring -n monitoring

helm upgrade monitoring prometheus-community/kube-prometheus-stack \
  -n monitoring

helm uninstall monitoring -n monitoring
```

### Prometheus

```bash
kubectl get prometheus -n monitoring
kubectl get servicemonitors -n monitoring
kubectl get prometheusrules -n monitoring
kubectl get pods -n monitoring
```

### Logging

```bash
kubectl get daemonsets -n logging
kubectl get pods -n logging -o wide
kubectl logs -n logging daemonset/fluent-bit
kubectl get svc -n logging
```

---

## 23. Interview Questions and Answers

### Q1. What is Kubernetes monitoring?

Kubernetes monitoring is the process of collecting and analyzing metrics from cluster infrastructure, Kubernetes resources and applications. It helps teams identify resource problems, failures, performance degradation and availability issues.

### Q2. What is Prometheus?

Prometheus is an open-source monitoring and time-series database system. It collects metrics from configured targets, stores them with timestamps and provides PromQL for querying and alert evaluation.

### Q3. What is Grafana?

Grafana is a visualization and observability platform. It connects to data sources such as Prometheus and Loki to display metrics and logs through dashboards and Explore.

### Q4. What is the difference between Prometheus and Grafana?

Prometheus collects and stores metrics and evaluates PromQL expressions. Grafana visualizes data from Prometheus and other data sources. Grafana does not replace Prometheus as the metrics database.

### Q5. What is Metrics Server?

Metrics Server is a Kubernetes component that collects resource metrics from nodes and containers and exposes them through the Kubernetes Metrics API. It is commonly used by `kubectl top` and resource-based HPA.

### Q6. What is the difference between Metrics Server and Prometheus?

Metrics Server provides current resource metrics through the Kubernetes Metrics API. Prometheus provides a more complete monitoring system with historical time-series storage, PromQL, scraping and alert rules.

### Q7. What is Node Exporter?

Node Exporter is a Prometheus exporter that exposes Linux host metrics such as CPU, memory, filesystem and network statistics.

### Q8. What is kube-state-metrics?

kube-state-metrics watches Kubernetes API objects and exposes their state as metrics. It provides information about Pods, Deployments, Nodes, PVCs and other resources.

### Q9. What is a Prometheus exporter?

An exporter exposes metrics in a format Prometheus can scrape. Node Exporter is a common example. Exporters help Prometheus monitor systems that do not natively expose Prometheus metrics.

### Q10. What is a Prometheus scrape?

A scrape is a periodic HTTP request made by Prometheus to a target's metrics endpoint. Prometheus retrieves the current metric samples and stores them as time-series data.

### Q11. Is Prometheus pull-based or push-based?

Prometheus primarily uses a pull-based model. It scrapes metrics endpoints. Pushgateway is available for certain short-lived batch jobs, but it is not a replacement for normal scraping.

### Q12. What is PromQL?

PromQL is Prometheus Query Language. It allows users to select, filter, aggregate and calculate values from stored time-series metrics.

### Q13. What is a time series?

A time series is a sequence of timestamped metric values identified by a metric name and labels. For example, `http_requests_total{method="GET"}` is a distinct labeled series.

### Q14. What is metric cardinality?

Cardinality is the number of distinct time series produced by metric names and label combinations. High cardinality increases memory, CPU and storage requirements. Unique user IDs and request IDs are common examples of labels to avoid.

### Q15. What is Alertmanager?

Alertmanager receives alerts from Prometheus and handles grouping, deduplication, routing, silencing and notifications to configured receivers.

### Q16. What is the difference between an alert rule and Alertmanager?

A Prometheus alert rule evaluates a condition and produces an alert. Alertmanager processes that alert and decides how and where notifications should be delivered.

### Q17. What is a DaemonSet and why is it used for log collection?

A DaemonSet ensures that a Pod runs on each eligible node. Log collectors such as Fluent Bit are often deployed as DaemonSets so they can read container logs from each node.

### Q18. What is Fluent Bit?

Fluent Bit is a lightweight log processor and forwarder. It collects logs, parses and enriches them with metadata, and forwards them to destinations such as Loki.

### Q19. What is Loki?

Loki is a log aggregation system. It stores log data and indexes labels associated with log streams, making it possible to query logs efficiently without indexing every word in every log line.

### Q20. What is the difference between Elasticsearch and Loki?

Elasticsearch traditionally provides full-text indexing and search capabilities. Loki primarily indexes log-stream labels and stores log content separately. The two systems have different indexing models, operational characteristics and query approaches.

### Q21. What is LogQL?

LogQL is Loki's query language. It selects log streams using labels and supports filtering, parsing and metric-style calculations over log data.

### Q22. What is the difference between logs and metrics?

Metrics are numerical measurements over time, such as CPU usage or request rate. Logs are timestamped records describing events, errors and application activity. Metrics help identify a problem; logs often provide detailed context.

### Q23. What happens when a container restarts? Are its old logs available?

The previous container instance's logs may be accessible using `kubectl logs --previous` while the relevant log data remains available. Runtime log rotation, container cleanup and Pod lifecycle can limit availability. Centralized logging is recommended for longer retention.

### Q24. What is the purpose of Kubernetes events?

Kubernetes events record notable changes and actions in the cluster, such as scheduling failures, image pull errors and volume mount failures. They are useful for troubleshooting but are not a replacement for application logs or long-term metrics.

### Q25. How would you investigate high CPU usage in Kubernetes?

I would first identify whether the issue is node-wide or limited to specific Pods. I would inspect `kubectl top nodes` and `kubectl top pods -A`, then use Prometheus and Grafana to examine CPU trends. I would check requests, limits, throttling, workload changes and application behavior before deciding on remediation.

### Q26. How would you investigate a Pod that keeps restarting?

I would run `kubectl describe pod`, inspect the Pod's events and check `kubectl logs --previous`. I would identify whether the restart is caused by OOMKilled, a liveness probe failure, application crash, configuration issue or another runtime problem. Prometheus restart metrics and centralized logs can help establish the timeline.

### Q27. Why should we avoid high-cardinality labels in Prometheus?

Every unique combination of metric labels creates a separate time series. Unbounded labels can create a very large number of series, increasing Prometheus memory, CPU and storage consumption.

### Q28. How do you monitor Kubernetes applications?

I would expose application metrics using an appropriate instrumentation library or exporter, configure Prometheus scraping, visualize important indicators in Grafana and create actionable alerts. I would also collect application logs centrally for troubleshooting.

### Q29. How do you monitor a multi-node Kubernetes cluster?

I would collect node metrics using Node Exporter, Kubernetes object-state metrics using kube-state-metrics, and application/container metrics through appropriate endpoints. Prometheus would scrape these targets, Grafana would provide dashboards, and Alertmanager would route alerts. I would also centralize logs from all nodes.

### Q30. What is the difference between monitoring and observability?

Monitoring tracks known indicators and alerts when predefined conditions occur. Observability uses metrics, logs and traces to help investigate system behavior and understand problems that may not have been anticipated.

---

## 24. Module Completion Checklist

- [ ] Understand monitoring and observability.
- [ ] Understand Metrics Server vs Prometheus.
- [ ] Understand Prometheus architecture and scraping.
- [ ] Understand Node Exporter and kube-state-metrics.
- [ ] Install Prometheus and Grafana using Helm.
- [ ] Access Grafana and Prometheus.
- [ ] Run basic PromQL queries.
- [ ] Inspect Kubernetes dashboards.
- [ ] Create a Prometheus alert rule.
- [ ] Understand Alertmanager.
- [ ] View application logs using kubectl.
- [ ] Understand Loki and Fluent Bit.
- [ ] Deploy Loki and Fluent Bit in a suitable test cluster.
- [ ] Query logs using LogQL.
- [ ] Review monitoring and logging troubleshooting scenarios.
- [ ] Revise all interview questions and answers.

---

## 25. Key Takeaways

1. Metrics Server provides resource metrics; Prometheus provides a full monitoring and time-series solution.
2. Prometheus uses scraping to collect metrics from targets.
3. Node Exporter exposes host metrics.
4. kube-state-metrics exposes Kubernetes object-state metrics.
5. Grafana visualizes metrics and logs.
6. Alertmanager handles alert routing and notifications.
7. Fluent Bit collects and forwards logs.
8. Loki stores and queries log streams.
9. PromQL is used for metrics; LogQL is used for logs.
10. Centralized monitoring and logging are essential for operating production Kubernetes environments.

## Next Module

**Module 23 – Kubernetes Troubleshooting**

We will cover real-world troubleshooting of Pods, Deployments, Services, networking, DNS, storage, scheduling, resource issues, kubelet, cluster components and application failures.