#!/bin/bash
#=============================================================================
# EWB VPC Peering Lab — Part 4: VPC Peering & Route Updates
# Student: Mohamed Dharik S
# Region: us-east-1
#=============================================================================
set -euo pipefail

source ./env.sh

echo "============================================"
echo " PART 4: VPC Peering & Routes"
echo "============================================"

# ─── 1. Create Peering Connection ───────────────────────────────────────────
echo ""
echo ">>> Creating VPC peering connection (VPC A <-> VPC B)..."
PEER_ID=$(aws ec2 create-vpc-peering-connection \
  --vpc-id "$VPC_A_ID" \
  --peer-vpc-id "$VPC_B_ID" \
  --region "$REGION" \
  --tag-specifications "ResourceType=vpc-peering-connection,Tags=[{Key=Name,Value=ewb-a-b-peer},{Key=Project,Value=$PROJECT_TAG},{Key=Student,Value=$STUDENT_NAME}]" \
  --query 'VpcPeeringConnection.VpcPeeringConnectionId' --output text)
echo "    Peering ID: $PEER_ID"

# ─── 2. Accept Peering Connection ───────────────────────────────────────────
echo ""
echo ">>> Accepting peering connection..."
aws ec2 accept-vpc-peering-connection \
  --vpc-peering-connection-id "$PEER_ID" \
  --region "$REGION" > /dev/null
echo "    Peering accepted!"

# Wait for active status
echo ">>> Waiting for Active status..."
sleep 5
STATUS=$(aws ec2 describe-vpc-peering-connections \
  --vpc-peering-connection-ids "$PEER_ID" \
  --region "$REGION" \
  --query 'VpcPeeringConnections[0].Status.Code' --output text)
echo "    Status: $STATUS"

# ─── 3. Add Peering Routes ──────────────────────────────────────────────────
echo ""
echo ">>> Adding peering routes to route tables..."

# ewb-rt-a-private: 10.20.0.0/16 -> pcx
aws ec2 create-route \
  --route-table-id "$RT_A_PRIVATE_ID" \
  --destination-cidr-block 10.20.0.0/16 \
  --vpc-peering-connection-id "$PEER_ID" \
  --region "$REGION" > /dev/null
echo "    ewb-rt-a-private: 10.20.0.0/16 -> $PEER_ID"

# ewb-rt-b-private: 10.10.0.0/16 -> pcx
aws ec2 create-route \
  --route-table-id "$RT_B_PRIVATE_ID" \
  --destination-cidr-block 10.10.0.0/16 \
  --vpc-peering-connection-id "$PEER_ID" \
  --region "$REGION" > /dev/null
echo "    ewb-rt-b-private: 10.10.0.0/16 -> $PEER_ID"

# ewb-rt-a-public: 10.20.0.0/16 -> pcx (for bastion SSH to App-B via ProxyJump)
aws ec2 create-route \
  --route-table-id "$RT_A_PUBLIC_ID" \
  --destination-cidr-block 10.20.0.0/16 \
  --vpc-peering-connection-id "$PEER_ID" \
  --region "$REGION" > /dev/null
echo "    ewb-rt-a-public:  10.20.0.0/16 -> $PEER_ID"

# ─── Save to env.sh ─────────────────────────────────────────────────────────
cat >> env.sh << EOF

# Peering
export PEER_ID="$PEER_ID"
EOF

echo ""
echo "============================================"
echo " CHECKPOINT 03 & 04 — Peering & Routes"
echo "============================================"
echo " Peering Connection: $PEER_ID (Status: $STATUS)"
echo " Requester VPC:      $VPC_A_ID (10.10.0.0/16)"
echo " Accepter VPC:       $VPC_B_ID (10.20.0.0/16)"
echo ""
echo " Route Updates:"
echo "   ewb-rt-a-private → 10.20.0.0/16 via $PEER_ID"
echo "   ewb-rt-b-private → 10.10.0.0/16 via $PEER_ID"
echo "   ewb-rt-a-public  → 10.20.0.0/16 via $PEER_ID"
echo "============================================"
echo ""
echo ">>> Part 4 complete. Run 05-verify-and-test.sh next."
