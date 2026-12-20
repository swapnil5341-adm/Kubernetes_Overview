# Module 21: Kubernetes Helm Package Manager

## 1. What is Helm?

Helm is a package manager for Kubernetes.

It helps you define, install, upgrade, configure and manage Kubernetes applications using reusable packages called Helm Charts.

Think of Helm as the equivalent of:

| Platform | Package manager |
|---|---|
| Ubuntu/Debian | APT |
| RHEL/Fedora | DNF/YUM |
| macOS | Homebrew |
| Kubernetes | Helm |

Just as APT installs and manages Linux software packages, Helm installs and manages Kubernetes application packages.

### Why do we need Helm?

Without Helm, you might maintain multiple YAML files:

```text
nginx-app/
├── deployment.yaml
├── service.yaml
├── configmap.yaml
├── ingress.yaml
├── pvc.yaml
└── hpa.yaml
```

If you want to deploy the same application into development, staging and production, you may end up maintaining different copies of these manifests.

For example:

Development:
- 1 replica
- Lower resource requests
- Development image tag

Production:
- 5 replicas
- Higher resource requests
- Production image tag

Helm allows you to keep reusable templates and provide different values for each environment.

## 2. Helm Architecture

Helm 3 uses a client-based architecture and communicates directly with the Kubernetes API server using your configured Kubernetes access credentials.

```text
               Helm CLI
                  |
                  |
          Kubernetes API Server
                  |
                  |
          Kubernetes Resources
                  |
          +-------+-------+
          |       |       |
        Pod    Service  ConfigMap
```

Helm does not require Tiller.

### Important Helm components

**1. Helm CLI**

The command-line tool used to create charts, install applications, upgrade releases and manage repositories.

**2. Chart**

A package containing templates, default values, metadata and other files needed to deploy an application.

**3. Release**

An installed instance of a Helm Chart.

You can install the same chart multiple times and create different releases.

**4. Repository**

A location where packaged Helm Charts are stored and distributed.

**5. Values**

Configuration values used to customize chart templates.

**6. Templates**

Kubernetes YAML files containing Go template expressions. Helm renders these templates into normal Kubernetes manifests.

## 3. Install Helm

Helm can be installed on Linux, macOS and Windows.

Official documentation:

https://helm.sh/docs/intro/install/

### Linux installation

Using the official installation script:

```bash
curl -fsSL -o get_helm.sh \
https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3

chmod 700 get_helm.sh

./get_helm.sh
```

Alternatively, install through your operating system's supported package manager.

### macOS installation

Using Homebrew:

```bash
brew install helm
```

### Verify installation

```bash
helm version
```

Check available commands:

```bash
helm help
```

## 4. Helm Chart Structure

A Helm Chart is a directory containing files that define an application.

Example:

```text
nginx-chart/
├── Chart.yaml
├── values.yaml
├── charts/
├── templates/
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── configmap.yaml
│   ├── _helpers.tpl
│   └── NOTES.txt
└── .helmignore
```

### Chart.yaml

Contains chart metadata.

Example:

```yaml
apiVersion: v2
name: nginx-chart
description: A Helm chart for deploying Nginx
type: application
version: 0.1.0
appVersion: "1.27.0"
```

Important fields:

| Field | Description |
|---|---|
| apiVersion | Chart format version |
| name | Chart name |
| description | Chart description |
| type | application or library |
| version | Helm chart version |
| appVersion | Application version |

**Important:** `version` and `appVersion` are different.

- `version` identifies the chart package version.
- `appVersion` identifies the application version being packaged.

Changing application configuration does not automatically require changing the chart version, but chart releases should be versioned deliberately.

### values.yaml

Contains default configuration values.

Example:

```yaml
replicaCount: 2

image:
  repository: nginx
  tag: "1.27"
  pullPolicy: IfNotPresent

service:
  type: ClusterIP
  port: 80

resources:
  requests:
    cpu: 100m
    memory: 128Mi
  limits:
    cpu: 500m
    memory: 256Mi
```

These values are referenced by templates.

### templates/

Contains Kubernetes resource templates.

Examples:

- Deployment
- Service
- Ingress
- ConfigMap
- Secret
- PersistentVolumeClaim
- HPA

Helm processes these files and renders Kubernetes manifests using the provided values.

### _helpers.tpl

Contains reusable template definitions.

For example, you can define a common naming convention once and reuse it across Deployment, Service and other resources.

### NOTES.txt

Contains information displayed after installing or upgrading a chart.

For example, it may show how to access an application.

### .helmignore

Defines files and directories that should be excluded when packaging a chart.

It works similarly to `.gitignore`, but for Helm chart packaging.

## 5. Create Your First Helm Chart

Use the following command:

```bash
helm create nginx-chart
```

Helm generates a starter chart structure.

Inspect it:

```bash
tree nginx-chart
```

Or:

```bash
find nginx-chart -maxdepth 3 -type f
```

The generated chart includes example templates and default configuration.

For this module, we'll build our own simplified Nginx chart rather than relying on every generated starter template.

## 6. Helm Templates

Helm templates use the Go templating language.

Example:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-nginx
spec:
  replicas: {{ .Values.replicaCount }}
```

Explanation:

| Expression | Meaning |
|---|---|
| `.Release.Name` | Name of the Helm release |
| `.Chart.Name` | Chart name |
| `.Chart.Version` | Chart version |
| `.Values` | Values supplied to the chart |
| `.Release.Namespace` | Release namespace |
| `.Release.Service` | Helm release management service identifier |

When Helm renders this template, it substitutes values and produces normal Kubernetes YAML.

For example:

```yaml
metadata:
  name: my-nginx-nginx
spec:
  replicas: 2
```

## 7. Helm Template Functions

Helm supports template functions that help manipulate values.

### quote

Wraps a value in quotation marks.

```yaml
image: {{ .Values.image.repository | quote }}
```

### default

Uses a default value if the provided value is empty or not set.

```yaml
replicas: {{ .Values.replicaCount | default 2 }}
```

### upper

Converts a string to uppercase.

```yaml
environment: {{ .Values.environment | upper }}
```

### lower

Converts a string to lowercase.

```yaml
environment: {{ .Values.environment | lower }}
```

### required

Makes a value mandatory.

```yaml
image: {{ required "image.repository is required" .Values.image.repository }}
```

### indent and nindent

Useful for formatting nested YAML.

```yaml
resources:
{{- toYaml .Values.resources | nindent 12 }}
```

`nindent` adds a newline and indentation.

### toYaml

Converts an object or map into YAML.

```yaml
{{- toYaml .Values.nodeSelector | nindent 8 }}
```

## 8. Helm Release Management

A release is an installed instance of a chart.

For example:

```bash
helm install my-nginx ./nginx-chart
```

Here:

- `my-nginx` is the release name.
- `./nginx-chart` is the chart location.

List releases:

```bash
helm list
```

List releases in all namespaces:

```bash
helm list -A
```

Get release information:

```bash
helm status my-nginx
```

View release history:

```bash
helm history my-nginx
```

Uninstall a release:

```bash
helm uninstall my-nginx
```

## 9. Helm Repositories

Helm repositories store and distribute charts.

Add a repository:

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
```

List repositories:

```bash
helm repo list
```

Update repository indexes:

```bash
helm repo update
```

Search charts in configured repositories:

```bash
helm search repo nginx
```

Search for a specific chart:

```bash
helm search repo bitnami/nginx
```

Show chart information:

```bash
helm show chart bitnami/nginx
```

Show default values:

```bash
helm show values bitnami/nginx
```

Show all chart information:

```bash
helm show all bitnami/nginx
```

Repository indexes are local metadata. Run `helm repo update` to refresh them before searching for recently published chart versions.

## 10. Install Charts from Repositories

Example:

```bash
helm install web-server bitnami/nginx
```

Specify a namespace:

```bash
helm install web-server bitnami/nginx \
  --namespace web \
  --create-namespace
```

Specify a particular chart version:

```bash
helm install web-server bitnami/nginx \
  --version CHART_VERSION \
  --namespace web \
  --create-namespace
```

The chart version is not necessarily the same as the Nginx application version.

Check the available chart versions using:

```bash
helm search repo bitnami/nginx --versions
```

## 11. Customize Charts Using values.yaml

You can override default chart values in different ways.

### Method 1: Custom values file

```bash
helm install my-nginx ./nginx-chart \
  -f custom-values.yaml
```

### Method 2: Set individual values

```bash
helm install my-nginx ./nginx-chart \
  --set replicaCount=3
```

### Method 3: Set multiple values

```bash
helm install my-nginx ./nginx-chart \
  --set replicaCount=3 \
  --set service.type=NodePort
```

### Method 4: Set values from a YAML file

```bash
helm upgrade my-nginx ./nginx-chart \
  -f production-values.yaml
```

### Values precedence

In general, values supplied by the user override chart defaults.

For example:

```text
Chart values.yaml
       |
       v
User supplied -f file
       |
       v
Command line --set
       |
       v
Final rendered configuration
```

When multiple values files are provided, later files take precedence for overlapping keys. Command-line overrides take precedence over values files.

## 12. Helm Upgrade

When an application needs a new version or configuration, use `helm upgrade`.

Example:

```bash
helm upgrade my-nginx ./nginx-chart \
  --set replicaCount=4
```

You can also use:

```bash
helm upgrade --install my-nginx ./nginx-chart
```

This command:

- Installs the release if it does not exist.
- Upgrades the release if it already exists.

This is particularly useful in CI/CD pipelines.

## 13. Helm Rollback

Helm maintains release revision history.

If an upgrade causes a problem, you can roll back to an earlier revision.

View history:

```bash
helm history my-nginx
```

Example:

```text
REVISION  STATUS
1         superseded
2         deployed
3         failed
```

Rollback to revision 2:

```bash
helm rollback my-nginx 2
```

Check the release:

```bash
helm status my-nginx
```

Rollback creates a new revision representing the rollback operation.

Important: Helm rollback restores the chart-managed Kubernetes release configuration. It does not automatically reverse database migrations, external service changes or all persistent data changes.

## 14. Helm Rendering and Debugging

Before installing a chart, you should validate and inspect its rendered manifests.

### helm lint

Checks a chart for common issues.

```bash
helm lint ./nginx-chart
```

### helm template

Renders templates locally without installing resources.

```bash
helm template my-nginx ./nginx-chart
```

Specify namespace:

```bash
helm template my-nginx ./nginx-chart \
  --namespace production
```

### helm install --dry-run

Simulates an installation and displays rendered resources.

```bash
helm install my-nginx ./nginx-chart \
  --dry-run \
  --debug
```

### helm upgrade --dry-run

Simulates an upgrade:

```bash
helm upgrade my-nginx ./nginx-chart \
  --dry-run \
  --debug
```

### helm get manifest

Shows the manifests stored for an installed release.

```bash
helm get manifest my-nginx
```

### helm get values

Shows user-supplied values:

```bash
helm get values my-nginx
```

Show computed values:

```bash
helm get values my-nginx --all
```

## 15. Helm Chart Dependencies

A chart can depend on other charts.

For example:

```text
my-application/
├── Chart.yaml
├── values.yaml
├── templates/
└── charts/
    ├── redis/
    └── postgresql/
```

Dependencies are defined in `Chart.yaml`.

Example:

```yaml
apiVersion: v2
name: my-application
version: 1.0.0

dependencies:
  - name: redis
    version: "20.0.0"
    repository: "https://charts.bitnami.com/bitnami"
```

Update dependencies:

```bash
helm dependency update ./my-application
```

Build dependencies using the lock file:

```bash
helm dependency build ./my-application
```

List dependencies:

```bash
helm dependency list ./my-application
```

A dependency can be enabled, disabled or configured through the parent chart's values.

## 16. Helm Hooks

Helm hooks allow you to execute Kubernetes resources at specific points in a release lifecycle.

Common hook events:

| Hook | When it runs |
|---|---|
| pre-install | Before installation |
| post-install | After installation |
| pre-upgrade | Before upgrade |
| post-upgrade | After upgrade |
| pre-delete | Before deletion |
| post-delete | After deletion |
| pre-rollback | Before rollback |
| post-rollback | After rollback |
| test | During Helm test execution |

Example:

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: database-migration
  annotations:
    "helm.sh/hook": pre-upgrade
spec:
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: migration
          image: busybox:1.36
          command: ["sh", "-c", "echo migration"]
```

This example demonstrates hook syntax only; a real migration Job must run the application's actual migration command and handle credentials, retries and completion.

Hooks can have their own lifecycle and deletion policies. They are not ordinary release resources in every respect, so plan their cleanup carefully.

## 17. Helm Tests

Helm supports chart tests using Kubernetes Pods or Jobs annotated with:

```yaml
helm.sh/hook: test
```

Run tests:

```bash
helm test my-nginx
```

Tests can verify that an installed application is responding correctly.

For example, a test Pod could send an HTTP request to the Service and fail if the application is unreachable.

## 18. Helm Secrets and Sensitive Values

Avoid committing plaintext production credentials to a Helm chart's `values.yaml`.

Important security practices:

1. Do not store real passwords in public repositories.
2. Avoid passing secrets through command-line arguments where shell history or process inspection may expose them.
3. Use Kubernetes Secrets with appropriate encryption-at-rest configuration.
4. Use external secret managers where appropriate.
5. Restrict access to Helm release information because release data can contain supplied values and rendered manifests.
6. Use RBAC to restrict who can install and upgrade releases.

Helm does not automatically make values secret.

Tools such as External Secrets Operator, Secrets Store CSI Driver and supported secret-management integrations can help manage sensitive information.

## 19. Helm in DevOps and CI/CD

Helm is commonly integrated with Jenkins, GitHub Actions, GitLab CI and Argo CD.

Example deployment workflow:

```text
Developer
   |
   v
Git Repository
   |
   v
CI Pipeline
   |
   +--> Build Docker Image
   |
   +--> Push Image to Registry
   |
   +--> Update Chart Values
   |
   v
Deploy with Helm
   |
   v
Kubernetes Cluster
   |
   v
Verify Deployment
```

Example Jenkins pipeline shell steps:

```bash
helm lint ./charts/nginx-chart

helm template nginx-release ./charts/nginx-chart

helm upgrade --install nginx-release \
  ./charts/nginx-chart \
  --namespace production \
  --create-namespace \
  -f ./charts/nginx-chart/environments/production-values.yaml
```

In production, use protected environments, reviewed configuration changes, appropriate credentials and explicit deployment approvals where required.

## 20. Helm vs kubectl

| Feature | kubectl | Helm |
|---|---|---|
| Main purpose | Manage Kubernetes resources | Package and manage applications |
| YAML | Applies Kubernetes manifests | Renders chart templates into manifests |
| Reusability | Requires your own reusable structure | Built-in chart and values model |
| Releases | No native application release history | Release revisions and rollback |
| Configuration | Manifest editing or overlays | Values files and overrides |
| Dependencies | External tooling or manual management | Chart dependency support |
| Typical use | Resource administration | Application packaging and deployment |

Helm does not replace kubectl. Both tools are commonly used together.

## 21. Helm Best Practices

1. Keep templates readable and modular.
2. Store environment-specific values in separate files.
3. Use meaningful chart and release versions.
4. Validate charts with `helm lint`.
5. Inspect rendered manifests before production deployment.
6. Avoid embedding credentials in chart repositories.
7. Use explicit chart versions for reproducible deployments.
8. Use `helm upgrade --install` in suitable deployment workflows.
9. Keep chart dependencies controlled and versioned.
10. Use rollback procedures, but do not assume they reverse external changes.
11. Keep application image versions explicit rather than relying on mutable tags.
12. Use chart repositories or OCI registries for distribution.
13. Use Git for chart source and review configuration changes.
14. Test charts in a non-production namespace before production.
15. Document required values and supported configuration options.

## 22. Troubleshooting

### Problem 1: Chart installation fails

Check:

```bash
helm lint ./nginx-chart

helm install my-nginx ./nginx-chart \
  --dry-run --debug
```

Possible reasons:
- Invalid templates.
- Incorrect values.
- Missing Kubernetes API resources.
- Insufficient RBAC permissions.

### Problem 2: Release is in failed status

Check:

```bash
helm list -A

helm status my-nginx -n default

helm history my-nginx -n default
```

Inspect Kubernetes resources:

```bash
kubectl get pods
kubectl get events --sort-by=.metadata.creationTimestamp
```

### Problem 3: Upgrade fails

Check:

```bash
helm upgrade my-nginx ./nginx-chart \
  --dry-run --debug
```

Also inspect the release history and Kubernetes events.

### Problem 4: Incorrect values are applied

Check:

```bash
helm get values my-nginx

helm get values my-nginx --all
```

Render the chart with the intended values:

```bash
helm template my-nginx ./nginx-chart \
  -f production-values.yaml
```

### Problem 5: Release already exists

Check:

```bash
helm list -A
```

If you intend to upgrade an existing release, use:

```bash
helm upgrade my-nginx ./nginx-chart
```

If you want install-or-upgrade behavior, use:

```bash
helm upgrade --install my-nginx ./nginx-chart
```

## 23. Interview Questions and Answers

### Beginner

**1. What is Helm in Kubernetes?**

Helm is a Kubernetes package manager used to package, configure, install, upgrade and manage applications using reusable charts.

**2. What is a Helm Chart?**

A Helm Chart is a package containing metadata, default values, templates and optional dependencies required to deploy an application to Kubernetes.

**3. What is a Helm Release?**

A release is an installed instance of a Helm Chart. Multiple releases can be created from the same chart with different names and configurations.

**4. What is values.yaml?**

It is the default configuration file of a chart. Templates use values from this file to generate Kubernetes manifests.

**5. What is Chart.yaml?**

It contains chart metadata such as name, description, chart version, application version and dependencies.

**6. What is the difference between chart version and appVersion?**

Chart version identifies the Helm package version. `appVersion` identifies the application version that the chart deploys.

**7. What is a Helm repository?**

A Helm repository is a location used to distribute Helm charts and their version indexes.

**8. What is the purpose of `helm install`?**

It installs a chart and creates a release in the Kubernetes cluster.

**9. What is the purpose of `helm list`?**

It displays Helm releases in the selected namespace, or all namespaces when used with `-A`.

**10. What is the purpose of `helm uninstall`?**

It removes an installed Helm release and its associated release-managed resources, subject to resource and hook behavior.

### Intermediate

**11. What is the difference between `helm install` and `helm upgrade`?**

`helm install` creates a new release. `helm upgrade` updates an existing release with a new chart or configuration.

**12. What does `helm upgrade --install` do?**

It installs a release if it does not exist and upgrades it if it already exists. It is commonly used in CI/CD deployment scripts.

**13. What is the purpose of `_helpers.tpl`?**

It stores reusable named template definitions such as common labels, names and selectors.

**14. What is the purpose of `helm template`?**

It renders chart templates locally into Kubernetes YAML without installing the chart.

**15. What is `helm lint`?**

It checks a chart for common structural and template problems.

**16. What is the difference between `helm rollback` and `helm upgrade`?**

Upgrade deploys a new release configuration. Rollback returns to a previous release revision by creating a new revision based on the earlier configuration.

**17. What is a Helm dependency?**

A dependency is another chart required by a parent chart. For example, an application chart might depend on a Redis chart.

**18. What are Helm hooks?**

Hooks are Kubernetes resources executed at particular points in a Helm release lifecycle, such as pre-install or post-upgrade.

**19. How do you pass custom values during installation?**

Use `-f custom-values.yaml` to supply a values file or `--set key=value` to override individual values.

**20. How can you inspect the manifests generated by a Helm chart?**

Use `helm template RELEASE_NAME CHART_PATH` to render the manifests locally, or `helm get manifest RELEASE_NAME` to inspect the stored manifests of an installed release.

### Advanced

**21. Does Helm 3 use Tiller?**

No. Helm 3 removed Tiller. The Helm CLI communicates directly with the Kubernetes API server using the user's configured credentials.

**22. How does Helm maintain release history?**

Helm stores release information in the Kubernetes cluster, commonly using Secrets as the storage backend. It maintains revision history for operations such as upgrades and rollbacks.

**23. Does Helm rollback restore database data?**

No. Helm rollback restores the chart-managed release configuration, but it does not automatically reverse database migrations or restore persistent application data.

**24. What happens if a chart upgrade fails?**

The release may enter a failed state. You can inspect its status and history, troubleshoot the underlying Kubernetes resources and roll back when appropriate. `--atomic` can also be used to request automatic rollback behavior on failure.

**25. What is the difference between `helm get values` and `helm get values --all`?**

The normal command shows user-supplied values. The `--all` option shows computed values, including chart defaults.

**26. What is an OCI-based Helm chart registry?**

It is a container registry that supports storing and distributing Helm charts using the OCI artifact format.

**27. How can you package a Helm chart?**

Use:

```bash
helm package ./nginx-chart
```

This generates a versioned `.tgz` chart archive.

**28. How do you make Helm deployments reproducible?**

Use version-controlled chart source, explicit chart and dependency versions, controlled image tags or digests, reviewed environment values and consistent deployment procedures.

**29. How would you use Helm in Jenkins CI/CD?**

After building and pushing an application image, Jenkins can validate the Helm chart, update the image reference and run `helm upgrade --install` against the target cluster using securely configured Kubernetes credentials.

**30. What is the difference between Helm and Argo CD?**

Helm is a package manager that renders and manages Kubernetes application releases. Argo CD is a GitOps continuous-delivery controller that continuously reconciles the cluster with the desired configuration stored in Git. Argo CD can deploy Helm charts as part of its application management workflow.

## 24. Helm Command Cheat Sheet

| Task | Command |
|---|---|
| Check version | `helm version` |
| Create chart | `helm create CHART` |
| Add repository | `helm repo add NAME URL` |
| List repositories | `helm repo list` |
| Update repositories | `helm repo update` |
| Search charts | `helm search repo KEYWORD` |
| Show chart info | `helm show chart CHART` |
| Show values | `helm show values CHART` |
| Install chart | `helm install RELEASE CHART` |
| List releases | `helm list -A` |
| Check release | `helm status RELEASE` |
| Upgrade release | `helm upgrade RELEASE CHART` |
| Install or upgrade | `helm upgrade --install RELEASE CHART` |
| Rollback | `helm rollback RELEASE REVISION` |
| Release history | `helm history RELEASE` |
| Uninstall | `helm uninstall RELEASE` |
| Render templates | `helm template RELEASE CHART` |
| Validate chart | `helm lint CHART` |
| Package chart | `helm package CHART` |
| Get manifests | `helm get manifest RELEASE` |
| Get values | `helm get values RELEASE` |
| Update dependencies | `helm dependency update CHART` |
| Run tests | `helm test RELEASE` |

## 25. Completion Checklist

- [ ] Understand Helm architecture.
- [ ] Install Helm CLI.
- [ ] Understand Helm Charts and Releases.
- [ ] Understand Chart.yaml and values.yaml.
- [ ] Understand Helm templates.
- [ ] Understand template functions.
- [ ] Create a custom chart.
- [ ] Install a chart.
- [ ] Use custom values files.
- [ ] Install charts from repositories.
- [ ] Upgrade a release.
- [ ] Roll back a release.
- [ ] Inspect chart templates and rendered YAML.
- [ ] Understand chart dependencies.
- [ ] Understand Helm hooks and tests.
- [ ] Package a chart.
- [ ] Understand Helm in CI/CD.
- [ ] Understand Helm security practices.
- [ ] Complete the practical Nginx chart lab.

## 26. Key Takeaways

1. Helm is the package manager for Kubernetes applications.
2. Charts contain templates, values and metadata.
3. Releases are installed instances of charts.
4. `values.yaml` provides configurable defaults.
5. Helm templates generate Kubernetes manifests.
6. `helm upgrade --install` is useful for deployment automation.
7. Helm maintains release revision history.
8. Rollback does not automatically restore external data.
9. Helm can manage chart dependencies.
10. Helm works alongside kubectl and GitOps tools such as Argo CD.

## Next Module: Kubernetes Monitoring and Logging

Module 22 will cover:

- Kubernetes monitoring architecture.
- Prometheus installation and configuration.
- Prometheus metrics and exporters.
- Grafana dashboards.
- Alertmanager and alert rules.
- Node Exporter and kube-state-metrics.
- Kubernetes application monitoring.
- Centralized logging.
- Fluent Bit and Loki.
- Log collection and troubleshooting.
- Practical monitoring and alerting labs.