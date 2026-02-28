#!/bin/bash
#
# aws-stop.sh - Stop all AWS resources to avoid charges
#
# This script destroys all Terraform-managed infrastructure.
# EKS control plane ($0.10/hr) and NAT Gateway ($0.045/hr) cannot be
# "stopped" - they must be deleted to stop billing.
#
# Usage: ./scripts/aws-stop.sh
#
# What this script does:
# 1. Shows current running resources and estimated costs
# 2. Scales EKS node group to 0 (quick stop for worker nodes)
# 3. Runs terraform destroy to remove all infrastructure
# 4. Verifies nothing is left running
#
# What is NOT deleted (minimal cost):
# - S3 bucket (terraform state) - pennies/month
# - DynamoDB table (state locks) - free tier eligible
#

set -e

REGION="us-east-1"
CLUSTER_NAME="cloudops-platform-dev"
NODE_GROUP_NAME="cloudops-platform-dev-node-group"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TERRAFORM_DIR="$PROJECT_DIR/terraform/envs/dev"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "=============================================="
echo "  CloudOps Platform - Stop All Resources"
echo "=============================================="
echo ""

# Function to check if a resource exists
check_cluster() {
    aws eks describe-cluster --name "$CLUSTER_NAME" --region "$REGION" 2>/dev/null
}

check_nodegroup() {
    aws eks describe-nodegroup --cluster-name "$CLUSTER_NAME" --nodegroup-name "$NODE_GROUP_NAME" --region "$REGION" 2>/dev/null
}

# Show current status
echo -e "${YELLOW}=== Current Running Resources ===${NC}"
echo ""

# Check EKS Cluster
echo -n "EKS Cluster ($CLUSTER_NAME): "
if check_cluster > /dev/null 2>&1; then
    CLUSTER_STATUS=$(aws eks describe-cluster --name "$CLUSTER_NAME" --region "$REGION" --query 'cluster.status' --output text 2>/dev/null)
    echo -e "${RED}$CLUSTER_STATUS - \$0.10/hr${NC}"
else
    echo -e "${GREEN}Not running${NC}"
fi

# Check Node Group
echo -n "EKS Node Group: "
if check_nodegroup > /dev/null 2>&1; then
    NODE_COUNT=$(aws eks describe-nodegroup --cluster-name "$CLUSTER_NAME" --nodegroup-name "$NODE_GROUP_NAME" --region "$REGION" --query 'nodegroup.scalingConfig.desiredSize' --output text 2>/dev/null)
    NODE_STATUS=$(aws eks describe-nodegroup --cluster-name "$CLUSTER_NAME" --nodegroup-name "$NODE_GROUP_NAME" --region "$REGION" --query 'nodegroup.status' --output text 2>/dev/null)
    if [ "$NODE_COUNT" -gt 0 ]; then
        echo -e "${RED}$NODE_STATUS ($NODE_COUNT nodes) - t3.micro free tier${NC}"
    else
        echo -e "${GREEN}$NODE_STATUS (0 nodes)${NC}"
    fi
else
    echo -e "${GREEN}Not running${NC}"
fi

# Check NAT Gateway
echo -n "NAT Gateway: "
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=tag:Project,Values=cloudops-platform" --query 'Vpcs[0].VpcId' --output text --region "$REGION" 2>/dev/null)
if [ "$VPC_ID" != "None" ] && [ -n "$VPC_ID" ]; then
    NAT_COUNT=$(aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=$VPC_ID" "Name=state,Values=available" --query 'length(NatGateways)' --output text --region "$REGION" 2>/dev/null)
    if [ "$NAT_COUNT" -gt 0 ]; then
        echo -e "${RED}Running ($NAT_COUNT) - \$0.045/hr${NC}"
    else
        echo -e "${GREEN}Not running${NC}"
    fi
else
    echo -e "${GREEN}Not running${NC}"
fi

# Check EC2 instances
echo -n "EC2 Instances: "
EC2_COUNT=$(aws ec2 describe-instances --filters "Name=tag:eks:cluster-name,Values=$CLUSTER_NAME" "Name=instance-state-name,Values=running" --query 'length(Reservations[*].Instances[*])' --output text --region "$REGION" 2>/dev/null || echo "0")
if [ "$EC2_COUNT" -gt 0 ]; then
    echo -e "${RED}$EC2_COUNT running${NC}"
else
    echo -e "${GREEN}None running${NC}"
fi

echo ""
echo "=============================================="
echo -e "${YELLOW}Estimated hourly cost while running: ~\$0.15/hr${NC}"
echo -e "${YELLOW}(EKS control plane + NAT Gateway)${NC}"
echo "=============================================="
echo ""

# Confirmation
echo -e "${RED}WARNING: This will DESTROY all infrastructure!${NC}"
echo ""
read -p "Type 'DESTROY' to confirm: " CONFIRM

if [ "$CONFIRM" != "DESTROY" ]; then
    echo "Aborted. No changes made."
    exit 0
fi

echo ""
echo "Starting teardown..."
echo ""

# Step 1: Scale node group to 0 first (faster than waiting for terraform)
echo -e "${YELLOW}Step 1: Scaling node group to 0...${NC}"
if check_nodegroup > /dev/null 2>&1; then
    aws eks update-nodegroup-config \
        --cluster-name "$CLUSTER_NAME" \
        --nodegroup-name "$NODE_GROUP_NAME" \
        --scaling-config minSize=0,maxSize=1,desiredSize=0 \
        --region "$REGION" 2>/dev/null || true
    echo "Node group scaling initiated..."
else
    echo "Node group not found, skipping..."
fi

# Step 2: Run terraform destroy
echo ""
echo -e "${YELLOW}Step 2: Running terraform destroy...${NC}"
echo ""

cd "$TERRAFORM_DIR"

# Initialize terraform if needed
if [ ! -d ".terraform" ]; then
    echo "Initializing Terraform..."
    terraform init -input=false
fi

# Run destroy
terraform destroy -auto-approve

echo ""
echo -e "${GREEN}=============================================="
echo "  Teardown Complete!"
echo "==============================================${NC}"
echo ""

# Final verification
echo "Verifying resources are deleted..."
echo ""

echo -n "EKS Cluster: "
if check_cluster > /dev/null 2>&1; then
    echo -e "${RED}Still exists (may take a few minutes to fully delete)${NC}"
else
    echo -e "${GREEN}Deleted${NC}"
fi

echo -n "VPC: "
VPC_CHECK=$(aws ec2 describe-vpcs --filters "Name=tag:Project,Values=cloudops-platform" --query 'Vpcs[0].VpcId' --output text --region "$REGION" 2>/dev/null)
if [ "$VPC_CHECK" != "None" ] && [ -n "$VPC_CHECK" ]; then
    echo -e "${RED}Still exists${NC}"
else
    echo -e "${GREEN}Deleted${NC}"
fi

echo ""
echo "Resources that remain (minimal/no cost):"
echo "  - S3 bucket: cloudops-platform-terraform-state-us-east-1"
echo "  - DynamoDB table: cloudops-platform-terraform-locks"
echo ""
echo "These store your Terraform state and are needed for future deployments."
echo "To delete these too, run: ./scripts/aws-nuke.sh"
echo ""
echo -e "${GREEN}You can now sleep without AWS charges!${NC}"
