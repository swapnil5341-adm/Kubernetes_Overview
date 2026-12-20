**File:** `jenkins/jenkins-setup.md`

# Jenkins Setup for Kubernetes CI/CD

## Prerequisites

- Jenkins installed and accessible.
- A Jenkins agent with Git, Docker CLI and required build tools.
- Docker daemon access for the build agent.
- Docker Hub account and repository.
- GitHub repository containing the application.

## 1. Install required Jenkins plugins

From **Manage Jenkins → Plugins**, install or verify:

- Pipeline
- Git
- Credentials Binding
- GitHub integration (if using GitHub webhooks)

Plugin availability and names can vary by Jenkins version.

## 2. Configure Docker access

On a Linux build agent:

```bash
docker version
docker info
```

If the agent cannot access the daemon, check the Docker service and socket permissions.

```bash
sudo systemctl status docker
ls -l /var/run/docker.sock
```

Adding a Jenkins user to the Docker group grants highly privileged access to the host. Prefer an isolated, dedicated build agent and consider a rootless or daemonless image-building approach where appropriate.

## 3. Configure Docker Hub credentials

1. Open **Manage Jenkins → Credentials**.
2. Select the appropriate credential store and domain.
3. Add a Username with password credential.
4. Enter your Docker Hub username.
5. Use a Docker Hub access token as the password.
6. Set the ID to `dockerhub-credentials`.

## 4. Create a Pipeline job

1. Select **New Item**.
2. Enter a job name, such as `myapp-ci`.
3. Select **Pipeline**.
4. Under Pipeline, select **Pipeline script from SCM**.
5. Select Git.
6. Enter the application repository URL.
7. Configure credentials if the repository is private.
8. Set the branch, such as `main`.
9. Set Script Path to `Jenkinsfile`.
10. Save and run the job.

## 5. Verify pipeline execution

Review the Jenkins console output for:

- Successful checkout.
- Successful tests.
- Docker image build.
- Registry authentication.
- Successful image push.

Check the image in Docker Hub and verify its commit-based tag.

## 6. Production considerations

- Use a dedicated Jenkins agent.
- Use restricted credentials.
- Avoid building untrusted pull requests with privileged credentials.
- Use image scanning.
- Pin dependencies and base images where appropriate.
- Keep deployment configuration in version control.
- Separate development, staging and production deployment permissions.