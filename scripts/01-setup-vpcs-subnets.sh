#!/bin/bash
#=============================================================================
# EWB VPC Peering Lab — Part 1: VPCs, Subnets, IGW, Route Tables
# Student: Mohamed Dharik S
# Region: us-east-1
#=============================================================================
set -euo pipefail

REGION="us-east-1"
AZ="${REGION}a"
PROJECT_TAG="EWB-VPC-Peering"
STUDENT_NAME="Mohamed Dharik S"

echo "============================================"
echo " PART 1: VPCs, Subnets, IGW & Route Tables"
echo "============================================"

# ─── 1. Create VPC A ────────────────────────────────────────────────────────
echo ""
echo ">>> Creating VPC A (10.10.0.0/16)..."
VPC_A_ID=$(aws ec2 create-vpc \
  --cidr-block 10.10.0.0/16 \
  --region "$REGION" \
  --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=ewb-vpc-a},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'Vpc.VpcId' --output text)
echo "    VPC A ID: $VPC_A_ID"

# Enable DNS hostnames for VPC A
aws ec2 modify-vpc-attribute --vpc-id "$VPC_A_ID" --enable-dns-hostnames '{"Value":true}' --region "$REGION"
echo "    DNS hostnames enabled for VPC A"

# ─── 2. Create VPC B ────────────────────────────────────────────────────────
echo ""
echo ">>> Creating VPC B (10.20.0.0/16)..."
VPC_B_ID=$(aws ec2 create-vpc \
  --cidr-block 10.20.0.0/16 \
  --region "$REGION" \
  --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=ewb-vpc-b},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'Vpc.VpcId' --output text)
echo "    VPC B ID: $VPC_B_ID"

aws ec2 modify-vpc-attribute --vpc-id "$VPC_B_ID" --enable-dns-hostnames '{"Value":true}' --region "$REGION"
echo "    DNS hostnames enabled for VPC B"

# ─── 3. Create Subnets ──────────────────────────────────────────────────────
echo ""
echo ">>> Creating subnets..."

# Public Subnet A
SUBNET_A_PUBLIC_ID=$(aws ec2 create-subnet \
  --vpc-id "$VPC_A_ID" \
  --cidr-block 10.10.1.0/24 \
  --availability-zone "$AZ" \
  --region "$REGION" \
  --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=ewb-a-public},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'Subnet.SubnetId' --output text)
echo "    Public Subnet A: $SUBNET_A_PUBLIC_ID"

# Private Subnet A
SUBNET_A_PRIVATE_ID=$(aws ec2 create-subnet \
  --vpc-id "$VPC_A_ID" \
  --cidr-block 10.10.2.0/24 \
  --availability-zone "$AZ" \
  --region "$REGION" \
  --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=ewb-a-private},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'Subnet.SubnetId' --output text)
echo "    Private Subnet A: $SUBNET_A_PRIVATE_ID"

# Private Subnet B
SUBNET_B_PRIVATE_ID=$(aws ec2 create-subnet \
  --vpc-id "$VPC_B_ID" \
  --cidr-block 10.20.1.0/24 \
  --availability-zone "$AZ" \
  --region "$REGION" \
  --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=ewb-b-private},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'Subnet.SubnetId' --output text)
echo "    Private Subnet B: $SUBNET_B_PRIVATE_ID"

# ─── 4. Create & Attach Internet Gateway ────────────────────────────────────
echo ""
echo ">>> Creating Internet Gateway..."
IGW_ID=$(aws ec2 create-internet-gateway \
  --region "$REGION" \
  --tag-specifications "ResourceType=internet-gateway,Tags=[{Key=Name,Value=ewb-igw-a},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'InternetGateway.InternetGatewayId' --output text)
echo "    IGW ID: $IGW_ID"

aws ec2 attach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_A_ID" --region "$REGION"
echo "    IGW attached to VPC A"

# ─── 5. Create Route Tables ─────────────────────────────────────────────────
echo ""
echo ">>> Creating route tables..."

# Public Route Table (VPC A)
RT_A_PUBLIC_ID=$(aws ec2 create-route-table \
  --vpc-id "$VPC_A_ID" \
  --region "$REGION" \
  --tag-specifications "ResourceType=route-table,Tags=[{Key=Name,Value=ewb-rt-a-public},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'RouteTable.RouteTableId' --output text)
echo "    Public RT (VPC A): $RT_A_PUBLIC_ID"

# Associate public subnet
aws ec2 associate-route-table --route-table-id "$RT_A_PUBLIC_ID" --subnet-id "$SUBNET_A_PUBLIC_ID" --region "$REGION" > /dev/null
echo "    Associated ewb-a-public with ewb-rt-a-public"

# Add internet route
aws ec2 create-route --route-table-id "$RT_A_PUBLIC_ID" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID" --region "$REGION" > /dev/null
echo "    Added 0.0.0.0/0 -> IGW route"

# Private Route Table (VPC A)
RT_A_PRIVATE_ID=$(aws ec2 create-route-table \
  --vpc-id "$VPC_A_ID" \
  --region "$REGION" \
  --tag-specifications "ResourceType=route-table,Tags=[{Key=Name,Value=ewb-rt-a-private},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'RouteTable.RouteTableId' --output text)
echo "    Private RT (VPC A): $RT_A_PRIVATE_ID"

aws ec2 associate-route-table --route-table-id "$RT_A_PRIVATE_ID" --subnet-id "$SUBNET_A_PRIVATE_ID" --region "$REGION" > /dev/null
echo "    Associated ewb-a-private with ewb-rt-a-private"

# Private Route Table (VPC B)
RT_B_PRIVATE_ID=$(aws ec2 create-route-table \
  --vpc-id "$VPC_B_ID" \
  --region "$REGION" \
  --tag-specifications "ResourceType=route-table,Tags=[{Key=Name,Value=ewb-rt-b-private},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'RouteTable.RouteTableId' --output text)
echo "    Private RT (VPC B): $RT_B_PRIVATE_ID"

aws ec2 associate-route-table --route-table-id "$RT_B_PRIVATE_ID" --subnet-id "$SUBNET_B_PRIVATE_ID" --region "$REGION" > /dev/null
echo "    Associated ewb-b-private with ewb-rt-b-private"

# ─── Save Resource IDs ──────────────────────────────────────────────────────
echo ""
echo ">>> Saving resource IDs to env.sh..."
cat > env.sh << EOF
# EWB VPC Peering Lab — Resource IDs
# Generated: $(date -u '+%Y-%m-%d %H:%M:%S UTC')
export REGION="$REGION"
export AZ="$AZ"
export PROJECT_TAG="$PROJECT_TAG"
export STUDENT_NAME="$STUDENT_NAME"

# VPCs
export VPC_A_ID="$VPC_A_ID"
export VPC_B_ID="$VPC_B_ID"

# Subnets
export SUBNET_A_PUBLIC_ID="$SUBNET_A_PUBLIC_ID"
export SUBNET_A_PRIVATE_ID="$SUBNET_A_PRIVATE_ID"
export SUBNET_B_PRIVATE_ID="$SUBNET_B_PRIVATE_ID"

# Internet Gateway
export IGW_ID="$IGW_ID"

# Route Tables
export RT_A_PUBLIC_ID="$RT_A_PUBLIC_ID"
export RT_A_PRIVATE_ID="$RT_A_PRIVATE_ID"
export RT_B_PRIVATE_ID="$RT_B_PRIVATE_ID"
EOF

echo ""
echo "============================================"
echo " CHECKPOINT 01 — Network infrastructure"
echo "============================================"
echo " VPC A:              $VPC_A_ID  (10.10.0.0/16)"
echo " VPC B:              $VPC_B_ID  (10.20.0.0/16)"
echo " Public Subnet A:    $SUBNET_A_PUBLIC_ID  (10.10.1.0/24)"
echo " Private Subnet A:   $SUBNET_A_PRIVATE_ID  (10.10.2.0/24)"
echo " Private Subnet B:   $SUBNET_B_PRIVATE_ID  (10.20.1.0/24)"
echo " Internet Gateway:   $IGW_ID"
echo " RT Public (VPC A):  $RT_A_PUBLIC_ID"
echo " RT Private (VPC A): $RT_A_PRIVATE_ID"
echo " RT Private (VPC B): $RT_B_PRIVATE_ID"
echo "============================================"
echo ""
echo ">>> Part 1 complete. Run 02-security-groups.sh next."
