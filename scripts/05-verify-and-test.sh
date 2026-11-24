#!/bin/bash
#=============================================================================
# EWB VPC Peering Lab — Part 5: Verification & Testing
# Student: Mohamed Dharik S
# Region: us-east-1
#
# NOTE: This script prints the MANUAL commands you need to run.
#       SSH commands must be run from YOUR LAPTOP, not from this script.
#=============================================================================

source ./env.sh

echo "============================================"
echo " PART 5: VERIFICATION & TESTING"
echo "============================================"
echo ""
echo "Before running the tests, set up your SSH config."
echo ""
echo "──────────────────────────────────────────────"
echo " STEP 1: Copy key & create SSH config"
echo "──────────────────────────────────────────────"
echo ""
echo "Run these on your laptop (WSL/Linux/macOS):"
echo ""
echo "  cp ewb-lab.pem ~/.ssh/ewb-lab.pem"
echo "  chmod 400 ~/.ssh/ewb-lab.pem"
echo ""
echo "Create/edit ~/.ssh/config with:"
echo ""
cat << SSHEOF
Host ewb-bastion
  HostName $BASTION_PUBLIC_IP
  User ec2-user
  IdentityFile ~/.ssh/ewb-lab.pem
  IdentitiesOnly yes

Host ewb-app-a
  HostName 10.10.2.10
  User ec2-user
  IdentityFile ~/.ssh/ewb-lab.pem
  IdentitiesOnly yes
  ProxyJump ewb-bastion

Host ewb-app-b
  HostName 10.20.1.10
  User ec2-user
  IdentityFile ~/.ssh/ewb-lab.pem
  IdentitiesOnly yes
  ProxyJump ewb-bastion
SSHEOF

echo ""
echo "──────────────────────────────────────────────"
echo " STEP 2: Run the tests (copy & paste each)"
echo "──────────────────────────────────────────────"
echo ""
echo "▸ TEST 01 — Bastion SSH"
echo "  ssh ewb-bastion"
echo "  (Type 'exit' to return)"
echo ""
echo "▸ TEST 02 — App-A SSH (via bastion)"
echo "  ssh ewb-app-a"
echo "  Then inside App-A run:"
echo "    hostname"
echo "    hostname -I"
echo ""
echo "▸ TEST 03 — Forward Ping (App-A -> App-B)"
echo "  While on App-A, run:"
echo "    ping -c 4 10.20.1.10"
echo "  Expected: 4 replies, 0% packet loss"
echo "  (Type 'exit' to return)"
echo ""
echo "▸ TEST 04 — App-B SSH (via bastion)"
echo "  ssh ewb-app-b"
echo "  Then inside App-B run:"
echo "    hostname"
echo "    hostname -I"
echo ""
echo "▸ TEST 05 — Reverse Ping (App-B -> App-A)"
echo "  While on App-B, run:"
echo "    ping -c 4 10.10.2.10"
echo "  Expected: 4 replies, 0% packet loss"
echo "  (Type 'exit' to return)"
echo ""
echo "──────────────────────────────────────────────"
echo " STEP 3: Controlled Failure Test"
echo "──────────────────────────────────────────────"
echo ""
echo "▸ Remove App-B ICMP rule:"
echo "  aws ec2 revoke-security-group-ingress \\"
echo "    --group-id $SG_APP_B_ID \\"
echo "    --ip-permissions 'IpProtocol=icmp,FromPort=8,ToPort=0,IpRanges=[{CidrIp=10.10.2.10/32}]' \\"
echo "    --region $REGION"
echo ""
echo "▸ SSH to App-A and test (should FAIL):"
echo "  ssh ewb-app-a"
echo "  ping -c 4 10.20.1.10"
echo "  (Expected: 100% packet loss)"
echo ""
echo "▸ Restore the rule:"
echo "  aws ec2 authorize-security-group-ingress \\"
echo "    --group-id $SG_APP_B_ID \\"
echo "    --ip-permissions 'IpProtocol=icmp,FromPort=8,ToPort=0,IpRanges=[{CidrIp=10.10.2.10/32,Description=ICMP Echo from App-A}]' \\"
echo "    --region $REGION"
echo ""
echo "▸ Retest (should PASS again):"
echo "  ssh ewb-app-a"
echo "  ping -c 4 10.20.1.10"
echo "  (Expected: 4 replies, 0% packet loss)"
echo ""
echo "──────────────────────────────────────────────"
echo " STEP 4: Isolation Evidence"
echo "──────────────────────────────────────────────"
echo ""
echo "▸ Confirm no public IP on App-A and App-B:"
echo "  aws ec2 describe-instances \\"
echo "    --instance-ids $APP_A_ID $APP_B_ID \\"
echo "    --query 'Reservations[].Instances[].[Tags[?Key==\`Name\`].Value|[0],PublicIpAddress]' \\"
echo "    --output table --region $REGION"
echo ""
echo "============================================"
echo " Take screenshots of every test result!"
echo "============================================"
