# Architecture

## Design summary

This lab uses a Mac as an administrative endpoint and two Windows Server EC2
instances inside a dedicated AWS VPC. The Mac is not joined to the Windows
domain. It connects to the servers by Remote Desktop only while the domain and
its services remain on the Windows instances.

## Network layout

| Resource | Configuration |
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

`DC01` currently hosts:

- Active Directory Domain Services
- The `corp.hassanlab.test` forest and domain
- AD-integrated DNS
- The `HassanLab` OU hierarchy
- Four departmental Global Security groups
- Twenty synthetic departmental users
- Domain account policy and the custom Group Policy Objects

### FILE01

`FILE01` currently:

- Uses `10.20.1.10` as its DNS server
- Is joined to `corp.hassanlab.test`
- Hosts departmental SMB shares
- Enforces group-based share and NTFS permissions
- Provides IT, Finance, Support, Operations, and Public shares
- Receives the member-server security baseline from the domain
- Presents the verified authorized-use banner at sign-in

## Name resolution and authentication flow

Active Directory depends on DNS records that advertise domain controllers and
their services. `FILE01` queries `DC01` for DNS so it can locate the domain
controller, authenticate domain users, and later apply Group Policy. `DC01` can
forward public-name questions to the AWS-provided VPC resolver. `FILE01` must not
bypass `DC01` for DNS because the AWS resolver does not hold this lab's private
Active Directory service records.

## Directory and access layout

```text
corp.hassanlab.test
└── HassanLab
    ├── Departments
    │   ├── IT          -> GG_IT_Users
    │   ├── Finance     -> GG_Finance_Users
    │   ├── Support     -> GG_Support_Users
    │   └── Operations  -> GG_Operations_Users
    ├── Groups
    └── Servers
        └── FILE01
```

Department OUs provide organization and Group Policy scope. Global
Security groups grant access to SMB resources. `GG_IT_Users` has Full control
across the five shares, department groups receive Modify on their own shares,
and authenticated Domain Users receive Modify on Public.

## Group Policy scope

```text
corp.hassanlab.test
├── Default Domain Policy
│   └── Password and account-lockout policy
└── OU=HassanLab
    ├── OU=Departments
    │   ├── User Security Baseline
    │   └── Mapped Drives
    └── OU=Servers
        └── Server Security Baseline
```

The user GPOs are inherited by the four department child OUs. Drive-map
preferences use department security groups for item-level targeting. The server
baseline applies to `FILE01` because its computer object resides in the
`Servers` OU, while `DC01` remains in the built-in Domain Controllers OU.

## Security-group boundaries

Both Windows servers use `hassanlab-windows-sg`, with separate rules for
administrative and internal traffic:

- Inbound RDP is allowed only from one administrator public IP (`/32`).
- A self-referencing rule allows communication only between instances that use
  this same security group. This supports DNS, Kerberos, LDAP, SMB, RPC, and
  other domain traffic without exposing those services to the internet.
- Do not expose DNS, SMB, LDAP, Kerberos, or RPC directly to the internet.
- The default outbound rule is retained for Windows activation, updates, and
  package retrieval during the lab.

The shared internal rule is a deliberate lab simplification. A production design
would normally use separate security groups and narrower service-level rules.
The implementation and verification record is in
[Phase 2: AWS Network](phase-2-network.md).

## Production improvements

A production version would add multiple Availability Zones, at least two domain
controllers, private subnets, managed administrative access, centralized logs,
backups, patch management, monitoring, and stronger egress controls. This lab is
deliberately smaller so each component can be built, tested, and explained.
