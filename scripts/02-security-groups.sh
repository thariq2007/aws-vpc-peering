#!/bin/bash
#=============================================================================
# EWB VPC Peering Lab — Part 2: Security Groups
# Student: Mohamed Dharik S
# Region: us-east-1
#=============================================================================
set -euo pipefail

# Load resource IDs from Part 1
source ./env.sh

echo "============================================"
echo " PART 2: Security Groups"
echo "============================================"

# Get your current public IP
echo ""
echo ">>> Detecting your public IP..."
MY_PUBLIC_IP=$(curl -s https://checkip.amazonaws.com)
echo "    Your public IP: $MY_PUBLIC_IP"

# ─── 1. Bastion Security Group ──────────────────────────────────────────────
echo ""
echo ">>> Creating ewb-sg-bastion..."
SG_BASTION_ID=$(aws ec2 create-security-group \
  --group-name ewb-sg-bastion \
  --description "EWB Lab - Bastion SSH from student laptop" \
  --vpc-id "$VPC_A_ID" \
  --region "$REGION" \
  --tag-specifications "ResourceType=security-group,Tags=[{Key=Name,Value=ewb-sg-bastion},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'GroupId' --output text)
echo "    SG Bastion: $SG_BASTION_ID"

# Inbound: SSH from your public IP only
aws ec2 authorize-security-group-ingress \
  --group-id "$SG_BASTION_ID" \
  --protocol tcp --port 22 \
  --cidr "${MY_PUBLIC_IP}/32" \
  --region "$REGION" > /dev/null
echo "    Rule: SSH/22 from ${MY_PUBLIC_IP}/32"

# ─── 2. App-A Security Group ────────────────────────────────────────────────
echo ""
echo ">>> Creating ewb-sg-app-a..."
SG_APP_A_ID=$(aws ec2 create-security-group \
  --group-name ewb-sg-app-a \
  --description "EWB Lab - App-A SSH from bastion + ICMP from App-B" \
  --vpc-id "$VPC_A_ID" \
  --region "$REGION" \
  --tag-specifications "ResourceType=security-group,Tags=[{Key=Name,Value=ewb-sg-app-a},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'GroupId' --output text)
echo "    SG App-A: $SG_APP_A_ID"

# Inbound: SSH from bastion private IP
aws ec2 authorize-security-group-ingress \
  --group-id "$SG_APP_A_ID" \
  --protocol tcp --port 22 \
  --cidr "10.10.1.10/32" \
  --region "$REGION" > /dev/null
echo "    Rule: SSH/22 from 10.10.1.10/32 (bastion)"

# Inbound: ICMP Echo Request from App-B
aws ec2 authorize-security-group-ingress \
  --group-id "$SG_APP_A_ID" \
  --ip-permissions "IpProtocol=icmp,FromPort=8,ToPort=0,IpRanges=[{CidrIp=10.20.1.10/32,Description=ICMP Echo from App-B}]" \
  --region "$REGION" > /dev/null
echo "    Rule: ICMP Echo Request from 10.20.1.10/32 (App-B)"

# ─── 3. App-B Security Group ────────────────────────────────────────────────
echo ""
echo ">>> Creating ewb-sg-app-b..."
SG_APP_B_ID=$(aws ec2 create-security-group \
  --group-name ewb-sg-app-b \
  --description "EWB Lab - App-B SSH from bastion + ICMP from App-A" \
  --vpc-id "$VPC_B_ID" \
  --region "$REGION" \
  --tag-specifications "ResourceType=security-group,Tags=[{Key=Name,Value=ewb-sg-app-b},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'GroupId' --output text)
echo "    SG App-B: $SG_APP_B_ID"

# Inbound: SSH from bastion private IP
aws ec2 authorize-security-group-ingress \
  --group-id "$SG_APP_B_ID" \
  --protocol tcp --port 22 \
  --cidr "10.10.1.10/32" \
  --region "$REGION" > /dev/null
echo "    Rule: SSH/22 from 10.10.1.10/32 (bastion)"

# Inbound: ICMP Echo Request from App-A
aws ec2 authorize-security-group-ingress \
  --group-id "$SG_APP_B_ID" \
  --ip-permissions "IpProtocol=icmp,FromPort=8,ToPort=0,IpRanges=[{CidrIp=10.10.2.10/32,Description=ICMP Echo from App-A}]" \
  --region "$REGION" > /dev/null
echo "    Rule: ICMP Echo Request from 10.10.2.10/32 (App-A)"

# ─── Save to env.sh ─────────────────────────────────────────────────────────
cat >> env.sh << EOF

# Security Groups
export SG_BASTION_ID="$SG_BASTION_ID"
export SG_APP_A_ID="$SG_APP_A_ID"
export SG_APP_B_ID="$SG_APP_B_ID"

# Your Public IP
export MY_PUBLIC_IP="$MY_PUBLIC_IP"
EOF

echo ""
echo "============================================"
echo " Security Groups Created"
echo "============================================"
echo " ewb-sg-bastion: $SG_BASTION_ID"
echo "   SSH/22 from ${MY_PUBLIC_IP}/32"
echo ""
echo " ewb-sg-app-a:   $SG_APP_A_ID"
echo "   SSH/22 from 10.10.1.10/32"
echo "   ICMP Echo from 10.20.1.10/32"
echo ""
echo " ewb-sg-app-b:   $SG_APP_B_ID"
echo "   SSH/22 from 10.10.1.10/32"
echo "   ICMP Echo from 10.10.2.10/32"
echo "============================================"
echo ""
echo ">>> Part 2 complete. Run 03-launch-instances.sh next."
