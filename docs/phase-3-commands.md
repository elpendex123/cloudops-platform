# Phase 3: Command Line Reference

## Overview

This document logs all command line operations performed during Phase 3 (Terraform VPC + EKS).

**Git Tag:** `terraform-vpc-eks` (pending)
**Working Directory:** `/home/enrique/PROJECTS/cloudops-platform/terraform/envs/dev`

---

## Prerequisites Check

### Verify Installed Tools

```bash
# Check Terraform version
terraform version
```
**Expected:** Terraform v1.0.0 or higher
**Actual:** (verify your version)

```bash
# Check AWS CLI version
aws --version
```
**Expected:** aws-cli/2.x.x (v2 required for EKS)
**Actual (after upgrade):** aws-cli/2.34.0

```bash
# Check kubectl version
kubectl version --client
```
**Expected:** v1.28+ (should be within 1 minor version of cluster)
**Actual:** v1.34.1

```bash
# Verify AWS credentials are configured
aws sts get-caller-identity
```
**Purpose:** Confirms AWS CLI has valid credentials.

**Expected Output:**
```json
{
    "UserId": "AIDXXXXXXXXXXXXXXXXX",
    "Account": "903609216629",
    "Arn": "arn:aws:iam::903609216629:user/your-username"
}
```

---

## Step 1: Bootstrap Terraform State Backend

### Make Script Executable

```bash
chmod +x scripts/terraform-backend-init.sh
```
**Purpose:** Grant execute permission to the bootstrap script.

### Run Bootstrap Script

```bash
./scripts/terraform-backend-init.sh
```
**Purpose:** Creates S3 bucket and DynamoDB table for Terraform state storage.

**What It Does:**
1. Creates S3 bucket `cloudops-platform-terraform-state-us-east-1`
2. Enables versioning on the bucket
3. Enables server-side encryption (AES256)
4. Blocks all public access
5. Creates DynamoDB table `cloudops-platform-terraform-locks`

**Expected Output:**
```
Creating S3 bucket for Terraform state...
make_bucket: cloudops-platform-terraform-state-us-east-1
Enabling versioning on S3 bucket...
Enabling encryption on S3 bucket...
Blocking public access on S3 bucket...
Creating DynamoDB table for state locking...
{
    "TableDescription": {
        "TableName": "cloudops-platform-terraform-locks",
        ...
    }
}
Terraform backend infrastructure created successfully!
```

**Verification:**
```bash
# Verify S3 bucket exists
aws s3 ls | grep cloudops-platform-terraform-state

# Verify DynamoDB table exists
aws dynamodb list-tables | grep cloudops-platform-terraform-locks
```

---

## Step 2: Initialize Terraform

### Navigate to Dev Environment

```bash
cd terraform/envs/dev
```

### Initialize Terraform

```bash
terraform init
```
**Purpose:** Downloads providers, initializes backend, prepares working directory.

**What It Does:**
1. Downloads AWS provider (~5.0)
2. Downloads TLS provider (~4.0)
3. Configures S3 backend for state storage
4. Creates `.terraform` directory with provider binaries
5. Creates `.terraform.lock.hcl` with provider versions

**Expected Output:**
```
Initializing the backend...

Successfully configured the backend "s3"! Terraform will automatically
use this backend unless the backend configuration changes.

Initializing provider plugins...
- Finding hashicorp/aws versions matching "~> 5.0"...
- Finding hashicorp/tls versions matching "~> 4.0"...
- Installing hashicorp/aws v5.x.x...
- Installing hashicorp/tls v4.x.x...

Terraform has been successfully initialized!
```

### Initialize Without Backend (for validation only)

```bash
terraform init -backend=false
```
**Purpose:** Initialize providers without connecting to S3 backend. Useful for syntax validation before backend exists.

---

## Step 3: Validate Configuration

### Format Check

```bash
terraform fmt -check
```
**Purpose:** Verify all .tf files follow standard formatting.

**Expected Output:** (no output if all files are formatted correctly)

**If files need formatting:**
```bash
terraform fmt -recursive
```

### Validate Syntax

```bash
terraform validate
```
**Purpose:** Check configuration for syntax errors and internal consistency.

**Expected Output:**
```
Success! The configuration is valid.
```

---

## Step 4: Plan Infrastructure

### Generate Execution Plan

```bash
terraform plan
```
**Purpose:** Preview what Terraform will create/modify/destroy.

**Expected Output:**
```
Terraform will perform the following actions:

  # module.eks.aws_eks_cluster.main will be created
  # module.eks.aws_eks_node_group.main will be created
  # module.eks.aws_iam_role.cluster will be created
  # module.vpc.aws_vpc.main will be created
  ... (27 resources total)

Plan: 27 to add, 0 to change, 0 to destroy.
```

### Save Plan to File

```bash
terraform plan -out=tfplan
```
**Purpose:** Save plan to file for exact execution later.

**Output:** Creates `tfplan` binary file.

### View Saved Plan

```bash
terraform show tfplan
```
**Purpose:** Display human-readable version of saved plan.

---

## Step 5: Apply Infrastructure

### Apply with Saved Plan

```bash
terraform apply tfplan
```
**Purpose:** Execute the exact plan that was reviewed.

**Note:** Using saved plan skips confirmation prompt.

### Apply with Auto-Approve

```bash
terraform apply -auto-approve
```
**Purpose:** Apply changes without confirmation prompt.

**Warning:** Use with caution - no chance to review before applying.

### Apply Time Estimates

| Resource Type | Typical Time |
|---------------|--------------|
| VPC, Subnets, Routes | ~2 minutes |
| NAT Gateway | ~2 minutes |
| IAM Roles | ~30 seconds |
| EKS Cluster | ~10-12 minutes |
| EKS Node Group | ~3-5 minutes |
| **Total** | ~15-20 minutes |

**Expected Final Output:**
```
Apply complete! Resources: 27 added, 0 changed, 0 destroyed.

Outputs:

cluster_endpoint = "https://XXXXXXXX.gr7.us-east-1.eks.amazonaws.com"
cluster_name = "cloudops-platform-dev"
vpc_id = "vpc-05d7e7219cff4affe"
...
```

---

## Step 6: Configure kubectl

### Update kubeconfig

```bash
aws eks update-kubeconfig --name cloudops-platform-dev --region us-east-1
```
**Purpose:** Add EKS cluster configuration to `~/.kube/config`.

**Expected Output:**
```
Added new context arn:aws:eks:us-east-1:903609216629:cluster/cloudops-platform-dev to /home/enrique/.kube/config
```

### Verify kubectl Connection

```bash
kubectl get nodes
```
**Purpose:** Verify kubectl can communicate with the cluster.

**Expected Output:**
```
NAME                          STATUS   ROLES    AGE     VERSION
ip-10-0-12-117.ec2.internal   Ready    <none>   5m48s   v1.29.15-eks-ecaa3a6
ip-10-0-13-199.ec2.internal   Ready    <none>   5m48s   v1.29.15-eks-ecaa3a6
```

### Additional kubectl Verification

```bash
# View cluster info
kubectl cluster-info

# View all namespaces
kubectl get namespaces

# View system pods
kubectl get pods -n kube-system
```

---

## Troubleshooting Commands Used

### Check Terraform State

```bash
# List all resources in state
terraform state list

# Show specific resource
terraform state show module.vpc.aws_vpc.main
```
**Purpose:** Inspect what Terraform has recorded.

**Output:**
```
module.eks.aws_eks_cluster.main
module.eks.aws_eks_node_group.main
module.vpc.aws_vpc.main
... (27 resources)
```

### Remove Resource from State

```bash
terraform state rm module.eks.aws_eks_node_group.main
```
**Purpose:** Remove a resource from Terraform tracking (used when resource failed and needs to be recreated).

**When Used:** After node group creation failed, removed it from state to allow clean recreation.

**Expected Output:**
```
Removed module.eks.aws_eks_node_group.main
Successfully removed 1 resource instance(s).
```

---

### AWS CLI Diagnostic Commands

```bash
# Check EC2 instance quota
aws ec2 describe-account-attributes --attribute-names max-instances --region us-east-1

# Check t3.medium availability in AZs
aws ec2 describe-instance-type-offerings \
  --location-type availability-zone \
  --filters "Name=instance-type,Values=t3.medium" \
  --region us-east-1

# Check service quotas for On-Demand instances
aws service-quotas get-service-quota \
  --service-code ec2 \
  --quota-code L-1216C47A \
  --region us-east-1
```
**Purpose:** Diagnose why EC2 instances couldn't be launched.

---

### EKS Node Group Commands

```bash
# List node groups in cluster
aws eks list-nodegroups --cluster-name cloudops-platform-dev --region us-east-1

# Describe node group (check health/status)
aws eks describe-nodegroup \
  --cluster-name cloudops-platform-dev \
  --nodegroup-name cloudops-platform-dev-node-group \
  --region us-east-1

# Delete failed node group
aws eks delete-nodegroup \
  --cluster-name cloudops-platform-dev \
  --nodegroup-name cloudops-platform-dev-node-group \
  --region us-east-1
```
**Purpose:** Manage node groups outside of Terraform when needed.

**When Used:** Deleted failed node group before Terraform could recreate it.

---

### Wait for Node Group Deletion

```bash
# Poll until node group is fully deleted
while aws eks describe-nodegroup \
  --cluster-name cloudops-platform-dev \
  --nodegroup-name cloudops-platform-dev-node-group \
  --region us-east-1 2>/dev/null | grep -q '"status"'; do
    echo "Waiting for deletion..."
    sleep 10
done
echo "Node group deleted"
```
**Purpose:** Wait for async deletion to complete before recreating.

---

## AWS CLI Upgrade (Required Fix)

### Install AWS CLI v2

```bash
cd /tmp
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip -o awscliv2.zip
sudo ./aws/install --update
```
**Purpose:** Upgrade from AWS CLI v1 to v2 for kubectl compatibility.

**Why Needed:** AWS CLI v1.22 generates kubeconfig with deprecated `v1alpha1` API version that kubectl 1.34 doesn't support.

**Verification:**
```bash
aws --version
# Expected: aws-cli/2.x.x
```

---

## Terraform Output Commands

### View All Outputs

```bash
terraform output
```
**Purpose:** Display all output values from the configuration.

**Expected Output:**
```
cluster_endpoint = "https://9386C53E6F7652F1D0EDAAE6D3338D63.gr7.us-east-1.eks.amazonaws.com"
cluster_name = "cloudops-platform-dev"
cluster_security_group_id = "sg-0e59ff4f20365c281"
cluster_version = "1.29"
kubeconfig_command = "aws eks update-kubeconfig --name cloudops-platform-dev --region us-east-1"
nat_gateway_public_ip = "184.72.254.152"
node_group_arn = "arn:aws:eks:us-east-1:903609216629:nodegroup/..."
oidc_provider_arn = "arn:aws:iam::903609216629:oidc-provider/..."
private_subnet_ids = ["subnet-00b0bb549aab0584c", "subnet-03028b1ead06594cd", "subnet-00ec291cefb0b8f06"]
public_subnet_ids = ["subnet-0f7cd348199022db4", "subnet-003b0b4efb531add2", "subnet-04e53cac763a97668"]
vpc_cidr = "10.0.0.0/16"
vpc_id = "vpc-05d7e7219cff4affe"
```

### Get Single Output

```bash
terraform output cluster_name
terraform output -raw cluster_endpoint
```
**Purpose:** Get specific output value (useful in scripts).

---

## Git Operations

### Create Phase 3 Tag (Pending)

```bash
# Stage changes
git add .

# Commit
git commit -m "Complete Phase 3: Terraform VPC + EKS infrastructure"

# Create annotated tag
git tag -a terraform-vpc-eks -m "Phase 3 complete: VPC and EKS cluster provisioned on AWS"

# Push commits
git push origin master

# Push tag
git push origin terraform-vpc-eks

# Verify
git tag -l
```

---

## Command Execution Summary

| Step | Command | Time | Result |
|------|---------|------|--------|
| 1 | `./scripts/terraform-backend-init.sh` | ~30s | S3 + DynamoDB created |
| 2 | `terraform init` | ~15s | Backend configured |
| 3 | `terraform validate` | ~2s | Configuration valid |
| 4 | `terraform plan -out=tfplan` | ~10s | 27 resources planned |
| 5 | `terraform apply tfplan` | ~45min* | 26 created, 1 failed |
| 6 | Fix: Change to t3.micro | ~1s | Config updated |
| 7 | `terraform state rm ...` | ~1s | Failed resource removed |
| 8 | `aws eks delete-nodegroup ...` | ~5min | Cleanup AWS |
| 9 | `terraform apply tfplan` | ~2min | Node group created |
| 10 | `sudo ./aws/install --update` | ~30s | AWS CLI upgraded |
| 11 | `aws eks update-kubeconfig ...` | ~2s | kubectl configured |
| 12 | `kubectl get nodes` | ~1s | 2 nodes Ready |

*Initial apply took ~45 minutes total but failed at node group creation (~33 min mark).

---

## Quick Reference

### Common Terraform Commands

```bash
terraform init          # Initialize working directory
terraform plan          # Preview changes
terraform apply         # Apply changes
terraform destroy       # Destroy all resources
terraform output        # Show outputs
terraform state list    # List resources in state
terraform fmt           # Format code
terraform validate      # Validate configuration
```

### Common kubectl Commands

```bash
kubectl get nodes                    # List worker nodes
kubectl get pods -A                  # List all pods
kubectl get namespaces               # List namespaces
kubectl cluster-info                 # Cluster endpoint info
kubectl config current-context       # Show current context
kubectl config get-contexts          # List all contexts
```

### Common AWS EKS Commands

```bash
aws eks list-clusters --region us-east-1
aws eks describe-cluster --name cloudops-platform-dev --region us-east-1
aws eks list-nodegroups --cluster-name cloudops-platform-dev --region us-east-1
aws eks update-kubeconfig --name cloudops-platform-dev --region us-east-1
```
