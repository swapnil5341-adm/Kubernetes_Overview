**File:** `argocd/gitops-workflow.md`

# Jenkins and Argo CD – End-to-End GitOps Workflow

## 1. Repository design

Use two repositories for this exercise.

### Application repository

```text
myapp/
├── main.py
├── requirements.txt
├── Dockerfile
└── Jenkinsfile
```

### GitOps repository

```text
kubernetes-gitops/
└── applications/
    └── myapp/
        ├── deployment.yaml
        ├── service.yaml
        └── kustomization.yaml
```

## 2. Configure Jenkins

Create these credentials:

| Credential ID | Purpose |
|---|---|
| `dockerhub-credentials` | Push images to Docker Hub |
| `gitops-repo-credentials` | Push changes to the GitOps repository |

Use a narrowly scoped GitHub token or SSH key with access only to the GitOps repository.

## 3. CI pipeline stages

The Jenkins pipeline should:

1. Check out application code.
2. Run tests.
3. Build the Docker image.
4. Tag the image with the Git commit SHA.
5. Push the image to Docker Hub.
6. Clone the GitOps repository.
7. Update the Kustomize image tag.
8. Commit and push the configuration change.

The following is a conceptual shell sequence for the final stages. Add it to your pipeline after the image has been pushed, using the Git credentials configured in Jenkins:

```bash
git clone https://github.com/YOUR_ORG/kubernetes-gitops.git

cd kubernetes-gitops/applications/myapp

# Update the image tag in kustomization.yaml.
# Use a controlled script or yq to perform the update.

git diff
git status

# Commit only the intended deployment change.
git add kustomization.yaml
git commit -m "Deploy myapp ${IMAGE_TAG}"
git push origin main
```

For private repositories, configure credentials securely. Do not embed tokens in repository URLs or shell commands that may be recorded in logs.

## 4. Argo CD synchronization

Argo CD monitors the configured Git repository and path.

When Jenkins pushes a new commit:

```text
GitOps repository changes
          |
          v
      Argo CD detects change
          |
          v
    Generates desired manifests
          |
          v
     Compares live resources
          |
          v
       Synchronizes cluster
          |
          v
    Kubernetes rolls out Pods
```

## 5. Verify deployment

```bash
kubectl get applications -n argocd

kubectl get deployment,pods,service -n myapp

kubectl rollout status deployment/myapp -n myapp
```

Check the running image:

```bash
kubectl get deployment myapp \
  -n myapp \
  -o jsonpath='{.spec.template.spec.containers[0].image}'

echo
```

## 6. Test GitOps self-healing

In your lab, manually change the live Deployment image:

```bash
kubectl set image deployment/myapp \
  myapp=nginx:stable \
  -n myapp
```

If automated synchronization and self-healing are enabled, Argo CD should detect the drift and restore the Git-declared image.

Check:

```bash
kubectl get application myapp -n argocd
kubectl get deployment myapp -n myapp
```

## 7. Test Git-based rollback

1. Identify the last working GitOps commit.
2. Revert the commit that introduced the faulty image.
3. Push the revert commit.
4. Wait for Argo CD to synchronize.
5. Verify the Deployment image and Pod health.

Example:

```bash
git log --oneline
git revert COMMIT_ID
git push origin main
```

## 8. Important operational rule

Once Argo CD manages an application, Git should be the normal source of deployment changes.

Do not use `kubectl set image` as the routine release process. Use Git commits or pull requests to change the image reference, then let Argo CD reconcile the cluster.