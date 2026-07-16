# AWS Windows Active Directory Lab

An AWS-hosted Windows Server lab demonstrating Active Directory Domain Services,
DNS, Group Policy, PowerShell automation, file permissions, and practical IT
troubleshooting.

> **Project status:** Phase 2 complete — the AWS network and access controls have
> been deployed and verified. EC2 instances have not been launched yet.

## Project objective

The goal is to build and document a small, realistic Windows domain environment
that can be explained and defended in an IT interview. A Mac is used only as the
administrative workstation; both Windows servers run on Amazon EC2 in the Canada
Central (`ca-central-1`) Region.

The finished lab will demonstrate how to:

- Deploy and secure a basic AWS network for Windows workloads.
- Install Active Directory Domain Services and DNS.
- Join a second Windows Server to a domain.
- Organize identities with OUs, users, and security groups.
- Automate repeatable administration with PowerShell.
- Apply Group Policy and group-based file permissions.
- Diagnose and document realistic support incidents.

## Architecture

```mermaid
flowchart LR
    Mac["Mac administrative workstation<br/>Windows App / RDP"]

    subgraph AWS["AWS VPC — 10.20.0.0/16"]
        subgraph Subnet["Public subnet — 10.20.1.0/24"]
            DC["DC01<br/>10.20.1.10<br/>AD DS + DNS"]
            File["FILE01<br/>10.20.1.20<br/>Domain member + File Server"]
        end
    end

    Mac -->|"RDP restricted to administrator IP"| DC
    Mac -->|"RDP restricted to administrator IP"| File
    File -->|"DNS + domain services"| DC
```

See [Architecture](docs/architecture.md) for the complete design and
[Phase 2: AWS Network](docs/phase-2-network.md) for the implementation and
verification record.

## Environment

| Component         | Name                        | Address or value        | Status   | Purpose                                     |
| ----------------- | --------------------------- | ----------------------- | -------- | ------------------------------------------- |
| AWS Region        | Canada Central              | `ca-central-1`        | In use   | Hosts all lab resources                     |
| VPC               | `hassanlab-vpc`           | `10.20.0.0/16`        | Deployed | Isolated lab network                        |
| Subnet            | `hassanlab-public-subnet` | `10.20.1.0/24`        | Deployed | Initial EC2 subnet                          |
| Internet gateway  | `hassanlab-igw`           | —                      | Attached | Connects the VPC to the internet            |
| Route table       | `hassanlab-public-rt`     | `0.0.0.0/0` via IGW   | Active   | Routes subnet internet traffic              |
| Security group    | `hassanlab-windows-sg`    | RDP from one`/32`     | Active   | Controls administrative and internal access |
| Domain controller | `DC01`                    | `10.20.1.10`          | Planned  | AD DS and DNS                               |
| File server       | `FILE01`                  | `10.20.1.20`          | Planned  | Domain member and SMB shares                |
| AD DNS domain     | —                          | `corp.hassanlab.test` | Planned  | Private lab namespace                       |

The Status column distinguishes deployed, verified resources from components
that remain part of the design plan.

## Build roadmap

- [X] Phase 1: Initialize the repository and document the design.
- [X] Phase 2: Create the VPC, subnet, routing, and security groups.
- [ ] Phase 3: Launch `DC01` and `FILE01` on EC2.
- [ ] Phase 4: Install AD DS and DNS and create the domain.
- [ ] Phase 5: Join `FILE01` to the domain.
- [ ] Phase 6: Create departmental OUs, groups, and test users.
- [ ] Phase 7: Automate bulk user creation with PowerShell and CSV input.
- [ ] Phase 8: Configure departmental SMB shares and NTFS permissions.
- [ ] Phase 9: Configure and verify Group Policy.
- [ ] Phase 10: Simulate and resolve three support tickets.
- [ ] Phase 11: Finalize screenshots, lessons learned, and interview notes.

## Security and cost guardrails

- RDP (`TCP 3389`) will be restricted to the administrator's current public IP;
  it will never be open to the entire internet (`0.0.0.0/0`).
- AWS account IDs, access keys, passwords, private keys, and decrypted Windows
  administrator passwords will not be committed.
- Internal traffic is limited to instances that share the lab security group;
  internet-facing services other than restricted RDP are not exposed.
- Resources will be stopped or removed when they are not being used. EC2, EBS,
  and public IPv4 addresses can incur charges even in a small lab.
- Test users and company data will be entirely synthetic.

## Evidence and documentation standard

Each completed phase will include:

1. A short explanation of the concept and the implementation decision.
2. Sanitized screenshots or command verification that does not expose
   credentials, account details, or public IP addresses.
3. Commands or scripts used to configure and verify the result.
4. A brief note about any problem encountered and how it was resolved.

## Inspiration

This project was built using two Windows Server instances hosted on AWS
EC2 with an aim to learn.
