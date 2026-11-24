# AWS VPC Peering — Mini Project

**Student:** Mohamed Dharik S  
**Course:** AWS with DevOps Internship (EWB Courses)  
**Region:** us-east-1 (N. Virginia)  

---

## 🎯 Project Objective

Connect two VPCs using **VPC Peering** and prove private connectivity between them using EC2 instances, custom route tables, security groups, and a bastion host.

## 🏗️ Architecture

```
 YOUR LAPTOP
      │ SSH
      ▼
┌─────────────────────────────────────┐     ┌──────────────────────────┐
│  VPC A: 10.10.0.0/16               │     │  VPC B: 10.20.0.0/16    │
│                                     │     │                          │
│  ┌────────────┐  ┌────────────┐    │     │  ┌────────────┐         │
│  │ Public     │  │ Private    │    │     │  │ Private    │         │
│  │ Subnet     │  │ Subnet     │    │     │  │ Subnet     │         │
│  │ 10.10.1.0  │  │ 10.10.2.0  │    │ PCX │  │ 10.20.1.0  │         │
│  │            │  │            │◄═══╪═════╪═▶│            │         │
│  │ Bastion    │  │ App-A      │    │     │  │ App-B      │         │
│  │ 10.10.1.10 │  │ 10.10.2.10 │    │     │  │ 10.20.1.10 │         │
│  └────────────┘  └────────────┘    │     │  └────────────┘         │
│       IGW ✓                        │     │       No IGW            │
└─────────────────────────────────────┘     └──────────────────────────┘
```

## 📂 Project Structure

```
├── README.md                          # This file
├── scripts/
│   ├── 01-setup-vpcs-subnets.sh       # Create VPCs, subnets, IGW, route tables
│   ├── 02-security-groups.sh          # Create security groups with inbound rules
│   ├── 03-launch-instances.sh         # Create key pair & launch 3 EC2 instances
│   ├── 04-peering-and-routes.sh       # Create peering + add routes
│   ├── 05-verify-and-test.sh          # Test commands & SSH config
│   └── 06-cleanup.sh                  # Tear down all resources
├── report/
│   └── MohamedDharikS_EWB_VPC_Peering.md   # Full project report
└── screenshots/
    └── (add your screenshots here)
```

## 🔧 Resources Created

| Resource | Name | CIDR / IP |
|---|---|---|
| VPC A | ewb-vpc-a | 10.10.0.0/16 |
| VPC B | ewb-vpc-b | 10.20.0.0/16 |
| Public Subnet (VPC A) | ewb-a-public | 10.10.1.0/24 |
| Private Subnet (VPC A) | ewb-a-private | 10.10.2.0/24 |
| Private Subnet (VPC B) | ewb-b-private | 10.20.1.0/24 |
| Internet Gateway | ewb-igw-a | — |
| Bastion Host | ewb-bastion | 10.10.1.10 + Public IP |
| App Server A | ewb-app-a | 10.10.2.10 (private only) |
| App Server B | ewb-app-b | 10.20.1.10 (private only) |
| Peering Connection | ewb-a-b-peer | VPC A ↔ VPC B |

## ✅ Test Results Summary

| Test | Description | Result |
|---|---|---|
| Baseline | Ping App-B before peering | ❌ 100% packet loss |
| Forward Ping | App-A → App-B after peering | ✅ 0% packet loss |
| Reverse Ping | App-B → App-A after peering | ✅ 0% packet loss |
| SSH via Bastion | Laptop → Bastion → App-B | ✅ Connected |
| Isolation | No public IP on App-A & App-B | ✅ Verified |
| Controlled Failure | Remove ICMP rule → ping fails | ❌ → ✅ Recovered |

## 📝 Key Learnings

- VPC Peering requires **non-overlapping CIDRs**
- Peering alone doesn't enable traffic — **route tables on both sides** must point to the peering connection
- **Return routes** are essential — without them, replies can't get back
- **Security groups** are the final gatekeeper — even with correct routes, blocked rules = no traffic
- VPC Peering is **non-transitive** — A↔B + A↔C ≠ B↔C
- VPC B **cannot** use VPC A's Internet Gateway through peering

---

*EWB Courses — Learn. Elevate. Empower.*
