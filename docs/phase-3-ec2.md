# Phase 3: Windows Server EC2 Instances

## Objective

Launch two Windows Server 2022 instances with fixed private addresses, encrypted
storage, controlled RDP access, and enough resources for a small learning lab.

## Implemented servers

| Setting | `DC01` | `FILE01` |
| --- | --- | --- |
| Purpose | Domain controller and DNS | Domain member and SMB file server |
| Operating system | Windows Server 2022 Full Base | Windows Server 2022 Full Base |
| Instance type | `t3.small` | `t3.small` |
| Private IPv4 | `10.20.1.10` | `10.20.1.20` |
| Availability Zone | `ca-central-1a` | `ca-central-1a` |
| Root storage | 30 GiB gp3 | 30 GiB gp3 |
| Encryption | Enabled | Enabled |
| Security group | `hassanlab-windows-sg` | `hassanlab-windows-sg` |
| Key pair | `hassanlab-windows-key` | `hassanlab-windows-key` |
| IMDS | Version 2 required | Version 2 required |
| CPU-credit mode | Standard | Standard |
| Termination protection | Enabled | Enabled |

The instances receive temporary public IPv4 addresses for RDP, while their fixed
private addresses remain stable for communication inside the VPC. Public
addresses, instance IDs, account identifiers, and passwords are intentionally
excluded from this repository.

## Administrative access

A Mac running Windows App connects to both servers through RDP. The Mac is an
administrative endpoint only and is not joined to the Windows domain.

The initial local Administrator passwords were decrypted with the RSA private
key downloaded during Phase 2. The key remains outside the repository with
owner-only file permissions.

## Sanitized AWS verification

Read-only AWS API checks verified both instances without printing sensitive
identifiers:

```text
DC01
state=running
type=t3.small
private_ip=10.20.1.10
ami=Windows Server 2022 English Full Base
volume=30GiB gp3 encrypted=true
security_group_correct=true
key_pair_correct=true
imdsv2_required=true
termination_protection=true

FILE01
state=running
type=t3.small
private_ip=10.20.1.20
ami=Windows Server 2022 English Full Base
volume=30GiB gp3 encrypted=true
security_group_correct=true
key_pair_correct=true
imdsv2_required=true
termination_protection=true
```

The running state above records the verification moment, not a requirement to
leave the lab running when it is not in use.

## Problem encountered and correction

The first `DC01` launch used Windows Server 2019 and an automatically assigned
private address instead of the planned Windows Server 2022 image and
`10.20.1.10`. Verification caught the mismatch before configuration began. The
instance was terminated and relaunched correctly.

This demonstrated why deployed state should be checked against the design before
building dependent services.

## Cost decision

Both servers use `t3.small` to keep the temporary lab economical. Two GiB of RAM
is sufficient for this small environment, although Windows administration can
feel slow. Either instance can be stopped and resized temporarily if necessary.
EBS storage continues to incur charges while instances are stopped.

## Evidence still to capture

Add sanitized screenshots later showing each instance's name, private address,
instance type, Windows version, storage type, and health checks. Redact account
IDs, instance IDs, public addresses, full ARNs, and password information.
