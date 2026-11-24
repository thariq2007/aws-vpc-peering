#!/bin/bash
#=============================================================================
# EWB VPC Peering Lab — Part 6: CLEANUP (Run when lab is complete)
# Student: Mohamed Dharik S
# Region: us-east-1
#
# WARNING: This will PERMANENTLY delete all lab resources!
#=============================================================================
set -euo pipefail

source ./env.sh

echo "============================================"
echo " PART 6: CLEANUP — Removing all lab resources"
echo "============================================"
echo ""
read -p "Are you sure you want to delete ALL lab resources? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
  echo "Aborted."
  exit 0
fi

# ─── 1. Terminate EC2 Instances ─────────────────────────────────────────────
echo ""
echo ">>> Terminating EC2 instances..."
aws ec2 terminate-instances \
  --instance-ids "$BASTION_ID" "$APP_A_ID" "$APP_B_ID" \
  --region "$REGION" > /dev/null
echo "    Terminated: $BASTION_ID, $APP_A_ID, $APP_B_ID"

echo ">>> Waiting for instances to terminate..."
aws ec2 wait instance-terminated \
  --instance-ids "$BASTION_ID" "$APP_A_ID" "$APP_B_ID" \
  --region "$REGION"
echo "    All instances terminated."

# ─── 2. Delete Key Pair ─────────────────────────────────────────────────────
echo ""
echo ">>> Deleting key pair..."
aws ec2 delete-key-pair --key-name ewb-lab --region "$REGION"
echo "    Key pair deleted."

# ─── 3. Delete Peering Routes & Connection ──────────────────────────────────
echo ""
echo ">>> Removing peering routes..."
aws ec2 delete-route --route-table-id "$RT_A_PRIVATE_ID" --destination-cidr-block 10.20.0.0/16 --region "$REGION" 2>/dev/null || true
aws ec2 delete-route --route-table-id "$RT_B_PRIVATE_ID" --destination-cidr-block 10.10.0.0/16 --region "$REGION" 2>/dev/null || true
aws ec2 delete-route --route-table-id "$RT_A_PUBLIC_ID" --destination-cidr-block 10.20.0.0/16 --region "$REGION" 2>/dev/null || true
echo "    Peering routes removed."

echo ">>> Deleting peering connection..."
aws ec2 delete-vpc-peering-connection --vpc-peering-connection-id "$PEER_ID" --region "$REGION" 2>/dev/null || true
echo "    Peering connection deleted."

# ─── 4. Delete Security Groups ──────────────────────────────────────────────
echo ""
echo ">>> Deleting security groups (waiting for ENIs to clear)..."
sleep 10
aws ec2 delete-security-group --group-id "$SG_BASTION_ID" --region "$REGION" 2>/dev/null || true
aws ec2 delete-security-group --group-id "$SG_APP_A_ID" --region "$REGION" 2>/dev/null || true
aws ec2 delete-security-group --group-id "$SG_APP_B_ID" --region "$REGION" 2>/dev/null || true
echo "    Security groups deleted."

# ─── 5. Delete Subnets ──────────────────────────────────────────────────────
echo ""
echo ">>> Deleting subnets..."
aws ec2 delete-subnet --subnet-id "$SUBNET_A_PUBLIC_ID" --region "$REGION"
aws ec2 delete-subnet --subnet-id "$SUBNET_A_PRIVATE_ID" --region "$REGION"
aws ec2 delete-subnet --subnet-id "$SUBNET_B_PRIVATE_ID" --region "$REGION"
echo "    Subnets deleted."

# ─── 6. Delete Route Tables ─────────────────────────────────────────────────
echo ""
echo ">>> Deleting custom route tables..."

# Disassociate first
for RT in "$RT_A_PUBLIC_ID" "$RT_A_PRIVATE_ID" "$RT_B_PRIVATE_ID"; do
  ASSOC_IDS=$(aws ec2 describe-route-tables --route-table-ids "$RT" --region "$REGION" \
    --query 'RouteTables[0].Associations[?!Main].RouteTableAssociationId' --output text 2>/dev/null || echo "")
  for ASSOC in $ASSOC_IDS; do
    aws ec2 disassociate-route-table --association-id "$ASSOC" --region "$REGION" 2>/dev/null || true
  done
  aws ec2 delete-route-table --route-table-id "$RT" --region "$REGION" 2>/dev/null || true
done
echo "    Route tables deleted."

# ─── 7. Detach & Delete IGW ─────────────────────────────────────────────────
echo ""
echo ">>> Detaching and deleting Internet Gateway..."
aws ec2 detach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_A_ID" --region "$REGION"
aws ec2 delete-internet-gateway --internet-gateway-id "$IGW_ID" --region "$REGION"
echo "    IGW deleted."

# ─── 8. Delete VPCs ─────────────────────────────────────────────────────────
echo ""
echo ">>> Deleting VPCs..."
aws ec2 delete-vpc --vpc-id "$VPC_A_ID" --region "$REGION"
echo "    VPC A deleted: $VPC_A_ID"
aws ec2 delete-vpc --vpc-id "$VPC_B_ID" --region "$REGION"
echo "    VPC B deleted: $VPC_B_ID"

echo ""
echo "============================================"
echo " CLEANUP COMPLETE"
echo "============================================"
echo " All EWB VPC Peering lab resources removed."
echo " Don't forget to delete ~/.ssh/ewb-lab.pem"
echo " and remove the ewb-* entries from ~/.ssh/config"
echo "============================================"
