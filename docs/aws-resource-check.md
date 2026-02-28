# AWS Resource Check Commands

Quick reference for checking all AWS resources created by this project.

---

## Quick Status Check (All Resources)

```bash
# One-liner to check key resources
echo "VPC:" && aws ec2 describe-vpcs --filters "Name=tag:Project,Values=cloudops-platform" --query 'Vpcs[*].[VpcId,State]' --output table && \
echo "EKS:" && aws eks describe-cluster --name cloudops-platform-dev --query 'cluster.[name,status]' --output table 2>/dev/null && \
echo "Nodes:" && aws eks describe-nodegroup --cluster-name cloudops-platform-dev --nodegroup-name cloudops-platform-dev-node-group --query 'nodegroup.[nodegroupName,status,scalingConfig.desiredSize]' --output table 2>/dev/null
```

---

## VPC Resources

### VPC

```bash
# List VPC
aws ec2 describe-vpcs \
  --filters "Name=tag:Project,Values=cloudops-platform" \
  --query 'Vpcs[*].{VpcId:VpcId,CIDR:CidrBlock,State:State}' \
  --output table

# Get VPC ID for other commands
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=tag:Project,Values=cloudops-platform" --query 'Vpcs[0].VpcId' --output text)
echo "VPC ID: $VPC_ID"
```

### Subnets

```bash
# List all subnets in VPC
aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --query 'Subnets[*].{SubnetId:SubnetId,AZ:AvailabilityZone,CIDR:CidrBlock,Public:MapPublicIpOnLaunch}' \
  --output table

# Count subnets
aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --query 'length(Subnets)'
```

### Internet Gateway

```bash
# List Internet Gateway attached to VPC
aws ec2 describe-internet-gateways \
  --filters "Name=attachment.vpc-id,Values=$VPC_ID" \
  --query 'InternetGateways[*].{IGWId:InternetGatewayId,VpcId:Attachments[0].VpcId}' \
  --output table
```

### NAT Gateway

```bash
# List NAT Gateways (RUNNING = BILLING!)
aws ec2 describe-nat-gateways \
  --filter "Name=vpc-id,Values=$VPC_ID" \
  --query 'NatGateways[*].{NatGatewayId:NatGatewayId,State:State,PublicIP:NatGatewayAddresses[0].PublicIp}' \
  --output table
```

### Route Tables

```bash
# List route tables
aws ec2 describe-route-tables \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --query 'RouteTables[*].{RouteTableId:RouteTableId,Name:Tags[?Key==`Name`].Value|[0]}' \
  --output table
```

### Security Groups

```bash
# List security groups in VPC
aws ec2 describe-security-groups \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --query 'SecurityGroups[*].{GroupId:GroupId,GroupName:GroupName,Description:Description}' \
  --output table
```

### Elastic IPs

```bash
# List Elastic IPs (NAT Gateway uses one)
aws ec2 describe-addresses \
  --query 'Addresses[*].{AllocationId:AllocationId,PublicIp:PublicIp,AssociationId:AssociationId}' \
  --output table
```

---

## EKS Resources

### Cluster

```bash
# Describe cluster
aws eks describe-cluster \
  --name cloudops-platform-dev \
  --query 'cluster.{Name:name,Status:status,Version:version,Endpoint:endpoint}' \
  --output table

# Get cluster status only
aws eks describe-cluster \
  --name cloudops-platform-dev \
  --query 'cluster.status' \
  --output text
```

### Node Group

```bash
# List node groups
aws eks list-nodegroups \
  --cluster-name cloudops-platform-dev \
  --query 'nodegroups' \
  --output table

# Describe node group details
aws eks describe-nodegroup \
  --cluster-name cloudops-platform-dev \
  --nodegroup-name cloudops-platform-dev-node-group \
  --query 'nodegroup.{Name:nodegroupName,Status:status,InstanceTypes:instanceTypes,DesiredSize:scalingConfig.desiredSize,MinSize:scalingConfig.minSize,MaxSize:scalingConfig.maxSize}' \
  --output table

# Check node group health
aws eks describe-nodegroup \
  --cluster-name cloudops-platform-dev \
  --nodegroup-name cloudops-platform-dev-node-group \
  --query 'nodegroup.health' \
  --output json
```

### EC2 Worker Nodes

```bash
# List EC2 instances (EKS worker nodes)
aws ec2 describe-instances \
  --filters "Name=tag:eks:cluster-name,Values=cloudops-platform-dev" \
  --query 'Reservations[*].Instances[*].{InstanceId:InstanceId,Type:InstanceType,State:State.Name,PrivateIP:PrivateIpAddress,AZ:Placement.AvailabilityZone}' \
  --output table
```

---

## IAM Resources

### EKS Roles

```bash
# List IAM roles for this project
aws iam list-roles \
  --query 'Roles[?contains(RoleName,`cloudops-platform`)].{RoleName:RoleName,CreateDate:CreateDate}' \
  --output table

# Show cluster role
aws iam get-role \
  --role-name cloudops-platform-dev-cluster-role \
  --query 'Role.{RoleName:RoleName,Arn:Arn}' \
  --output table

# Show node group role
aws iam get-role \
  --role-name cloudops-platform-dev-node-group-role \
  --query 'Role.{RoleName:RoleName,Arn:Arn}' \
  --output table
```

---

## State Backend Resources

### S3 Bucket

```bash
# Check Terraform state bucket
aws s3 ls | grep cloudops-platform-terraform-state

# List contents
aws s3 ls s3://cloudops-platform-terraform-state-us-east-1/ --recursive
```

### DynamoDB Table

```bash
# Check lock table
aws dynamodb describe-table \
  --table-name cloudops-platform-terraform-locks \
  --query 'Table.{TableName:TableName,Status:TableStatus,ItemCount:ItemCount}' \
  --output table
```

---

## Cost-Related Checks

### What's Currently Running (Billing)

```bash
echo "=== RESOURCES INCURRING COSTS ==="

echo -e "\n--- EKS Cluster ($0.10/hr) ---"
aws eks describe-cluster --name cloudops-platform-dev --query 'cluster.status' --output text 2>/dev/null || echo "Not running"

echo -e "\n--- EC2 Instances (worker nodes) ---"
aws ec2 describe-instances \
  --filters "Name=tag:eks:cluster-name,Values=cloudops-platform-dev" "Name=instance-state-name,Values=running" \
  --query 'Reservations[*].Instances[*].[InstanceId,InstanceType,State.Name]' \
  --output table

echo -e "\n--- NAT Gateway ($0.045/hr + data) ---"
aws ec2 describe-nat-gateways \
  --filter "Name=state,Values=available" \
  --query 'NatGateways[*].[NatGatewayId,State]' \
  --output table
```

---

## Full Resource Inventory

```bash
# Save full inventory to file
{
  echo "=== CloudOps Platform AWS Resources ==="
  echo "Generated: $(date)"
  echo ""

  echo "=== VPC ==="
  aws ec2 describe-vpcs --filters "Name=tag:Project,Values=cloudops-platform" --output table

  echo "=== Subnets ==="
  aws ec2 describe-subnets --filters "Name=tag:Project,Values=cloudops-platform" --query 'Subnets[*].{SubnetId:SubnetId,AZ:AvailabilityZone,CIDR:CidrBlock}' --output table

  echo "=== EKS Cluster ==="
  aws eks describe-cluster --name cloudops-platform-dev --output table 2>/dev/null

  echo "=== EKS Node Group ==="
  aws eks describe-nodegroup --cluster-name cloudops-platform-dev --nodegroup-name cloudops-platform-dev-node-group --output table 2>/dev/null

  echo "=== EC2 Instances ==="
  aws ec2 describe-instances --filters "Name=tag:Project,Values=cloudops-platform" --query 'Reservations[*].Instances[*]' --output table

} > aws-inventory-$(date +%Y%m%d).txt

echo "Inventory saved to aws-inventory-$(date +%Y%m%d).txt"
```
