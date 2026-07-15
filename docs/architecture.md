# Architecture

## Design summary

This lab uses a Mac as an administrative endpoint and two Windows Server EC2
instances inside a dedicated AWS VPC. The Mac is not joined to the Windows
domain. It connects to the servers by Remote Desktop only while the domain and
its services remain on the Windows instances.

## Network layout

| Resource | Planned configuration |
| --- | --- |
| AWS Region | Canada Central (`ca-central-1`) |
| VPC CIDR | `10.20.0.0/16` |
| Public subnet CIDR | `10.20.1.0/24` |
| Internet access | Internet gateway and subnet route to `0.0.0.0/0` |
| `DC01` private IPv4 | `10.20.1.10` |
| `FILE01` private IPv4 | `10.20.1.20` |
| Administrative access | RDP from the administrator's current public IPv4 only |

The public subnet is intentionally simple for an interview lab. In a production
design, the Windows servers would normally be placed in private subnets and
reached through a VPN, AWS Systems Manager, or a hardened administrative host.

## Server roles

### DC01

`DC01` will host:

- Active Directory Domain Services
- The `corp.hassanlab.test` forest and domain
- AD-integrated DNS
- Organizational Units, security groups, users, and Group Policy Objects

### FILE01

`FILE01` will:

- Use `10.20.1.10` as its DNS server
- Join `corp.hassanlab.test`
- Host departmental SMB shares
- Enforce group-based share and NTFS permissions
- Receive computer and user policy from the domain

## Name resolution and authentication flow

Active Directory depends on DNS records that advertise domain controllers and
their services. `FILE01` must query `DC01` for DNS so it can locate the domain
controller, join the domain, authenticate domain users, and apply Group Policy.
Using the default VPC resolver on `FILE01` would prevent reliable AD discovery.

## Planned security-group boundaries

The lab will use separate rules for administrative and internal traffic:

- Allow inbound RDP to each server only from one administrator public IP (`/32`).
- Allow required domain traffic from the member-server security group to the
  domain-controller security group.
- Do not expose DNS, SMB, LDAP, Kerberos, or RPC directly to the internet.
- Permit outbound access only as needed for Windows activation, updates, and
  package retrieval during the lab.

The exact rules and verification evidence will be documented during Phase 2.

## Production improvements

A production version would add multiple Availability Zones, at least two domain
controllers, private subnets, managed administrative access, centralized logs,
backups, patch management, monitoring, and stronger egress controls. This lab is
deliberately smaller so each component can be built, tested, and explained.
