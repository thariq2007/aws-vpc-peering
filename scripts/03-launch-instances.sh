#!/bin/bash
#=============================================================================
# EWB VPC Peering Lab — Part 3: Key Pair & EC2 Instances
# Student: Mohamed Dharik S
# Region: us-east-1
#=============================================================================
set -euo pipefail

source ./env.sh

echo "============================================"
echo " PART 3: Key Pair & EC2 Instances"
echo "============================================"

# ─── 1. Create Key Pair ─────────────────────────────────────────────────────
echo ""
echo ">>> Creating key pair ewb-lab..."
aws ec2 create-key-pair \
  --key-name ewb-lab \
  --key-type rsa \
  --region "$REGION" \
  --tag-specifications "ResourceType=key-pair,Tags=[{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'KeyMaterial' --output text > ewb-lab.pem

chmod 400 ewb-lab.pem
echo "    Key saved to ./ewb-lab.pem"

# ─── 2. Find latest Amazon Linux 2023 AMI ───────────────────────────────────
echo ""
echo ">>> Finding latest Amazon Linux 2023 AMI..."
AMI_ID=$(aws ec2 describe-images \
  --owners amazon \
  --filters \
    "Name=name,Values=al2023-ami-2023*-x86_64" \
    "Name=state,Values=available" \
    "Name=architecture,Values=x86_64" \
  --region "$REGION" \
  --query 'sort_by(Images, &CreationDate)[-1].ImageId' \
  --output text)
echo "    AMI: $AMI_ID"

INSTANCE_TYPE="t3.micro"
echo "    Instance type: $INSTANCE_TYPE"

# ─── 3. Launch ewb-bastion ──────────────────────────────────────────────────
echo ""
echo ">>> Launching ewb-bastion (10.10.1.10, public IP enabled)..."
BASTION_ID=$(aws ec2 run-instances \
  --image-id "$AMI_ID" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name ewb-lab \
  --subnet-id "$SUBNET_A_PUBLIC_ID" \
  --private-ip-address 10.10.1.10 \
  --security-group-ids "$SG_BASTION_ID" \
  --associate-public-ip-address \
  --block-device-mappings '[{"DeviceName":"/dev/xvda","Ebs":{"VolumeSize":8,"DeleteOnTermination":true}}]' \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=ewb-bastion},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --region "$REGION" \
  --query 'Instances[0].InstanceId' --output text)
echo "    Bastion Instance: $BASTION_ID"

# ─── 4. Launch ewb-app-a ────────────────────────────────────────────────────
echo ""
echo ">>> Launching ewb-app-a (10.10.2.10, NO public IP)..."
APP_A_ID=$(aws ec2 run-instances \
  --image-id "$AMI_ID" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name ewb-lab \
  --subnet-id "$SUBNET_A_PRIVATE_ID" \
  --private-ip-address 10.10.2.10 \
  --security-group-ids "$SG_APP_A_ID" \
  --no-associate-public-ip-address \
  --block-device-mappings '[{"DeviceName":"/dev/xvda","Ebs":{"VolumeSize":8,"DeleteOnTermination":true}}]' \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=ewb-app-a},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --region "$REGION" \
  --query 'Instances[0].InstanceId' --output text)
echo "    App-A Instance: $APP_A_ID"

# ─── 5. Launch ewb-app-b ────────────────────────────────────────────────────
echo ""
echo ">>> Launching ewb-app-b (10.20.1.10, NO public IP)..."
APP_B_ID=$(aws ec2 run-instances \
  --image-id "$AMI_ID" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name ewb-lab \
  --subnet-id "$SUBNET_B_PRIVATE_ID" \
  --private-ip-address 10.20.1.10 \
  --security-group-ids "$SG_APP_B_ID" \
  --no-associate-public-ip-address \
  --block-device-mappings '[{"DeviceName":"/dev/xvda","Ebs":{"VolumeSize":8,"DeleteOnTermination":true}}]' \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=ewb-app-b},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --region "$REGION" \
  --query 'Instances[0].InstanceId' --output text)
echo "    App-B Instance: $APP_B_ID"

# ─── 6. Wait for instances to be running ────────────────────────────────────
echo ""
echo ">>> Waiting for all instances to reach 'running' state..."
aws ec2 wait instance-running --instance-ids "$BASTION_ID" "$APP_A_ID" "$APP_B_ID" --region "$REGION"
echo "    All instances are running!"

# ─── 7. Get Bastion Public IP ───────────────────────────────────────────────
BASTION_PUBLIC_IP=$(aws ec2 describe-instances \
  --instance-ids "$BASTION_ID" \
  --region "$REGION" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
echo ""
echo "    Bastion Public IP: $BASTION_PUBLIC_IP"

# ─── Save to env.sh ─────────────────────────────────────────────────────────
cat >> env.sh << EOF

# AMI
export AMI_ID="$AMI_ID"

# Instance IDs
export BASTION_ID="$BASTION_ID"
export APP_A_ID="$APP_A_ID"
export APP_B_ID="$APP_B_ID"

# Bastion Public IP
export BASTION_PUBLIC_IP="$BASTION_PUBLIC_IP"
EOF

echo ""
echo "============================================"
echo " CHECKPOINT 02 — EC2 Instances"
echo "============================================"
echo " ewb-bastion:  $BASTION_ID"
echo "   Private IP: 10.10.1.10"
echo "   Public IP:  $BASTION_PUBLIC_IP"
echo ""
echo " ewb-app-a:    $APP_A_ID"
echo "   Private IP: 10.10.2.10"
echo "   Public IP:  None"
echo ""
echo " ewb-app-b:    $APP_B_ID"
echo "   Private IP: 10.20.1.10"
echo "   Public IP:  None"
echo "============================================"
echo ""
echo ">>> Part 3 complete. Run 04-peering-and-routes.sh next."
echo ""
echo ">>> IMPORTANT: Copy ewb-lab.pem to ~/.ssh/"
echo "    cp ewb-lab.pem ~/.ssh/ewb-lab.pem"
echo "    chmod 400 ~/.ssh/ewb-lab.pem"
