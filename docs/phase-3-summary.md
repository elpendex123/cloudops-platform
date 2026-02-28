# Phase 3: Terraform VPC + EKS - Summary

## Overview

**Phase:** 3 - Terraform VPC + EKS
**Status:** Completed
**Date:** 2026-02-28
**Git Tag:** `terraform-vpc-eks` (pending)

---

## Objectives

Provision AWS infrastructure for the CloudOps Platform:
- VPC with public and private subnets across 3 availability zones
- EKS cluster with managed node group
- Terraform state backend (S3 + DynamoDB)

---

## Files Created

### Bootstrap Script
| File | Purpose |
|------|---------|
| `scripts/terraform-backend-init.sh` | Creates S3 bucket and DynamoDB table for Terraform state |

### VPC Module
| File | Purpose |
|------|---------|
| `terraform/modules/vpc/main.tf` | VPC, subnets, IGW, NAT Gateway, route tables |
| `terraform/modules/vpc/variables.tf` | Input variables for VPC module |
| `terraform/modules/vpc/outputs.tf` | Outputs (VPC ID, subnet IDs, etc.) |

### EKS Module
| File | Purpose |
|------|---------|
| `terraform/modules/eks/main.tf` | EKS cluster, node group, IAM roles, OIDC provider |
| `terraform/modules/eks/variables.tf` | Input variables for EKS module |
| `terraform/modules/eks/outputs.tf` | Outputs (cluster endpoint, OIDC ARN, etc.) |

### Dev Environment
| File | Purpose |
|------|---------|
| `terraform/envs/dev/main.tf` | Module instantiation and provider config |
| `terraform/envs/dev/variables.tf` | Environment variable definitions |
| `terraform/envs/dev/outputs.tf` | Environment outputs |
| `terraform/envs/dev/backend.tf` | S3 backend configuration |
| `terraform/envs/dev/terraform.tfvars` | Variable values for dev |

---

## AWS Resources Created

### VPC Resources (8)
| Resource | Name/ID | Details |
|----------|---------|---------|
| VPC | `vpc-05d7e7219cff4affe` | CIDR: 10.0.0.0/16 |
| Public Subnet 1 | us-east-1a | CIDR: 10.0.1.0/24 |
| Public Subnet 2 | us-east-1b | CIDR: 10.0.2.0/24 |
| Public Subnet 3 | us-east-1c | CIDR: 10.0.3.0/24 |
| Private Subnet 1 | us-east-1a | CIDR: 10.0.11.0/24 |
| Private Subnet 2 | us-east-1b | CIDR: 10.0.12.0/24 |
| Private Subnet 3 | us-east-1c | CIDR: 10.0.13.0/24 |
| Internet Gateway | Attached to VPC | For public subnet internet access |
| NAT Gateway | In public subnet 1 | EIP: 184.72.254.152 |

### EKS Resources (7)
| Resource | Name/Value | Details |
|----------|------------|---------|
| EKS Cluster | `cloudops-platform-dev` | Kubernetes v1.29 |
| Cluster Endpoint | `https://9386C53E6F7652F1D0EDAAE6D3338D63.gr7.us-east-1.eks.amazonaws.com` | API server |
| Node Group | `cloudops-platform-dev-node-group` | 2 nodes running |
| Worker Nodes | 2x t3.micro | Free Tier eligible |
| Cluster IAM Role | `cloudops-platform-dev-cluster-role` | EKS cluster permissions |
| Node Group IAM Role | `cloudops-platform-dev-node-group-role` | Worker node permissions |
| OIDC Provider | Configured | For IRSA (IAM Roles for Service Accounts) |

### State Backend Resources (2)
| Resource | Name | Details |
|----------|------|---------|
| S3 Bucket | `cloudops-platform-terraform-state-us-east-1` | Versioning enabled, encrypted |
| DynamoDB Table | `cloudops-platform-terraform-locks` | State locking |

---

## Configuration Details

### Network Layout
```
VPC: 10.0.0.0/16
├── Public Subnets (for ALB, NAT Gateway)
│   ├── 10.0.1.0/24  (us-east-1a)
│   ├── 10.0.2.0/24  (us-east-1b)
│   └── 10.0.3.0/24  (us-east-1c)
└── Private Subnets (for EKS nodes, RDS)
    ├── 10.0.11.0/24 (us-east-1a)
    ├── 10.0.12.0/24 (us-east-1b)
    └── 10.0.13.0/24 (us-east-1c)
```

### EKS Cluster Configuration
| Setting | Value |
|---------|-------|
| Kubernetes Version | 1.29 |
| Instance Type | t3.micro (changed from t3.medium) |
| Desired Nodes | 2 |
| Min Nodes | 1 |
| Max Nodes | 3 |
| Disk Size | 20 GB |
| AMI Type | AL2_x86_64 |

---

## Deviations from Original Plan

| Original | Changed To | Reason |
|----------|------------|--------|
| t3.medium instances | t3.micro instances | AWS Free Tier account restriction |
| AWS CLI v1.22 | AWS CLI v2.34 | kubectl authentication compatibility |

---

## Verification Results

### Terraform State
- 27 resources successfully created and tracked
- State stored in S3 with DynamoDB locking

### EKS Cluster
```bash
$ kubectl get nodes
NAME                          STATUS   ROLES    AGE     VERSION
ip-10-0-12-117.ec2.internal   Ready    <none>   5m48s   v1.29.15-eks-ecaa3a6
ip-10-0-13-199.ec2.internal   Ready    <none>   5m48s   v1.29.15-eks-ecaa3a6
```

---

## Missing / Not Yet Implemented

These items are planned for later phases:

| Item | Phase |
|------|-------|
| RDS MySQL instance | Phase 5 |
| ECR repository | Phase 5 |
| Security groups for RDS | Phase 5 |
| aws-stop.sh script | Phase 10 |
| aws-status.sh script | Phase 10 |
| aws-nuke.sh script | Phase 10 |

---

## Cost Implications

| Resource | Hourly Cost | Monthly (24/7) |
|----------|-------------|----------------|
| EKS Control Plane | $0.10 | ~$73 |
| 2x t3.micro nodes | Free Tier | $0 (first 12 months) |
| NAT Gateway | $0.045 | ~$33 |
| **Total** | ~$0.145 | ~$106 |

**Note:** t3.micro instances are Free Tier eligible for first 750 hours/month during the first 12 months of AWS account.

---

## Next Steps

1. Create git tag `terraform-vpc-eks`
2. Proceed to Phase 4: Ansible node configuration
