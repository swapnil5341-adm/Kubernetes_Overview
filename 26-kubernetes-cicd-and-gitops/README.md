# Module 26 – Kubernetes CI/CD and GitOps

## Overview

In production environments, applications are frequently updated. Manually building Docker images, pushing them to registries and applying Kubernetes manifests becomes difficult to manage as the number of applications and environments increases.

CI/CD and GitOps help automate this process.

This module covers:

- CI/CD fundamentals.
- Jenkins architecture and pipeline stages.
- Building Docker images using Jenkins.
- Pushing images to Docker Hub.
- Deploying applications to Kubernetes.
- Argo CD architecture and installation.
- GitOps principles and workflows.
- Automated synchronization and self-healing.
- Deployment rollback and troubleshooting.

---

# 1. Understanding CI/CD

CI/CD stands for Continuous Integration and Continuous Delivery or Continuous Deployment.

## 1.1 Continuous Integration (CI)

Continuous Integration is the practice of frequently integrating code changes into a shared repository and automatically validating those changes.

Typical CI activities:

1. Developer pushes code to Git.
2. Jenkins detects the change.
3. Jenkins checks out the source code.
4. Dependencies are installed.
5. Tests are executed.
6. Docker image is built.
7. Image is pushed to a container registry.

## 1.2 Continuous Delivery vs Continuous Deployment

| Continuous Delivery | Continuous Deployment |
|---|---|
| Changes are automatically built and tested | Changes are automatically built, tested and released |
| Production release may require approval | Production release happens automatically when checks pass |
| Human approval can be part of the workflow | No manual production release approval is required in the normal path |

## 1.3 Traditional CI/CD architecture

```text
Developer
   |
   v
Git Repository
   |
   v
Jenkins Pipeline
   |
   +------------------+
   |                  |
   v                  v
Build and Test    Build Docker Image
                      |
                      v
                Docker Registry
                      |
                      v
              Kubernetes Cluster
                      |
                      v
              Running Application
```

Jenkins can deploy directly to Kubernetes using credentials and tools such as kubectl or Helm.

However, this is not the only deployment architecture. In this module, we will also use GitOps with Argo CD.

---

# 2. Jenkins Architecture

Jenkins is an automation server used to implement CI/CD pipelines.

## 2.1 Jenkins components

### Jenkins Controller

The controller manages:

- Pipeline execution coordination.
- Job configuration.
- Build scheduling.
- Credentials.
- Plugin management.
- Build history and logs.

### Jenkins Agent

Agents execute pipeline workloads.

An agent can:

- Check out source code.
- Run tests.
- Build Docker images.
- Execute scripts.
- Run deployment commands.

For production, avoid running all workloads directly on the controller. Use dedicated agents with the required tools and permissions.

## 2.2 Jenkins pipeline

A Jenkins Pipeline is a sequence of automated stages.

Example:

```text
Pipeline
   |
   +--> Checkout
   |
   +--> Install Dependencies
   |
   +--> Run Tests
   |
   +--> Build Docker Image
   |
   +--> Push Image
   |
   +--> Update Deployment Configuration
   |
   +--> Deploy / Trigger GitOps Sync
```

## 2.3 Declarative vs Scripted Pipeline

| Declarative Pipeline | Scripted Pipeline |
|---|---|
| Structured syntax | Groovy-based scripting |
| Uses `pipeline {}` | Uses `node {}` |
| Easier to read and maintain | More flexible |
| Good default for most pipelines | Useful for complex custom logic |

Example declarative pipeline:

```groovy
pipeline {
    agent any

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build') {
            steps {
                sh 'echo Building application'
            }
        }
    }
}
```

## 2.4 Jenkins credentials

Never hardcode credentials in a Jenkinsfile.

Store sensitive information in Jenkins Credentials:

- Docker Hub username and access token.
- Git credentials.
- Kubernetes credentials, only if direct deployment is required.
- Cloud provider credentials.

Reference credentials using Jenkins credential IDs.

Example:

```groovy
withCredentials([
    usernamePassword(
        credentialsId: 'dockerhub-credentials',
        usernameVariable: 'DOCKER_USER',
        passwordVariable: 'DOCKER_TOKEN'
    )
]) {
    sh '''
        echo "$DOCKER_TOKEN" |
        docker login -u "$DOCKER_USER" --password-stdin
    '''
}
```

Avoid printing secrets in logs. Use scoped credentials and rotate tokens regularly.

---

# 3. Building and Pushing Docker Images with Jenkins

A common CI workflow is to build a Docker image whenever code is pushed.

## 3.1 Required components

- Jenkins controller and an appropriate agent.
- Git repository containing application source code.
- Docker or a compatible image-building tool on the agent.
- Docker Hub or another container registry.
- Jenkins credentials for the registry.

The example in this module uses Docker CLI. The Jenkins agent must have permission to use the Docker daemon. Access to the Docker socket is highly privileged and should be treated as a security-sensitive capability.

## 3.2 Image tagging strategy

Avoid using only the `latest` tag in automated deployments.

Better tags include:

```text
myapp:build-105
myapp:1.2.0
myapp:git-a1b2c3d
```

A Git commit-based tag makes it easier to identify which source revision produced an image.

Example:

```bash
docker build -t myapp:git-a1b2c3d .
docker push myapp:git-a1b2c3d
```

For reproducible deployments, consider using image digests rather than relying exclusively on mutable tags.

---

# 4. Deploying Applications to Kubernetes

After an image is pushed, Kubernetes needs a desired configuration that references that image.

A typical application deployment consists of:

- Deployment: Manages application Pods.
- Service: Provides a stable network endpoint.
- ConfigMap: Stores non-sensitive configuration.
- Secret: Stores sensitive configuration.
- Ingress or Gateway: Exposes HTTP applications when the relevant controller is installed.

For this module, we use a Deployment and ClusterIP Service.

## 4.1 Deployment workflow

```text
New Application Code
        |
        v
     Jenkins
        |
        v
   Docker Build
        |
        v
  Push Image to Registry
        |
        v
 Update Kubernetes Image Reference
        |
        v
  Kubernetes Deployment
        |
        v
      New Pods
```

## 4.2 Direct deployment with Jenkins

Jenkins can update a Deployment using:

```bash
kubectl set image deployment/myapp \
  myapp=DOCKERHUB_USER/myapp:git-a1b2c3d
```

Then verify:

```bash
kubectl rollout status deployment/myapp
kubectl get pods
kubectl get deployment myapp
```

This approach requires Jenkins to have Kubernetes API access and appropriate RBAC permissions.

It can work well, but Jenkins becomes responsible for changing live cluster state. GitOps offers another model in which the desired configuration is committed to Git and a dedicated controller applies it.

---

# 5. Introduction to GitOps

## 5.1 What is GitOps?

GitOps is an operational model in which Git stores the desired state of infrastructure and applications.

A GitOps controller continuously compares:

- Desired state defined in Git.
- Actual state running in Kubernetes.

When differences are detected, the controller can synchronize the cluster with Git, depending on its configuration.

Git becomes the source of truth for the declared deployment configuration.

## 5.2 GitOps principles

1. Declarative configuration: Describe the desired state.
2. Version control: Store configuration in Git.
3. Automated delivery: A controller applies the declared configuration.
4. Continuous reconciliation: Detect and correct drift.

## 5.3 Traditional CI/CD vs GitOps

| Traditional CI/CD | GitOps |
|---|---|
| Pipeline may push changes directly to cluster | GitOps controller pulls desired state from Git |
| Pipeline needs deployment credentials | Controller accesses Kubernetes from inside or through its configured connection |
| Pipeline performs deployment actions | Controller reconciles declared state |
| Cluster state may be changed outside Git | Git is the source of truth for managed resources |

GitOps does not replace CI. CI still builds and tests application artifacts. GitOps focuses on delivery and reconciliation of the desired deployment state.

## 5.4 GitOps architecture using Argo CD

```text
       Developer
           |
           v
      Git Source Code
           |
           v
        Jenkins
           |
           v
    Build and Test
           |
           v
     Docker Image
           |
           v
    Container Registry
           |
           v
  Update Kubernetes Manifest
           |
           v
   GitOps Configuration Repo
           |
           v
         Argo CD
           |
           v
    Kubernetes API Server
           |
           v
   Kubernetes Resources
           |
           v
      Running Pods
```

Argo CD monitors the Git repository and compares its declared state with the live cluster state.

---

# 6. Argo CD

## 6.1 What is Argo CD?

Argo CD is a declarative GitOps continuous delivery tool for Kubernetes.

It continuously monitors Git repositories and synchronizes Kubernetes resources with the desired configuration stored there.

Argo CD supports configuration sources such as:

- Plain Kubernetes YAML.
- Kustomize.
- Helm.
- Jsonnet.
- Plugins.

## 6.2 Argo CD architecture

Important components include:

### API Server

Provides the Argo CD API and user interface. It handles application management and authentication-related requests.

### Repository Server

Connects to Git repositories and generates Kubernetes manifests from the configured source.

### Application Controller

Monitors applications and compares live cluster state with desired state. It performs reconciliation and synchronization.

### Redis

Provides caching and related internal state support.

### Repo credentials

Argo CD needs access to the configured source repository. Public repositories can be accessed without authentication; private repositories require suitable credentials.

## 6.3 Argo CD installation

Argo CD can be installed using its official installation manifests.

Example:

```bash
kubectl create namespace argocd

kubectl apply -n argocd \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
```

Check installation:

```bash
kubectl get pods -n argocd
kubectl get svc -n argocd
```

Wait for the components to become ready:

```bash
kubectl wait \
  --for=condition=Ready pods \
  --all \
  -n argocd \
  --timeout=300s
```

The stable installation URL tracks the current stable release. For repeatable production installations, pin and review a specific Argo CD release rather than relying on a moving branch.

## 6.4 Accessing the Argo CD UI

For a lab environment, use port forwarding:

```bash
kubectl port-forward \
  svc/argocd-server \
  -n argocd 8080:443
```

Open:

```text
https://localhost:8080
```

Retrieve the initial administrator password:

```bash
kubectl get secret argocd-initial-admin-secret \
  -n argocd \
  -o jsonpath="{.data.password}" | base64 -d

echo
```

Log in using:

```text
Username: admin
Password: Output from the command above
```

Change the initial password and follow your organization's authentication and access-control practices.

---

# 7. Argo CD Application

An Argo CD Application defines:

- Which Git repository to monitor.
- Which path contains the manifests.
- Which target cluster to deploy to.
- Which namespace to use.
- Whether synchronization is manual or automated.

Example:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: myapp
  namespace: argocd
spec:
  project: default

  source:
    repoURL: https://github.com/ORG/kubernetes-gitops.git
    targetRevision: main
    path: applications/myapp

  destination:
    server: https://kubernetes.default.svc
    namespace: myapp

  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
```

Replace the repository URL with your actual GitOps repository.

Apply:

```bash
kubectl apply -f application.yaml
```

Inspect:

```bash
kubectl get applications -n argocd
kubectl describe application myapp -n argocd
```

## 7.1 Automated synchronization

With automated synchronization enabled, Argo CD can apply changes detected in Git.

### Prune

When enabled, Argo CD can remove resources that were previously managed by the Application but have been removed from the desired source.

### Self-heal

When enabled, Argo CD can correct live changes that differ from the desired Git configuration.

These settings should be chosen deliberately. Pruning and self-healing can have operational consequences, especially for stateful resources.

## 7.2 Manual synchronization

If automated synchronization is not enabled, changes can be reviewed and synchronized manually using the Argo CD UI or CLI.

Example:

```bash
argocd app sync myapp
```

Check status:

```bash
argocd app get myapp
argocd app list
```

---

# 8. GitOps Workflow

A recommended workflow:

1. Developer commits application code.
2. Jenkins checks out the source.
3. Jenkins runs tests.
4. Jenkins builds a Docker image.
5. Jenkins pushes the image to the registry.
6. Jenkins updates the image tag in the GitOps configuration repository.
7. The updated manifest is committed and pushed.
8. Argo CD detects the Git change.
9. Argo CD synchronizes Kubernetes resources.
10. Kubernetes performs the rollout.
11. The team verifies application health.

## 8.1 Separate source and configuration repositories

A common structure is:

```text
application-repo/
├── src/
├── tests/
├── Dockerfile
└── Jenkinsfile

gitops-repo/
└── applications/
    └── myapp/
        ├── deployment.yaml
        ├── service.yaml
        └── kustomization.yaml
```

Benefits:

- Application source and deployment configuration have separate responsibilities.
- Deployment changes are reviewable through pull requests.
- Argo CD can monitor configuration independently.
- The Git history records deployment changes.

You can also use a monorepo if that fits your team's workflow.

## 8.2 Important rule

When Argo CD manages a Deployment, avoid manually changing the live Deployment using `kubectl set image` as your normal release mechanism.

Instead, update the image reference in Git and let Argo CD synchronize it. Otherwise, self-healing may revert the manual change.

---

# 9. Rollbacks

GitOps makes rollback reviewable through Git history.

For example:

```text
Commit A -> Image v1
Commit B -> Image v2
Commit C -> Image v3
```

If v3 causes a problem, revert the configuration change that introduced it and push the revert commit.

Argo CD can then synchronize the previous desired state.

For an application managed directly by Kubernetes, you can also inspect Deployment rollout history:

```bash
kubectl rollout history deployment/myapp
kubectl rollout undo deployment/myapp
```

However, a manual rollback can create drift from Git. If Argo CD manages the Deployment, prefer reverting the Git change and letting Argo CD reconcile.

A rollback of Kubernetes manifests does not automatically roll back database migrations, external systems or persistent application data.

---

# 10. Security Best Practices

## Jenkins

- Use dedicated agents for builds.
- Do not run untrusted builds with privileged credentials.
- Avoid exposing the Docker socket to untrusted jobs.
- Store credentials in Jenkins Credentials.
- Restrict who can configure or execute privileged jobs.
- Use immutable image tags or digests.
- Scan images and dependencies.
- Keep Jenkins and plugins updated.

## Kubernetes

- Use dedicated ServiceAccounts.
- Apply least-privilege RBAC.
- Avoid giving CI pipelines cluster-admin access.
- Use resource requests and limits.
- Store secrets securely.
- Restrict network access where appropriate.

## Argo CD

- Use dedicated AppProjects and repository restrictions.
- Limit destination clusters and namespaces.
- Protect repository credentials.
- Configure RBAC for users and automation.
- Review changes before production synchronization.
- Be cautious with automated pruning.
- Do not expose the Argo CD UI publicly without appropriate security controls.

---

# 11. Troubleshooting

## Jenkins cannot connect to Docker

Check:

```bash
docker ps
docker info
sudo systemctl status docker
```

Possible causes:

- Docker daemon is not running.
- Jenkins agent does not have permission to access the Docker socket.
- Docker CLI is missing from the agent.
- Agent is running on a different host from the Docker daemon.

## Jenkins cannot push an image

Check:

- Registry credential ID.
- Registry username and token.
- Image name and tag.
- Docker login output.
- Registry permissions.
- Agent network access.

Do not print the token while debugging.

## Kubernetes cannot pull the image

Check:

```bash
kubectl describe pod POD_NAME
kubectl get events --sort-by=.lastTimestamp
```

Possible causes:

- Incorrect image name or tag.
- Private registry without imagePullSecret.
- Registry authentication failure.
- Image does not exist.
- Node cannot reach the registry.

## Argo CD application is OutOfSync

Check:

```bash
kubectl get applications -n argocd
kubectl describe application myapp -n argocd
```

Possible causes:

- Git source has changed.
- Live resource was changed manually.
- Desired manifest is invalid.
- Target namespace or destination is incorrect.
- Resource differences need review.

## Argo CD cannot access Git

Check:

- Repository URL.
- Branch or revision.
- Repository credentials.
- Network access.
- TLS certificate configuration.
- Repository server logs.

```bash
kubectl logs -n argocd \
  deployment/argocd-repo-server
```

## Application is not becoming Healthy

Inspect Kubernetes:

```bash
kubectl get pods -n myapp
kubectl get deployment -n myapp
kubectl describe pods -n myapp
kubectl logs -n myapp deployment/myapp
```

Argo CD reports application synchronization and health, but Kubernetes events, Pod conditions and application logs are essential for diagnosis.

---

# 12. Interview Questions and Answers

### Q1. What is CI/CD?

CI/CD is a software delivery practice that automates code integration, validation, packaging and release activities. CI focuses on integrating and testing code, while CD automates delivery or deployment.

### Q2. What is the difference between Continuous Delivery and Continuous Deployment?

Continuous Delivery keeps software ready for release but may require manual approval before production. Continuous Deployment automatically releases validated changes to production.

### Q3. What is Jenkins?

Jenkins is an automation server used to build CI/CD pipelines. It can integrate with source control, testing tools, container registries and deployment platforms.

### Q4. What is a Jenkins agent?

An agent is a machine or execution environment where Jenkins runs pipeline tasks. Agents help distribute workloads and isolate build environments.

### Q5. What is a Jenkinsfile?

A Jenkinsfile is a text file that defines a Jenkins Pipeline. It is commonly stored in the source repository so pipeline configuration can be version-controlled.

### Q6. What is the difference between Declarative and Scripted Pipeline?

Declarative Pipeline uses a structured syntax with a `pipeline` block and predefined sections. Scripted Pipeline uses Groovy scripting and provides greater flexibility.

### Q7. How do you securely store Docker Hub credentials in Jenkins?

Create a credential in Jenkins Credentials and reference its ID from the pipeline using `withCredentials`. Avoid hardcoding tokens in the Jenkinsfile or printing them in build logs.

### Q8. Why should you avoid using only the `latest` Docker image tag?

The `latest` tag is mutable and does not uniquely identify an image build. Commit-based tags, release tags or image digests provide better traceability and reproducibility.

### Q9. How can Jenkins deploy an application to Kubernetes?

Jenkins can use kubectl, Helm or another deployment tool with an appropriately scoped Kubernetes identity. It can update manifests or directly apply resources, depending on the deployment design.

### Q10. What is GitOps?

GitOps is an approach where Git stores the declarative desired state of infrastructure and applications. A controller continuously compares that state with the live environment and reconciles differences.

### Q11. What is Argo CD?

Argo CD is a Kubernetes GitOps continuous delivery tool. It monitors Git repositories and synchronizes Kubernetes resources with the declared configuration.

### Q12. What is the difference between Jenkins and Argo CD?

Jenkins is commonly used for CI tasks such as building, testing and publishing artifacts. Argo CD focuses on deploying and reconciling Kubernetes resources from Git.

### Q13. Does Argo CD build Docker images?

Argo CD is primarily a GitOps delivery controller, not a container image build system. Jenkins or another CI tool generally builds and pushes the image, then updates the GitOps configuration.

### Q14. What is an Argo CD Application?

An Application is a custom resource that describes a source repository, revision, manifest path, destination cluster and namespace, along with synchronization configuration.

### Q15. What is the purpose of the Argo CD Application Controller?

It monitors Application resources, compares the live cluster state with the desired manifests and performs reconciliation when synchronization is required.

### Q16. What is the purpose of the Argo CD Repository Server?

It accesses source repositories and generates Kubernetes manifests from the configured source, such as plain YAML, Helm or Kustomize.

### Q17. What does OutOfSync mean in Argo CD?

OutOfSync means that the live Kubernetes resources differ from the desired configuration generated from the Git source. It does not necessarily mean that the application is down.

### Q18. What does the selfHeal option do?

When automated synchronization and self-healing are enabled, Argo CD can correct changes made directly to managed live resources so they match the desired Git configuration.

### Q19. What does prune do in Argo CD?

Pruning removes resources managed by an Application when those resources are no longer present in its desired source. It must be configured carefully because it can delete resources.

### Q20. What is the difference between automated and manual synchronization?

Automated synchronization lets Argo CD apply detected Git changes automatically. Manual synchronization requires an operator or automation process to trigger the sync.

### Q21. How does GitOps help with rollback?

Git records deployment configuration changes. Reverting a bad configuration commit restores the previous desired state, which the GitOps controller can then synchronize.

### Q22. What happens if someone manually changes a Deployment managed by Argo CD?

The application can become OutOfSync. If automated self-healing is enabled, Argo CD can restore the resource to the state declared in Git.

### Q23. Why should CI and GitOps repositories sometimes be separated?

Separation provides clear ownership: the application repository stores source code and build instructions, while the GitOps repository stores deployment configuration. It also supports independent review and release workflows.

### Q24. How does Jenkins communicate with Argo CD in a GitOps workflow?

A common design is for Jenkins to update and push a new image reference to the GitOps repository. Argo CD detects the Git change and synchronizes the cluster. Jenkins does not need direct deployment access to the Kubernetes cluster in this model.

### Q25. What is the difference between Healthy and Synced in Argo CD?

Synced describes whether live resources match the desired manifests. Healthy describes the health assessment of the managed resources. An application can be Synced but not Healthy.

### Q26. Why should production Argo CD applications use restricted AppProjects?

AppProjects can restrict allowed repositories, destination clusters and namespaces, and permitted resource kinds. This reduces the risk of unauthorized or unintended deployments.

### Q27. What is a GitOps source of truth?

It is the version-controlled repository and revision that define the desired state of managed resources. Changes to that source are the normal mechanism for changing the deployment.

### Q28. How would you troubleshoot an Argo CD application stuck in Progressing?

Inspect the Application health details, Kubernetes Deployment and Pod status, events, readiness probes, image pulls and application logs. Determine which resource is preventing the workload from becoming healthy.

### Q29. Does reverting a Kubernetes manifest automatically revert database data?

No. GitOps rollback changes declared Kubernetes configuration. Database migrations, persistent data and external side effects need their own recovery or rollback strategy.

### Q30. Can Jenkins and Argo CD be used together?

Yes. Jenkins can build, test and publish application images and update the GitOps repository. Argo CD then deploys the committed configuration and continuously reconciles the cluster.

---

# 13. Command Cheat Sheet

| Command | Purpose |
|---|---|
| `docker build -t app:tag .` | Build an image |
| `docker push user/app:tag` | Push an image |
| `kubectl apply -f deployment.yaml` | Apply Kubernetes configuration |
| `kubectl rollout status deployment/app` | Check rollout |
| `kubectl rollout history deployment/app` | View revision history |
| `kubectl rollout undo deployment/app` | Undo a Deployment rollout |
| `kubectl get pods -A` | List Pods across namespaces |
| `kubectl get applications -n argocd` | List Argo CD Applications |
| `kubectl describe application app -n argocd` | Inspect an Application |
| `argocd app list` | List Applications using Argo CD CLI |
| `argocd app get app` | Inspect an Application |
| `argocd app sync app` | Trigger synchronization |
| `argocd app diff app` | Compare desired and live state |

---

# 14. Key Takeaways

1. Jenkins automates CI/CD pipeline stages.
2. Jenkins agents execute pipeline workloads.
3. Docker images should have traceable, preferably immutable identifiers.
4. Kubernetes deployments can be performed directly by CI tools.
5. GitOps uses Git as the source of truth for desired configuration.
6. Argo CD monitors Git and reconciles Kubernetes resources.
7. Self-heal corrects managed live-state drift.
8. Prune removes resources no longer declared in the source.
9. A Git revert is a natural GitOps rollback mechanism.
10. Jenkins and Argo CD complement each other: CI builds artifacts; GitOps delivers declared state.

---

# 15. Module Completion Checklist

- [ ] Understand CI and CD.
- [ ] Understand Jenkins controller and agents.
- [ ] Write a declarative Jenkinsfile.
- [ ] Build a Docker image from Jenkins.
- [ ] Push an image to Docker Hub.
- [ ] Understand Kubernetes deployment from Jenkins.
- [ ] Understand GitOps principles.
- [ ] Install Argo CD in a lab cluster.
- [ ] Access the Argo CD UI.
- [ ] Create an Argo CD Application.
- [ ] Understand automated synchronization.
- [ ] Understand self-heal and prune.
- [ ] Perform a Git-based rollback.
- [ ] Troubleshoot an OutOfSync application.
- [ ] Review all 30 interview questions and answers.

## Next Module

**Module 27 – Kubernetes Projects**

Hands-on projects:

1. Nginx Deployment.
2. Node.js Application.
3. MySQL StatefulSet.
4. WordPress Deployment.
5. Microservices Application.

Each project will include Kubernetes manifests, architecture, deployment steps, verification, troubleshooting and cleanup.