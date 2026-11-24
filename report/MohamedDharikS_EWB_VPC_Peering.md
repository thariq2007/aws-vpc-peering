# AWS VPC Peering — Mini Project Report

**Student:** Mohamed Dharik S
**Batch:** _(fill in your batch)_
**Project Title:** AWS VPC Peering — Private Connectivity Between Two VPCs
**Region:** us-east-1 (N. Virginia)
**Completion Date:** _(fill in date)_

---

## 1. Architecture Diagram & Design

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              YOUR LAPTOP                                    │
│                     SSH key: ~/.ssh/ewb-lab.pem                             │
└──────────────────────────────┬──────────────────────────────────────────────┘
                               │ SSH / port 22
                               ▼
                        ┌─────────────┐
                        │  Internet    │
                        │  Gateway     │
                        │  ewb-igw-a   │
                        └──────┬──────┘
                               │
  ┌────────────────────────────┼──────────────────────────────────┐
  │  VPC A: ewb-vpc-a                                             │
  │  CIDR: 10.10.0.0/16                                           │
  │                                                                │
  │  ┌──────────────────────────┐  ┌──────────────────────────┐   │
  │  │ Public Subnet            │  │ Private Subnet           │   │
  │  │ ewb-a-public             │  │ ewb-a-private            │   │
  │  │ 10.10.1.0/24             │  │ 10.10.2.0/24             │   │
  │  │                          │  │                          │   │
  │  │  ┌──────────────────┐   │  │  ┌──────────────────┐   │   │
  │  │  │ ewb-bastion      │   │  │  │ ewb-app-a        │   │   │
  │  │  │ 10.10.1.10       │───┼──┼─▸│ 10.10.2.10       │   │   │
  │  │  │ + Public IP      │   │  │  │ No Public IP     │   │   │
  │  │  │ SG: ewb-sg-bastn │   │  │  │ SG: ewb-sg-app-a │   │   │
  │  │  └──────────────────┘   │  │  └────────┬─────────┘   │   │
  │  │  RT: ewb-rt-a-public    │  │  RT: ewb-rt-a-private   │   │
  │  └──────────────────────────┘  └───────────┼──────────────┘   │
  └────────────────────────────────────────────┼──────────────────┘
                                               │
                                    ┌──────────┴──────────┐
                                    │   VPC PEERING        │
                                    │   ewb-a-b-peer       │
                                    │   pcx-...            │
                                    └──────────┬──────────┘
                                               │
  ┌────────────────────────────────────────────┼──────────────────┐
  │  VPC B: ewb-vpc-b                                             │
  │  CIDR: 10.20.0.0/16                                           │
  │  NO Internet Gateway                                          │
  │                                                                │
  │            ┌──────────────────────────┐                        │
  │            │ Private Subnet           │                        │
  │            │ ewb-b-private            │                        │
  │            │ 10.20.1.0/24             │                        │
  │            │                          │                        │
  │            │  ┌──────────────────┐   │                        │
  │            │  │ ewb-app-b        │   │                        │
  │            │  │ 10.20.1.10       │   │                        │
  │            │  │ No Public IP     │   │                        │
  │            │  │ SG: ewb-sg-app-b │   │                        │
  │            │  └──────────────────┘   │                        │
  │            │  RT: ewb-rt-b-private   │                        │
  │            └──────────────────────────┘                        │
  └────────────────────────────────────────────────────────────────┘
```

---

## 2. Resource Inventory

| Resource / Name Tag | Type | ID | CIDR / IP |
|---|---|---|---|
| ewb-vpc-a | VPC | `vpc-...` | 10.10.0.0/16 |
| ewb-vpc-b | VPC | `vpc-...` | 10.20.0.0/16 |
| ewb-a-public | Subnet (VPC A) | `subnet-...` | 10.10.1.0/24 |
| ewb-a-private | Subnet (VPC A) | `subnet-...` | 10.10.2.0/24 |
| ewb-b-private | Subnet (VPC B) | `subnet-...` | 10.20.1.0/24 |
| ewb-igw-a | Internet Gateway | `igw-...` | — |
| ewb-rt-a-public | Route Table (VPC A) | `rtb-...` | — |
| ewb-rt-a-private | Route Table (VPC A) | `rtb-...` | — |
| ewb-rt-b-private | Route Table (VPC B) | `rtb-...` | — |
| ewb-sg-bastion | Security Group (VPC A) | `sg-...` | — |
| ewb-sg-app-a | Security Group (VPC A) | `sg-...` | — |
| ewb-sg-app-b | Security Group (VPC B) | `sg-...` | — |
| ewb-bastion | EC2 Instance | `i-...` | 10.10.1.10 + Public |
| ewb-app-a | EC2 Instance | `i-...` | 10.10.2.10 |
| ewb-app-b | EC2 Instance | `i-...` | 10.20.1.10 |
| ewb-a-b-peer | Peering Connection | `pcx-...` | — |
| ewb-lab | Key Pair | — | — |

> **Fill in the actual IDs from the `env.sh` file after running the scripts.**

---

## 3. Subnet CIDRs & Route Tables

### ewb-rt-a-public (associated to: ewb-a-public)

| Destination | Target | Purpose |
|---|---|---|
| 10.10.0.0/16 | local | Bastion to App-A (within VPC A) |
| 0.0.0.0/0 | igw-... | Internet access for bastion |
| 10.20.0.0/16 | pcx-... | Bastion SSH to App-B via peering |

### ewb-rt-a-private (associated to: ewb-a-private)

| Destination | Target | Purpose |
|---|---|---|
| 10.10.0.0/16 | local | Existing VPC A local route |
| 10.20.0.0/16 | pcx-... | App-A to VPC B via peering |

### ewb-rt-b-private (associated to: ewb-b-private)

| Destination | Target | Purpose |
|---|---|---|
| 10.20.0.0/16 | local | Existing VPC B local route |
| 10.10.0.0/16 | pcx-... | Return path to VPC A via peering |

> _Insert screenshots of each route table from the AWS Console here._

---

## 4. Active Peering Connection

| Field | Value |
|---|---|
| Peering Connection Name | ewb-a-b-peer |
| Peering Connection ID | `pcx-...` |
| Status | **Active** |
| Requester VPC | ewb-vpc-a (`vpc-...`) — 10.10.0.0/16 |
| Accepter VPC | ewb-vpc-b (`vpc-...`) — 10.20.0.0/16 |

> _Insert screenshot of Active peering connection here._

---

## 5. Security Group Rules

### ewb-sg-bastion (VPC A)

| Type | Protocol | Port | Source | Description |
|---|---|---|---|---|
| SSH | TCP | 22 | _Your public IP_/32 | Laptop SSH access |

### ewb-sg-app-a (VPC A)

| Type | Protocol | Port | Source | Description |
|---|---|---|---|---|
| SSH | TCP | 22 | 10.10.1.10/32 | SSH from bastion |
| Custom ICMP | ICMP | Type 8, Code 0 | 10.20.1.10/32 | Echo Request from App-B |

### ewb-sg-app-b (VPC B)

| Type | Protocol | Port | Source | Description |
|---|---|---|---|---|
| SSH | TCP | 22 | 10.10.1.10/32 | SSH from bastion |
| Custom ICMP | ICMP | Type 8, Code 0 | 10.10.2.10/32 | Echo Request from App-A |

> _All groups retain the default outbound allow-all rule._

---

## 6. Test Results

### Test 01 — Baseline Failure (BEFORE peering routes)

**Host:** App-A (10.10.2.10)
**Command:** `ping -c 4 10.20.1.10`
**Expected:** No replies / 100% packet loss
**Result:** _(paste terminal output + screenshot)_

---

### Test 02 — Forward Ping (AFTER peering routes)

**Host:** App-A (10.10.2.10)
**Command:**
```
hostname
hostname -I
ping -c 4 10.20.1.10
```
**Expected:** 4 replies, 0% packet loss
**Result:** _(paste terminal output + screenshot)_

**Path explanation:** App-A (10.10.2.10) sends ICMP Echo Request → ewb-rt-a-private matches 10.20.0.0/16 → forwards to peering connection pcx-... → arrives at VPC B → App-B's security group allows ICMP from 10.10.2.10/32 → App-B replies → ewb-rt-b-private matches 10.10.0.0/16 → returns via peering → App-A receives reply.

---

### Test 03 — Reverse Ping (AFTER peering routes)

**Host:** App-B (10.20.1.10)
**Command:**
```
hostname
hostname -I
ping -c 4 10.10.2.10
```
**Expected:** 4 replies, 0% packet loss
**Result:** _(paste terminal output + screenshot)_

**Path explanation:** App-B (10.20.1.10) sends ICMP Echo Request → ewb-rt-b-private matches 10.10.0.0/16 → forwards to peering connection pcx-... → arrives at VPC A → App-A's security group allows ICMP from 10.20.1.10/32 → App-A replies → ewb-rt-a-private matches 10.20.0.0/16 → returns via peering → App-B receives reply.

---

### Test 04 — Private SSH to App-B (via bastion ProxyJump)

**Host:** Laptop
**Command:** `ssh ewb-app-b`
**Expected:** Shell on App-B through bastion
**Result:** _(paste terminal output + screenshot)_

---

### Test 05 — Isolation Evidence

**App-A Public IPv4:** None
**App-B Public IPv4:** None

> _Insert screenshot of EC2 instance details showing empty Public IPv4 fields._

---

## 7. Controlled Failure & Recovery

### Step 1: Remove ICMP rule from ewb-sg-app-b

Removed the inbound rule allowing ICMP Echo Request from 10.10.2.10/32.

**Command used:**
```bash
aws ec2 revoke-security-group-ingress \
  --group-id sg-... \
  --ip-permissions 'IpProtocol=icmp,FromPort=8,ToPort=0,IpRanges=[{CidrIp=10.10.2.10/32}]' \
  --region us-east-1
```

### Step 2: Forward Ping — Should FAIL

**Host:** App-A
**Command:** `ping -c 4 10.20.1.10`
**Expected:** 100% packet loss
**Result:** _(paste output + screenshot)_

**Explanation:** Even though the peering connection is Active and routes exist, App-B's security group no longer permits inbound ICMP from App-A. Security groups act as a stateful firewall at the instance level — the packet reaches VPC B but is dropped at App-B's network interface.

### Step 3: Restore the ICMP rule

```bash
aws ec2 authorize-security-group-ingress \
  --group-id sg-... \
  --ip-permissions 'IpProtocol=icmp,FromPort=8,ToPort=0,IpRanges=[{CidrIp=10.10.2.10/32,Description=ICMP Echo from App-A}]' \
  --region us-east-1
```

### Step 4: Forward Ping — Should PASS again

**Host:** App-A
**Command:** `ping -c 4 10.20.1.10`
**Expected:** 4 replies, 0% packet loss
**Result:** _(paste output + screenshot)_

---

## 8. Cleanup Evidence

All resources created for this project have been terminated/deleted:

- [x] EC2 instances terminated (ewb-bastion, ewb-app-a, ewb-app-b)
- [x] EBS volumes deleted (delete-on-termination)
- [x] Key pair deleted (ewb-lab)
- [x] Peering routes removed from all three route tables
- [x] Peering connection deleted (ewb-a-b-peer)
- [x] Security groups deleted
- [x] Subnets deleted
- [x] Custom route tables deleted
- [x] Internet gateway detached and deleted
- [x] VPCs deleted
- [x] Local key file removed

> _Insert screenshot of empty VPC/EC2 console filtered by Project tag._

---

## 9. What I Learned

- **Non-overlapping CIDRs** are mandatory for VPC peering. 10.10.0.0/16 and 10.20.0.0/16 were chosen to avoid overlap.
- **Peering alone doesn't enable traffic** — route tables on both sides must explicitly point the peer VPC CIDR to the peering connection.
- **Return routes are essential** — without 10.10.0.0/16 → pcx in VPC B's route table, reply packets have no path back.
- **The bastion's public subnet also needs a peering route** because ProxyJump makes the bastion (not my laptop) initiate the SSH connection to App-B.
- **Security groups are stateful** — allowing inbound ICMP Echo automatically permits the reply, but removing the inbound rule blocks the entire conversation.
- **VPC peering is non-transitive** — peering A↔B plus A↔C does not create B↔C connectivity.
- **VPC B cannot use VPC A's internet gateway** through peering — internet access is not transitive over peering connections.

---

**End of Report**
*Mohamed Dharik S — EWB VPC Peering Mini Project*
