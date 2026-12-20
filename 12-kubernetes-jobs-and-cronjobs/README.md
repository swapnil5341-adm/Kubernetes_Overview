# Module 12 – Kubernetes Jobs and CronJobs

## 1. Introduction

Kubernetes supports different workload controllers depending on the type of application.

We have already covered:

- Pods
- Deployments
- ReplicaSets
- DaemonSets
- StatefulSets

These resources are commonly used to manage long-running applications.

But what if we want to execute a task only once?

For example:

- Run a database backup.
- Generate a report.
- Process a batch of files.
- Execute a database migration.
- Clean temporary files.
- Run a scheduled maintenance script.

We don't necessarily want these tasks to run continuously.

Kubernetes provides two resources for this purpose:

| Resource | Purpose |
|---|---|
| Job | Runs a task until successful completion |
| CronJob | Creates Jobs according to a recurring schedule |

---

# Part 1 – Kubernetes Jobs

## 2. What is a Kubernetes Job?

A Job is a Kubernetes workload resource that creates one or more Pods and ensures that a specified number of them successfully complete.

Unlike a Deployment, which continuously maintains running Pods, a Job focuses on task completion.

### Example

Suppose we need to generate a report.

```text
             Kubernetes Job
                    |
                 Creates
                    |
                  Pod
                    |
              Execute Script
                    |
             Generate Report
                    |
              Exit Successfully
                    |
               Job Complete
```

After successful execution, the Pod normally remains in the Completed state until it is cleaned up.

### Common Job use cases

| Use case | Example |
|---|---|
| Database backup | Run backup script |
| Database migration | Execute schema migration |
| Batch processing | Process uploaded files |
| Report generation | Generate daily reports |
| Data processing | Transform datasets |
| Maintenance | Remove expired records |

## 3. Job architecture

```text
              Kubernetes API Server
                       |
                       |
                    Job
                       |
                Job Controller
                       |
                       |
                 Creates Pod
                       |
                Executes Task
                       |
             +---------+---------+
             |                   |
          Success              Failure
             |                   |
        Job Complete        Retry according
                            to Job policy
```

The Job controller tracks successful completions and creates additional Pods when needed.

## 4. Basic Job YAML

Let's create a Job that prints a message and exits successfully.

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: hello-job

spec:
  template:
    spec:
      containers:
        - name: hello
          image: busybox:1.36
          command:
            - sh
            - -c
            - echo "Hello from Kubernetes Job"

      restartPolicy: Never
```

### Important fields

| Field | Purpose |
|---|---|
| apiVersion | Job API version |
| kind | Job |
| metadata | Job name and labels |
| spec | Job configuration |
| template | Pod specification |
| containers | Container executing the task |
| command | Command to execute |
| restartPolicy | Pod restart behavior |

### Important: restartPolicy

For Job Pods, the allowed restart policies are:

- `Never`
- `OnFailure`

`Always` is not allowed.

With `Never`, a failed container results in a failed Pod, and the Job controller can create another Pod depending on the Job retry policy.

With `OnFailure`, Kubernetes can restart the failed container within the same Pod.

For initial troubleshooting exercises, `Never` is useful because each attempt is easier to inspect.

## 5. Create and execute a Job

Apply the manifest:

```bash
kubectl apply -f manifests/job-basic.yaml
```

Check Job status:

```bash
kubectl get jobs
```

Check Pods:

```bash
kubectl get pods
```

Expected output may look like:

```text
NAME              READY   STATUS      RESTARTS
hello-job-xxxxx   0/1     Completed   0
```

Check logs:

```bash
kubectl logs job/hello-job
```

Describe Job:

```bash
kubectl describe job hello-job
```

Delete Job:

```bash
kubectl delete job hello-job
```

Deleting a Job also deletes its dependent Pods by default through Kubernetes garbage collection.

## 6. Job completions

The `completions` field specifies how many successful Pod completions are required for the Job to finish.

Example:

```yaml
spec:
  completions: 5
```

This means the Job must successfully complete five tasks.

For example, if the Job generates five independent reports, it must achieve five successful completions.

### Architecture

```text
                Job
                 |
          completions: 5
                 |
       +---------+---------+
       |         |         |
     Task 1    Task 2    Task 3
       |         |         |
    Success   Success   Success
                           |
                     More tasks
                           |
                    Task 4, Task 5
                           |
                    Job Complete
```

The number of concurrently running Pods is controlled separately by `parallelism`.

## 7. Job parallelism

The `parallelism` field specifies the desired number of Pods running concurrently.

Example:

```yaml
spec:
  completions: 5
  parallelism: 2
```

Meaning:

- Five successful completions are required.
- Up to two Pods should run concurrently.

### Example

```text
Total completions: 5
Parallelism: 2

Time 1: Task 1 + Task 2
Time 2: Task 3 + Task 4
Time 3: Task 5

Total successful tasks: 5
```

Actual execution timing depends on scheduling, resource availability, and task duration.

### Difference between completions and parallelism

| Field | Meaning |
|---|---|
| completions | Total successful executions required |
| parallelism | Desired number of concurrent executions |

This distinction is important in Kubernetes interviews.

## 8. Job retry and backoffLimit

What happens if a Job fails?

Kubernetes can retry failed work according to the Job's retry configuration.

The `backoffLimit` field controls how many Pod failures are tolerated before the Job is marked as failed.

Example:

```yaml
spec:
  backoffLimit: 3
```

This allows retries after failures, up to the configured failure threshold.

The default backoffLimit is 6.

Kubernetes uses an increasing delay between retries, subject to the Job controller's backoff behavior.

### Example scenario

```text
             Job
              |
            Pod 1
              |
            Failed
              |
            Retry
              |
            Pod 2
              |
            Failed
              |
            Retry
              |
            Pod 3
              |
            Success
              |
         Job Complete
```

Important:

- `backoffLimit` is not a guarantee of exactly that many total executions.
- It counts Pod failures according to Job failure accounting.
- `restartPolicy: OnFailure` can cause container restarts inside the same Pod.
- Use `activeDeadlineSeconds` when you also need a maximum Job runtime.

## 9. activeDeadlineSeconds

Sometimes a Job should not run indefinitely.

For example, a backup task should finish within 30 minutes.

We can configure:

```yaml
spec:
  activeDeadlineSeconds: 1800
```

This sets a maximum duration for the Job's active execution.

If the deadline is exceeded, Kubernetes terminates the Job and marks it failed.

It takes precedence over retry behavior.

## 10. Job TTL cleanup

Completed Jobs and their Pods can accumulate over time.

Kubernetes supports automatic cleanup through `ttlSecondsAfterFinished`.

Example:

```yaml
spec:
  ttlSecondsAfterFinished: 300
```

This tells Kubernetes to make the finished Job eligible for cleanup after 300 seconds.

Important:

- The TTL is measured after the Job finishes.
- Cleanup is performed asynchronously.
- The TTL-after-finished controller must be available.
- If you need to retain logs or execution history, export them before cleanup.

## 11. Job status

Check Job status:

```bash
kubectl get jobs
```

Common conditions include:

| Condition | Meaning |
|---|---|
| Complete | Required successful completions achieved |
| Failed | Job reached its failure condition |
| Active | Job has active Pods |
| Suspended | Job is suspended |

Useful commands:

```bash
kubectl describe job <JOB_NAME>

kubectl get pods -l job-name=<JOB_NAME>

kubectl logs job/<JOB_NAME>

kubectl get events --sort-by=.lastTimestamp
```

---

# Part 2 – Kubernetes CronJobs

## 12. What is a CronJob?

A CronJob is a Kubernetes resource that creates Jobs on a recurring schedule.

It is similar to the Linux `cron` scheduler.

For example:

- Run backup every day at midnight.
- Generate reports every hour.
- Clean temporary files every Sunday.
- Execute a maintenance script every 15 minutes.

### CronJob architecture

```text
                  CronJob
                     |
                Schedule
                     |
                0 0 * * *
                     |
                Every Day
                  Midnight
                     |
                 Creates
                     |
                    Job
                     |
                  Creates
                     |
                    Pod
                     |
                Executes Task
                     |
                Job Complete
```

The CronJob controller creates Jobs according to the configured schedule.

A CronJob does not directly execute a container. It creates Jobs, and Jobs create Pods.

## 13. CronJob YAML structure

Example:

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: daily-backup

spec:
  schedule: "0 0 * * *"

  jobTemplate:
    spec:
      template:
        spec:
          containers:
            - name: backup
              image: busybox:1.36
              command:
                - sh
                - -c
                - echo "Running daily backup"

          restartPolicy: OnFailure
```

### Important fields

| Field | Purpose |
|---|---|
| schedule | Defines when the Job should run |
| jobTemplate | Defines the Job specification |
| startingDeadlineSeconds | Maximum allowed delay for starting a missed scheduled Job |
| concurrencyPolicy | Controls overlapping Jobs |
| suspend | Prevents future scheduled executions while enabled |
| successfulJobsHistoryLimit | Number of successful Jobs to retain |
| failedJobsHistoryLimit | Number of failed Jobs to retain |
| timeZone | Defines the timezone used to interpret the schedule |

The schedule uses standard cron syntax.

## 14. Cron expression syntax

Cron expressions consist of five fields:

```text
* * * * *
| | | | |
| | | | +---- Day of week
| | | +------ Month
| | +-------- Day of month
| +---------- Hour
+------------ Minute
```

### Common cron expressions

| Expression | Meaning |
|---|---|
| `* * * * *` | Every minute |
| `*/5 * * * *` | Every 5 minutes |
| `0 * * * *` | Every hour |
| `0 0 * * *` | Every day at midnight |
| `30 9 * * *` | Every day at 9:30 AM |
| `0 2 * * *` | Every day at 2 AM |
| `0 0 * * 0` | Every Sunday at midnight |
| `0 0 1 * *` | First day of every month |
| `0 0 1 1 *` | January 1 every year |

Kubernetes CronJobs use five-field cron expressions.

Special strings such as `@hourly` and `@daily` are also supported.

### Important timezone note

By default, CronJob schedules are interpreted using the controller's local timezone, which is generally UTC in many clusters.

For predictable schedules, specify a timezone explicitly when supported:

```yaml
spec:
  timeZone: "Asia/Kolkata"
```

This is useful when a backup must run according to Indian Standard Time rather than UTC.

## 15. CronJob concurrencyPolicy

One important production concern is overlapping executions.

Imagine a backup task scheduled every 5 minutes.

But the backup process takes 10 minutes.

What should happen when the next scheduled time arrives?

Kubernetes supports three concurrency policies.

### A. Allow

```yaml
concurrencyPolicy: Allow
```

Allows multiple Jobs from the same CronJob to run concurrently.

Example:

```text
10:00 → Job 1 starts
10:05 → Job 2 starts
10:10 → Job 1 completes
10:15 → Job 2 completes
```

### B. Forbid

```yaml
concurrencyPolicy: Forbid
```

Prevents a new Job from starting while a previous Job from the same CronJob is still running.

The scheduled execution may be skipped while the earlier Job is active.

### C. Replace

```yaml
concurrencyPolicy: Replace
```

Replaces an active Job with the newly scheduled Job.

The previous Job is terminated, and the new scheduled Job is started.

### Comparison

| Policy | Behavior |
|---|---|
| Allow | Multiple Jobs can overlap |
| Forbid | Skip a new run if the previous run is active |
| Replace | Terminate the active Job and start the new one |

For database backups, `Forbid` is often a sensible starting point because overlapping backups may consume resources or interfere with each other. The correct policy depends on the task.

## 16. startingDeadlineSeconds

Suppose a CronJob was scheduled to run at 10:00 AM, but the controller could not create the Job at that time.

At 10:05 AM, the controller detects the missed schedule.

You can configure:

```yaml
startingDeadlineSeconds: 300
```

This allows the missed Job to start if the delay is within 300 seconds.

If the missed execution is too late, it will not be started.

This is useful when scheduled jobs have a strict execution window.

## 17. Suspend CronJobs

Sometimes we need to temporarily stop a scheduled workload without deleting the CronJob.

Use:

```yaml
suspend: true
```

Suspend a CronJob:

```bash
kubectl patch cronjob daily-backup \
  -p '{"spec":{"suspend":true}}'
```

Resume:

```bash
kubectl patch cronjob daily-backup \
  -p '{"spec":{"suspend":false}}'
```

Suspending a CronJob prevents future scheduled executions. It does not automatically terminate Jobs that are already running.

## 18. Job history limits

CronJobs can retain a limited number of completed and failed Jobs.

Example:

```yaml
successfulJobsHistoryLimit: 3
failedJobsHistoryLimit: 2
```

This means:

- Keep up to three successful Jobs.
- Keep up to two failed Jobs.

These limits help prevent unnecessary accumulation of Job resources.

They are not substitutes for centralized logging or long-term execution history.

## 19. CronJob commands

List CronJobs:

```bash
kubectl get cronjobs
```

Describe CronJob:

```bash
kubectl describe cronjob daily-backup
```

List Jobs:

```bash
kubectl get jobs
```

Watch Jobs:

```bash
kubectl get jobs -w
```

List Pods:

```bash
kubectl get pods
```

Check logs:

```bash
kubectl logs <POD_NAME>
```

Trigger a Job manually from a CronJob:

```bash
kubectl create job manual-backup \
  --from=cronjob/daily-backup
```

This is very useful for testing a scheduled workload without waiting for the next scheduled time.

---

# Part 3 – Practical Labs

## 20. Lab 1: Create a basic Job

Apply the namespace:

```bash
kubectl apply -f manifests/namespace.yaml
```

Create the Job:

```bash
kubectl apply -f manifests/job-basic.yaml
```

Verify:

```bash
kubectl get jobs -n batch-lab
kubectl get pods -n batch-lab
```

Check logs:

```bash
kubectl logs job/hello-job -n batch-lab
```

Expected output:

```text
Hello from Kubernetes Job
```

## 21. Lab 2: Test Job completions and parallelism

Apply:

```bash
kubectl apply -f manifests/job-completions.yaml
```

Check:

```bash
kubectl get jobs -n batch-lab
kubectl get pods -n batch-lab -o wide
```

You should see the Job achieve the configured number of successful completions.

Repeat with the parallel Job:

```bash
kubectl apply -f manifests/job-parallel.yaml
```

Observe the execution:

```bash
kubectl get pods -n batch-lab -w
```

Compare the completion count and parallelism settings.

## 22. Lab 3: Test Job failure and retry

Apply:

```bash
kubectl apply -f manifests/job-retry.yaml
```

Check:

```bash
kubectl get jobs -n batch-lab
kubectl get pods -n batch-lab
```

Describe the Job:

```bash
kubectl describe job retry-job -n batch-lab
```

Inspect logs:

```bash
kubectl logs job/retry-job -n batch-lab
```

Observe the failed attempts and retry behavior.

## 23. Lab 4: Create a basic CronJob

Apply:

```bash
kubectl apply -f manifests/cronjob-basic.yaml
```

Check:

```bash
kubectl get cronjobs -n batch-lab
```

Describe:

```bash
kubectl describe cronjob scheduled-task -n batch-lab
```

The schedule runs every minute.

Wait for the next execution:

```bash
kubectl get jobs -n batch-lab -w
```

Check Pods and logs:

```bash
kubectl get pods -n batch-lab

kubectl logs <POD_NAME> -n batch-lab
```

## 24. Lab 5: Trigger CronJob manually

Instead of waiting for the next minute, create a Job manually:

```bash
kubectl create job manual-task \
  --from=cronjob/scheduled-task \
  -n batch-lab
```

Verify:

```bash
kubectl get jobs -n batch-lab
kubectl get pods -n batch-lab
```

## 25. Lab 6: Test CronJob concurrency

Apply:

```bash
kubectl apply -f manifests/cronjob-concurrency.yaml
```

This CronJob runs every minute, but its task takes longer than one minute.

Observe:

```bash
kubectl get jobs -n batch-lab -w
```

Inspect the CronJob:

```bash
kubectl describe cronjob slow-task -n batch-lab
```

The configured `Forbid` policy prevents overlapping Jobs from the same CronJob.

## 26. Troubleshooting

### Problem 1: Job is not completing

Check:

```bash
kubectl get jobs -n batch-lab
kubectl get pods -n batch-lab
kubectl describe job <JOB_NAME> -n batch-lab
kubectl describe pod <POD_NAME> -n batch-lab
kubectl logs <POD_NAME> -n batch-lab
```

Possible reasons:

- Application command is failing.
- Container image cannot be pulled.
- Required environment variables are missing.
- Application is waiting for an unavailable dependency.
- Pod cannot be scheduled because of resource constraints.

### Problem 2: Job keeps retrying

Check:

```bash
kubectl describe job <JOB_NAME> -n batch-lab
```

Inspect:

- `backoffLimit`
- Pod exit codes.
- Container logs.
- Events.
- `restartPolicy`.

A failing Job may keep retrying until it reaches its configured failure conditions or active deadline.

### Problem 3: CronJob is not creating Jobs

Check:

```bash
kubectl get cronjobs -n batch-lab

kubectl describe cronjob <CRONJOB_NAME> -n batch-lab

kubectl get events -n batch-lab --sort-by=.lastTimestamp
```

Possible causes:

- Invalid cron expression.
- CronJob is suspended.
- Schedule is being interpreted in an unexpected timezone.
- Previous Job is still running with `Forbid`.
- Starting deadline has been exceeded.
- Controller has encountered scheduling or creation issues.

### Problem 4: CronJob creates multiple Jobs

Check:

```bash
kubectl get jobs -n batch-lab

kubectl describe cronjob <CRONJOB_NAME> -n batch-lab
```

Possible reasons:

- `Allow` concurrency policy.
- A previous Job is still running.
- The task takes longer than the schedule interval.

Choose the appropriate concurrency policy based on the task.

### Problem 5: Job logs are unavailable

Check:

```bash
kubectl get pods -n batch-lab

kubectl describe pod <POD_NAME> -n batch-lab
```

If the Job or Pod has already been cleaned up, logs may no longer be available.

For production workloads, use centralized logging rather than depending on completed Pod logs indefinitely.

---

# Part 4 – Production Best Practices

## 27. Best practices for Jobs and CronJobs

1. Use resource requests and limits to prevent batch workloads from consuming excessive resources.
2. Configure `backoffLimit` according to the task's retry requirements.
3. Use `activeDeadlineSeconds` to prevent tasks from running indefinitely.
4. Choose the correct concurrency policy.
5. Use `timeZone` when a specific timezone is important.
6. Configure Job TTL or CronJob history limits to control resource accumulation.
7. Store credentials in Kubernetes Secrets or an external secrets manager.
8. Use centralized logging for important batch workloads.
9. Make scripts idempotent wherever possible.
10. Avoid relying on a particular Pod's local filesystem for data that must survive Pod deletion.
11. Monitor failed Jobs and missed schedules.
12. Ensure database migrations and backups can safely handle retries.

### What is idempotency?

An operation is idempotent if running it multiple times produces the same intended final result as running it once.

Example:

A cleanup script that deletes expired temporary files can generally be designed to run repeatedly without causing problems.

This is important because Jobs and CronJobs may retry or repeat work.

### Important production consideration

Kubernetes CronJobs provide scheduling, but they do not guarantee exactly-once execution.

A Job may occasionally be created more than once or missed, depending on controller behavior and cluster conditions.

Applications should be designed to tolerate duplicate execution where possible.

---

# Part 5 – Interview Questions and Answers

## 28. Basic Job Interview Questions

### Q1. What is a Kubernetes Job?

A Job is a Kubernetes workload resource that creates Pods to perform a task and ensures that the required number of successful completions is achieved.

### Q2. What is the difference between a Job and a Deployment?

A Deployment manages long-running applications and continuously maintains the desired number of Pods.

A Job manages finite tasks and focuses on successful completion.

### Q3. What are common use cases for Jobs?

Database migrations, backups, report generation, batch processing, data transformations, and maintenance scripts.

### Q4. What is the default restart policy for a Job?

The Pod template must use either `Never` or `OnFailure`. There is no default `Always` behavior for Job Pods.

### Q5. What is the difference between Never and OnFailure?

With `Never`, a failed container results in a failed Pod, and the Job controller can create another Pod.

With `OnFailure`, Kubernetes can restart the container within the same Pod.

### Q6. What is completions in a Job?

It specifies the number of successful Pod completions required for the Job to finish.

### Q7. What is parallelism in a Job?

It specifies the desired number of Pods that should execute concurrently.

### Q8. What is backoffLimit?

It specifies the number of Pod failures tolerated before the Job is marked failed. The default is six.

### Q9. What is activeDeadlineSeconds?

It defines the maximum time a Job can remain active. If the deadline is exceeded, Kubernetes terminates the Job and marks it failed.

### Q10. What is ttlSecondsAfterFinished?

It configures automatic cleanup eligibility for a finished Job after a specified number of seconds.

### Q11. Can a Job run multiple Pods?

Yes. A Job can run multiple Pods using the `completions` and `parallelism` fields.

### Q12. How do you check Job logs?

```bash
kubectl logs job/<JOB_NAME> -n <NAMESPACE>
```

This is convenient when the Job has a single Pod. For multiple Pods, list them using the `job-name` label and inspect the relevant logs individually.

## 29. CronJob Interview Questions

### Q13. What is a CronJob?

A CronJob creates Jobs on a recurring schedule using a cron expression.

### Q14. What is the difference between Job and CronJob?

A Job executes a finite task. A CronJob schedules the creation of Jobs at recurring times.

### Q15. What is cron syntax?

Kubernetes CronJobs use a five-field schedule:

```text
minute hour day-of-month month day-of-week
```

### Q16. What does `*/5 * * * *` mean?

It means the task is scheduled every five minutes.

### Q17. What does `0 2 * * *` mean?

It means the task is scheduled every day at 2 AM in the configured timezone.

### Q18. What is concurrencyPolicy?

It controls how a CronJob behaves when a previous Job is still running.

The supported values are Allow, Forbid, and Replace.

### Q19. Explain Allow, Forbid, and Replace.

- Allow: Multiple Jobs can run simultaneously.
- Forbid: A new scheduled Job is skipped while a previous one is active.
- Replace: An active Job is terminated and replaced by the newly scheduled Job.

### Q20. What is startingDeadlineSeconds?

It defines how late a missed scheduled execution can still be started.

### Q21. What is suspend in a CronJob?

It temporarily prevents future scheduled executions without deleting the CronJob. It does not terminate Jobs already running.

### Q22. How do you manually trigger a CronJob?

```bash
kubectl create job manual-run \
  --from=cronjob/<CRONJOB_NAME>
```

### Q23. What are successfulJobsHistoryLimit and failedJobsHistoryLimit?

They control how many successful and failed Jobs are retained by the CronJob.

### Q24. What happens if a CronJob task takes longer than its schedule interval?

The behavior depends on concurrencyPolicy.

- Allow permits overlapping Jobs.
- Forbid skips a new execution while the previous one is active.
- Replace terminates the active Job and starts a new one.

### Q25. Does Kubernetes guarantee exactly-once CronJob execution?

No. CronJob scheduling is approximate. Duplicate or missed executions can occur in certain circumstances. Applications should be idempotent and able to tolerate duplicate execution.

## 30. Scenario-Based Interview Questions

### Q26. You need to run a database backup every day at midnight. What would you use?

I would create a CronJob with a schedule of `0 0 * * *`, configure the required backup container and credentials, and use a persistent or remote storage destination for backup files.

I would also configure appropriate resource limits, failure handling, and execution monitoring.

### Q27. You need to process 100 files, with a maximum of five files processed simultaneously. How would you configure a Job?

I would configure:

```yaml
completions: 100
parallelism: 5
```

This requires 100 successful task completions, with up to five Pods running concurrently.

### Q28. Your Job keeps failing and creating new Pods. How would you troubleshoot it?

I would inspect the Job description, Pod events, container exit codes, and logs.

```bash
kubectl describe job <JOB_NAME>
kubectl get pods -l job-name=<JOB_NAME>
kubectl describe pod <POD_NAME>
kubectl logs <POD_NAME>
```

I would also verify the backoffLimit and activeDeadlineSeconds.

### Q29. A backup CronJob runs every hour, but sometimes the previous backup takes 90 minutes. How would you prevent overlapping backups?

I would configure:

```yaml
concurrencyPolicy: Forbid
```

This prevents a new scheduled execution from starting while the previous Job is active. I would also monitor missed schedules and backup duration.

### Q30. Your scheduled task must execute at 9 AM Indian Standard Time. How would you configure it?

I would use:

```yaml
schedule: "0 9 * * *"
timeZone: "Asia/Kolkata"
```

This makes the schedule explicit instead of relying on the controller's local timezone.

---

# 31. Command Cheat Sheet

| Task | Command |
|---|---|
| List Jobs | `kubectl get jobs` |
| Describe Job | `kubectl describe job NAME` |
| Job logs | `kubectl logs job/NAME` |
| List CronJobs | `kubectl get cronjobs` |
| Describe CronJob | `kubectl describe cronjob NAME` |
| List Pods | `kubectl get pods` |
| Watch Jobs | `kubectl get jobs -w` |
| Suspend CronJob | `kubectl patch cronjob NAME -p '{"spec":{"suspend":true}}'` |
| Resume CronJob | `kubectl patch cronjob NAME -p '{"spec":{"suspend":false}}'` |
| Trigger CronJob manually | `kubectl create job NAME --from=cronjob/CRONJOB` |
| Delete Job | `kubectl delete job NAME` |
| Delete CronJob | `kubectl delete cronjob NAME` |

---

# 32. Key Takeaways

- Jobs execute finite tasks and track successful completions.
- CronJobs schedule Jobs at recurring intervals.
- `completions` controls the number of successful executions required.
- `parallelism` controls the desired number of concurrent Pods.
- `backoffLimit` controls Job failure tolerance.
- `activeDeadlineSeconds` limits Job execution duration.
- `ttlSecondsAfterFinished` supports automatic cleanup.
- Cron expressions use five scheduling fields.
- `concurrencyPolicy` controls overlapping executions.
- `timeZone` makes scheduled execution timezone-aware.
- Idempotent task design is important for reliable batch workloads.

---

# 33. Module Completion Checklist

- [ ] Understand Kubernetes Job architecture.
- [ ] Create and execute a basic Job.
- [ ] Understand Job completions.
- [ ] Understand Job parallelism.
- [ ] Test Job failure and retry behavior.
- [ ] Understand backoffLimit.
- [ ] Configure activeDeadlineSeconds.
- [ ] Configure TTL cleanup.
- [ ] Create a basic CronJob.
- [ ] Understand cron expressions.
- [ ] Test concurrencyPolicy.
- [ ] Configure CronJob timezone.
- [ ] Suspend and resume a CronJob.
- [ ] Trigger a CronJob manually.
- [ ] Review interview questions and answers.

---

# 34. What's Next?

## Module 13 – Kubernetes Health Checks and Probes

Next, we'll cover one of the most important production Kubernetes topics:

- Liveness probes.
- Readiness probes.
- Startup probes.
- HTTP, TCP, and command-based probes.
- Initial delays, periods, timeouts, and thresholds.
- Probe failure behavior.
- Troubleshooting CrashLoopBackOff and unhealthy Pods.
- Production-ready Deployment examples.
- Interview questions with answers.