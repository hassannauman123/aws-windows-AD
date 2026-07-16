# Phase 2: AWS Network

## Objective

Build the AWS network and access controls required for two Windows Server EC2
instances without launching the instances yet. The result must support Remote
Desktop administration from one trusted public IP and private communication
between `DC01` and `FILE01`.

## Implemented resources

| Resource | Configuration | Verification |
| --- | --- | --- |
| Region | Canada Central (`ca-central-1`) | AWS CLI and console |
| VPC | `hassanlab-vpc`, `10.20.0.0/16` | Available |
| VPC DNS | Resolution and hostnames enabled | Both attributes returned `True` |
| Public subnet | `hassanlab-public-subnet`, `10.20.1.0/24` | Available in `ca-central-1a` |
| Public IPv4 assignment | Enabled on the subnet | `MapPublicIpOnLaunch` returned `true` |
| Internet gateway | `hassanlab-igw` | Attached to the lab VPC |
| Route table | `hassanlab-public-rt` | Associated with the public subnet |
| Local route | `10.20.0.0/16` to `local` | Active |
| Default route | `0.0.0.0/0` to the internet gateway | Active |
| Security group | `hassanlab-windows-sg` | Two inbound and one outbound rule verified |
| Key pair | `hassanlab-windows-key` | RSA key-pair record exists |

AWS resource IDs, the administrator public IP, account identifiers, and private
key material are intentionally excluded from this repository.

## How the network works

The VPC defines the lab's private address space. The `/16` range leaves room for
additional subnets, while the `/24` public subnet provides the addresses needed
for this two-server lab. AWS reserves five addresses in every subnet, leaving
251 usable addresses in this one.

The route table contains two important routes:

```text
10.20.0.0/16  -> local             # traffic inside the VPC
0.0.0.0/0     -> internet gateway  # traffic outside the VPC
```

The default route makes the associated subnet public. An EC2 instance is not
reachable solely because it is in this subnet: it must also receive a public IP
and have a security-group rule that permits the requested traffic.

## Security-group rules

### Inbound

| Purpose | Protocol and port | Source |
| --- | --- | --- |
| Remote Desktop administration | TCP `3389` | Administrator public IPv4 `/32` |
| Communication between lab servers | All | `hassanlab-windows-sg` itself |

The RDP rule permits one current public address rather than the entire internet.
The self-referencing rule applies only when both the source and destination
instances use the lab security group. It does not expose internal Windows or
Active Directory services publicly.

### Outbound

The default outbound rule is retained during the lab so Windows can activate,
download updates, and retrieve required packages. This is convenient for a
learning environment but is broader than a production egress policy.

## Sanitized verification

Read-only AWS CLI checks were run after configuration. Sensitive values were
reduced to counts or Boolean results before being displayed.

```text
VPC CIDR/state: 10.20.0.0/16 | available
DNS resolution enabled: True
DNS hostnames enabled: True
Subnet CIDR/AZ/public-IP/state: 10.20.1.0/24 | ca-central-1a | true | available
Attached named internet gateways: 1
Active default routes: 1
Active local routes: 1
Explicit subnet associations: 1
Secure RDP /32 rules: 1
Self-referencing all-traffic rules: 1
Key pair type: rsa
```

These checks confirmed the deployed state without displaying the account ID,
public IP, security-group IDs, VPC IDs, subnet IDs, or private key.

## Problems encountered and corrections

### VPC name did not match the design

The initial VPC Name tag was `hassan-vpc`, while the documented name was
`hassanlab-vpc`. The tag was corrected without deleting or recreating the VPC.
This reinforced the difference between a resource's AWS-generated ID and its
editable Name tag.

### DNS hostnames remained disabled

DNS resolution was enabled, but a read-only verification showed that DNS
hostnames were still disabled. The VPC setting was enabled and verified again.
This matters because reliable name resolution is central to the later Active
Directory configuration.

### Incorrect internal security-group rule

The first internal rule was accidentally created as Custom TCP port `0` instead
of All traffic. Reviewing the effective rule exposed the error. It was removed
and replaced by a self-referencing All traffic rule, then verified through the
AWS API.

### Screenshots exposed identifiers

Early screenshots contained an AWS account ID or the administrator public IP.
They were rejected as repository evidence. Future screenshots will be tightly
cropped or redacted before being committed.

## Security and cost notes

- RDP is never allowed from `0.0.0.0/0`.
- The current `/32` rule must be updated if the administrator public IP changes.
- The RSA private key is stored outside the Git repository with restrictive file
  permissions and cannot be downloaded from AWS again.
- Public IPv4 addresses, EC2 instances, and attached storage can incur charges.
- The public-subnet design is acceptable for this temporary lab, but private
  subnets with VPN or managed administrative access would be preferred in
  production.

## Interview explanation

> I created a custom VPC and a `/24` subnet in AWS Canada Central, attached an
> internet gateway, and associated a route table with local and default routes.
> I restricted RDP to my current public IP using a `/32` rule and used a
> self-referencing security-group rule for private communication between the two
> Windows servers. I then verified every component with read-only AWS CLI checks
> before launching EC2 instances.

## Evidence still to capture

Before the final project review, add sanitized console screenshots showing:

1. The VPC name, CIDR, state, and both enabled DNS attributes.
2. The subnet name, CIDR, Availability Zone, and public IPv4 assignment.
3. The route table's active local and default routes and subnet association.
4. The security-group rule types with the account ID and RDP source redacted.

Do not include the AWS account menu, Owner fields, full ARNs, public IP, decrypted
Windows passwords, or private key material.
