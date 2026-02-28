# Phase 3: Issues and Resolutions

## Overview

This document tracks all issues encountered during Phase 3 (Terraform VPC + EKS) implementation, their root causes, and how they were resolved.

---

## Issue 1: EKS Node Group Creation Failed

### Error Message
```
Error: waiting for EKS Node Group (cloudops-platform-dev:cloudops-platform-dev-node-group) create:
unexpected state 'CREATE_FAILED', wanted target 'ACTIVE'.

last error: eks-cloudops-platform-dev-node-group-ccce5154-a812-f8cc-0e83-c318684a6e6e:
AsgInstanceLaunchFailures: Could not launch On-Demand Instances.
InvalidParameterCombination - The specified instance type is not eligible for Free Tier.
For a list of Free Tier instance types, run 'describe-instance-types' with the filter 'free-tier-eligible=true'.
Launching EC2 instance failed.
```

### When It Occurred
- During `terraform apply`
- After ~33 minutes of node group creation attempt
- 26 of 27 resources had been created successfully

### Root Cause
The AWS account is a **Free Tier only account**, which restricts launching instances to Free Tier eligible types only. The original configuration specified `t3.medium` instances, which are **not** Free Tier eligible.

### What We Tried First (Diagnostic Steps)
1. Checked Terraform state to see what resources existed
2. Verified EC2 instance quota (returned 20 - not the issue)
3. Checked t3.medium availability in us-east-1 AZs (available in all - not the issue)
4. Checked service quotas for On-Demand instances (32 vCPUs - not the issue)

### Resolution
1. Changed instance type from `t3.medium` to `t3.micro` in `terraform.tfvars`:
   ```hcl
   # Before
   node_instance_types = ["t3.medium"]

   # After
   node_instance_types = ["t3.micro"]
   ```

2. Removed failed node group from Terraform state:
   ```bash
   terraform state rm module.eks.aws_eks_node_group.main
   ```

3. Deleted the failed node group from AWS:
   ```bash
   aws eks delete-nodegroup \
     --cluster-name cloudops-platform-dev \
     --nodegroup-name cloudops-platform-dev-node-group \
     --region us-east-1
   ```

4. Waited for deletion to complete, then re-ran:
   ```bash
   terraform plan -out=tfplan
   terraform apply tfplan
   ```

### Time to Resolve
- Initial failure: ~33 minutes into apply
- Diagnosis: ~5 minutes
- Cleanup and retry: ~10 minutes
- Successful node group creation: ~2 minutes

### Lessons Learned
- AWS Free Tier accounts have instance type restrictions
- The error message "not eligible for Free Tier" is the actual restriction, not just a warning
- Always check AWS account type/restrictions before choosing instance types
- t3.micro is Free Tier eligible and sufficient for development/learning

### Impact on Project
- Changed default instance type from t3.medium to t3.micro
- Reduced worker node compute capacity (2 vCPU/4GB RAM → 2 vCPU/1GB RAM per node)
- For production or heavier workloads, would need a non-Free Tier account

---

## Issue 2: kubectl Authentication Failed

### Error Message
```
error: exec plugin: invalid apiVersion "client.authentication.k8s.io/v1alpha1"

Unable to connect to the server: getting credentials: decoding stdout:
no kind "ExecCredential" is registered for version "client.authentication.k8s.io/v1alpha1"
in scheme "pkg/client/auth/exec/exec.go:62"
```

### When It Occurred
- After running `aws eks update-kubeconfig`
- When attempting `kubectl get nodes`

### Root Cause
**Version mismatch** between AWS CLI and kubectl:
- AWS CLI v1.22.34 generates kubeconfig with `client.authentication.k8s.io/v1alpha1`
- kubectl v1.34.1 only supports `client.authentication.k8s.io/v1beta1` or `v1`
- The `v1alpha1` API version was deprecated and removed in newer kubectl versions

### What We Tried First
1. Manually edited kubeconfig to change `v1alpha1` to `v1beta1`:
   ```bash
   sed -i 's/v1alpha1/v1beta1/g' ~/.kube/config
   ```
   This didn't work because the AWS CLI executable still outputs v1alpha1 format when kubectl calls it.

2. Regenerated kubeconfig - same issue persisted

### Resolution
Upgraded AWS CLI from v1.22.34 to v2.34.0:

```bash
cd /tmp
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip -o awscliv2.zip
sudo ./aws/install --update
```

Then regenerated kubeconfig:
```bash
aws eks update-kubeconfig --name cloudops-platform-dev --region us-east-1
```

### Version Information
| Component | Before | After |
|-----------|--------|-------|
| AWS CLI | 1.22.34 | 2.34.0 |
| kubectl | 1.34.1 | 1.34.1 (unchanged) |

### Alternative Solutions (Not Used)
1. **Install aws-iam-authenticator** - A separate binary that handles EKS authentication
2. **Downgrade kubectl** - Not recommended as it would miss security updates
3. **Use IAM user credentials directly** - Less secure, not recommended

### Lessons Learned
- AWS CLI v1.x is largely deprecated for EKS operations
- Always use AWS CLI v2 for modern EKS clusters
- kubectl authentication API versions have changed over time
- Check version compatibility before troubleshooting deeper issues

### Impact on Project
- Upgraded AWS CLI to v2 on the development machine
- No changes to Terraform or infrastructure code required

---

## Issue 3: IAM Principal Access Warning in AWS Console

### Message
```
Your current IAM principal doesn't have access to Kubernetes objects on this cluster.
This may be due to the current user or role not having Kubernetes RBAC permissions to
describe cluster resources or not having an entry in the cluster's auth config map.
```

### When It Occurred
- Viewing EKS cluster in AWS Console

### Root Cause
This is **expected behavior**, not an error. The AWS Console user needs to be mapped to Kubernetes RBAC to view cluster resources in the console. This is separate from kubectl access.

### Resolution
No action needed for Phase 3. This will be addressed in Phase 4 (Ansible) when RBAC and aws-auth ConfigMap are configured.

### Impact on Project
None - informational message only.

---

## Summary Table

| Issue | Severity | Time to Resolve | Root Cause |
|-------|----------|-----------------|------------|
| Node group creation failed | High | ~15 min | Free Tier account restriction |
| kubectl authentication failed | Medium | ~5 min | AWS CLI v1 incompatibility |
| IAM principal warning | Info | N/A | Expected behavior |

---

## Preventive Measures for Future Phases

1. **Document AWS account type** - Note that this is a Free Tier account in project documentation
2. **Use Free Tier eligible resources** - Default to t3.micro for dev environments
3. **Keep AWS CLI updated** - Use v2.x for all EKS operations
4. **Verify prerequisites** - Check tool versions before starting infrastructure work
