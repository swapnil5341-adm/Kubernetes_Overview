# Module 28 – Kubernetes Interview Questions

## Overview

This module is designed to prepare you for Kubernetes-related technical interviews, covering beginner, intermediate, and advanced concepts.

The questions are organized into three levels:

- `beginner.md` – Kubernetes fundamentals, architecture, core objects, and kubectl.
- `intermediate.md` – Workloads, scheduling, networking, storage, security, scaling, and troubleshooting.
- `advanced.md` – Internal architecture, production operations, cluster security, GitOps, disaster recovery, and complex scenarios.

Every question includes an answer. Scenario-based questions also include practical commands and a troubleshooting approach.

## Learning Objectives

After completing this module, you should be able to:

1. Explain Kubernetes architecture and its components.
2. Understand how Pods, ReplicaSets, Deployments, and Services work.
3. Troubleshoot common workload and networking failures.
4. Explain Kubernetes storage and scheduling.
5. Configure RBAC, NetworkPolicies, and workload security.
6. Understand autoscaling and resource management.
7. Explain how Kubernetes handles API requests and reconciliation.
8. Discuss production cluster administration and high availability.
9. Explain CI/CD and GitOps deployment workflows.
10. Answer practical Kubernetes interview scenarios confidently.

## Interview Preparation Strategy

### Level 1: Beginner

Focus on understanding the fundamentals rather than memorizing definitions.

You should be able to explain:

- What Kubernetes solves.
- How a Pod is created.
- How Deployments manage application replicas.
- How Services provide stable networking.
- How ConfigMaps and Secrets work.
- How to use essential kubectl commands.

### Level 2: Intermediate

Focus on practical implementation and troubleshooting.

You should understand:

- Pod scheduling and node management.
- Requests, limits, and QoS.
- Persistent Volumes and Persistent Volume Claims.
- StatefulSets and DaemonSets.
- Probes and application health.
- Ingress and NetworkPolicies.
- RBAC and service accounts.
- HPA and Helm.
- Monitoring, logging, and rollbacks.

### Level 3: Advanced

Focus on internal architecture and production scenarios.

You should understand:

- API server request processing.
- etcd and cluster state.
- Scheduler and controller reconciliation.
- CNI, CSI, and CRI.
- Admission controllers and CRDs.
- Cluster upgrades and recovery.
- High availability and disaster recovery.
- GitOps and secure deployment practices.

## How to Answer Scenario-Based Questions

Use this structure when answering troubleshooting questions:

1. **Identify the symptom:** What is failing?
2. **Collect evidence:** Check Pod status, events, logs, and resource usage.
3. **Identify the layer:** Application, Pod, node, networking, storage, or control plane.
4. **Find the root cause:** Use evidence rather than assumptions.
5. **Apply the fix:** Make the smallest safe change.
6. **Verify:** Confirm that the issue is resolved.
7. **Prevent recurrence:** Add monitoring, validation, resource controls, or automation.

### Example: Pod is stuck in Pending

Start with:

```bash
kubectl get pods -n production
kubectl describe pod <pod-name> -n production
kubectl get events -n production --sort-by=.lastTimestamp
kubectl get nodes
kubectl describe node <node-name>
```

Investigate:

- Insufficient CPU or memory.
- Untolerated taints.
- Node selectors or affinity restrictions.
- Unbound PVCs.
- Storage provisioning failures.
- Scheduling constraints.

Do not immediately delete the Pod. First identify why the scheduler cannot place it.

## Important kubectl Commands

```bash
# Cluster information
kubectl cluster-info
kubectl get nodes -o wide
kubectl get namespaces

# Workloads
kubectl get pods -A -o wide
kubectl get deployments -A
kubectl get replicasets -A
kubectl get daemonsets -A
kubectl get statefulsets -A

# Troubleshooting
kubectl describe pod <pod-name>
kubectl logs <pod-name>
kubectl logs <pod-name> --previous
kubectl get events --sort-by=.lastTimestamp

# Networking
kubectl get services -A
kubectl get endpointslices -A
kubectl get ingress -A

# Storage
kubectl get pv
kubectl get pvc -A
kubectl get storageclass

# Resources
kubectl top nodes
kubectl top pods -A

# Rollout management
kubectl rollout status deployment/<deployment-name>
kubectl rollout history deployment/<deployment-name>
kubectl rollout undo deployment/<deployment-name>
```

## Practical Preparation Plan

| Day | Preparation |
|---|---|
| 1 | Beginner questions and Kubernetes architecture |
| 2 | Pods, Deployments, Services, and configuration |
| 3 | Storage, scheduling, and resource management |
| 4 | Networking, security, and autoscaling |
| 5 | Advanced architecture and cluster administration |
| 6 | Troubleshooting scenarios |
| 7 | Mock interview and revision |

## How to Practice

For each question:

1. Read the question.
2. Try answering without looking at the answer.
3. Explain the concept in your own words.
4. Give a practical example.
5. Mention a relevant kubectl command when appropriate.
6. Explain any production considerations.

Avoid memorizing answers word for word. Interviewers often change the scenario to test whether you understand the underlying concept.

## Completion Checklist

- [ ] Understand all beginner questions.
- [ ] Explain intermediate concepts with examples.
- [ ] Understand advanced Kubernetes architecture.
- [ ] Practise troubleshooting scenarios.
- [ ] Perform practical kubectl exercises.
- [ ] Explain your own Kubernetes projects.
- [ ] Complete at least one mock interview.

## Final Advice

For DevOps and SRE interviews, knowing Kubernetes definitions is not enough. You should be able to explain what happens internally when an application is deployed, how traffic reaches a Pod, how storage is attached, and how you would troubleshoot failures in production.

Use your practical projects from Module 27 as examples when answering project-based questions.

**Next Module:** Module 29 – Kubernetes Cheatsheet.
