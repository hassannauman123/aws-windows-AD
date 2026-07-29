# AWS Windows Active Directory Lab

An AWS-hosted Windows Server lab demonstrating Active Directory Domain Services,
DNS, Group Policy, PowerShell automation, file permissions, and practical IT
troubleshooting.

> **Project status:** Phase 10 complete — the AWS network, Windows domain,
> identity automation, file services, and Group Policy are deployed and
> verified. Real build incidents and separate operational support runbooks are
> documented without presenting hypothetical scenarios as performed tests.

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
            File["FILE01<br/>10.20.1.20<br/>Domain member + SMB file server"]
        end
    end

    Mac -->|"RDP restricted to administrator IP"| DC
    Mac -->|"RDP restricted to administrator IP"| File
    File -->|"DNS + domain services"| DC
```

See [Architecture](docs/architecture.md) for the complete design. Build records
cover the [AWS network](docs/phase-2-network.md),
[EC2 deployment](docs/phase-3-ec2.md),
[Active Directory deployment](docs/phase-4-active-directory.md),
[domain join](docs/phase-5-domain-join.md),
[directory structure](docs/phase-6-directory-structure.md),
[user automation](docs/phase-7-user-automation.md), and
[file shares](docs/phase-8-file-shares.md),
[Group Policy](docs/phase-9-group-policy.md), and
[troubleshooting and operational runbooks](docs/phase-10-troubleshooting-runbook.md).
The
[Concepts Learned](docs/concepts-learned.md) page explains the main ideas in
plain language. The reproducible roster and automation are in
[scripts](scripts/README.md).

## Environment

| Component         | Name                       | Address or value       | Status   | Purpose                                     |
| ----------------- | -------------------------- | ---------------------- | -------- | ------------------------------------------- |
| AWS Region        | Canada Central             | `ca-central-1`         | In use   | Hosts all lab resources                     |
| VPC               | `hassanlab-vpc`            | `10.20.0.0/16`         | Deployed | Isolated lab network                        |
| Subnet            | `hassanlab-public-subnet`  | `10.20.1.0/24`         | Deployed | Initial EC2 subnet                          |
| Internet gateway  | `hassanlab-igw`            | —                      | Attached | Connects the VPC to the internet            |
| Route table       | `hassanlab-public-rt`      | `0.0.0.0/0` via IGW    | Active   | Routes subnet internet traffic              |
| Security group    | `hassanlab-windows-sg`     | RDP from one `/32`     | Active   | Controls administrative and internal access |
| Domain controller | `DC01`                     | `10.20.1.10`           | Deployed | AD DS and DNS                               |
| File server       | `FILE01`                   | `10.20.1.20`           | Active   | Domain member and SMB file server           |
| AD DNS domain     | —                          | `corp.hassanlab.test`  | Active   | Private lab namespace                       |

The Status column distinguishes deployed, verified resources from components
that remain part of the design plan.

## Build roadmap

- [X] Phase 1: Initialize the repository and document the design.
- [X] Phase 2: Create the VPC, subnet, routing, and security groups.
- [X] Phase 3: Launch `DC01` and `FILE01` on EC2.
- [X] Phase 4: Install AD DS and DNS and create the domain.
- [X] Phase 5: Join `FILE01` to the domain.
- [X] Phase 6: Create departmental OUs, groups, and test users.
- [X] Phase 7: Automate bulk user creation with PowerShell and CSV input.
- [X] Phase 8: Configure departmental SMB shares and NTFS permissions.
- [X] Phase 9: Configure and verify Group Policy.
- [X] Phase 10: Document real incidents and operational support runbooks.
- [ ] Phase 11: Finalize screenshots, lessons learned, and interview notes.

## Security and cost guardrails

- RDP (`TCP 3389`) is restricted to the administrator's current public IP;
  it will never be open to the entire internet (`0.0.0.0/0`).
- AWS account IDs, access keys, passwords, private keys, and decrypted Windows
  administrator passwords will not be committed.
- Internal traffic is limited to instances that share the lab security group;
  internet-facing services other than restricted RDP are not exposed.
- File permissions are assigned to domain groups rather than individual users,
  and cross-department access is absent by default.
- Resources will be stopped or removed when they are not being used. EC2, EBS,
  and public IPv4 addresses can incur charges even in a small lab.
- Test users and company data will be entirely synthetic.

## Verified results

| Check               | Result                                                                        |
| ------------------- | ----------------------------------------------------------------------------- |
| Windows servers     | Two Windows Server 2022 instances passed AWS health checks                    |
| Domain              | `corp.hassanlab.test` active on `DC01`                                        |
| Member server       | `FILE01` joined with a valid secure channel                                    |
| Directory structure | Four department OUs and four Global Security groups                           |
| User roster         | 20 synthetic users; five per department                                       |
| Automation          | 18 Created / 2 Skipped, then 20 Skipped on rerun                              |
| File services       | Five SMB shares with group-based share and NTFS permissions                   |
| Access testing      | Finance isolation/Public access and IT access to all shares verified          |
| Group Policy        | Account, screen-lock, banner, and group-targeted drive policies verified      |
| Mapped drives       | IT user received only `I:` and `P:`; temporary FILE01 RDP access was removed |
| Troubleshooting     | Three real build incidents and three clearly labeled operational runbooks     |

## Evidence and documentation standard

Each completed phase includes:

1. A short explanation of the concept and the implementation decision.
2. Sanitized screenshots or command verification that does not expose
   credentials, account details, or public IP addresses.
3. Commands or scripts used to configure and verify the result.
4. A brief note about any problem encountered and how it was resolved.

## Inspiration

This project was inspired by John Boehler's Active Directory Home Lab and was
independently rebuilt using two Windows Server instances hosted on AWS EC2. The
architecture, names, scripts, verification, and troubleshooting in this
repository are specific to this implementation.
