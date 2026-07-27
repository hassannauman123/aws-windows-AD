# Phase 4: Active Directory and DNS

## Objective

Turn `DC01` from a standalone Windows server into the domain controller for a
new Active Directory forest and domain named `corp.hassanlab.test`.

## What promotion means

Installing AD DS adds the software. Promoting the server gives it authority over
the domain. After promotion, `DC01` stores the domain's identities, computer
accounts, groups, and policies and answers authentication requests from trusted
domain members.

```text
Before: DC01 = independent Windows server
After:  DC01 = identity and policy authority for corp.hassanlab.test
```

## Implemented configuration

| Setting | Value |
| --- | --- |
| Windows computer name | `DC01` |
| Forest root domain | `corp.hassanlab.test` |
| NetBIOS domain name | `HASSANLAB` |
| Installed roles | Active Directory Domain Services and DNS Server |
| DNS role | AD-integrated DNS for the private domain |
| Recovery credential | Separate DSRM password stored securely |

The DSRM password is an emergency recovery credential for Directory Services
Restore Mode. It is not the domain Administrator password and is not used for
ordinary domain sign-ins.

## Main configuration commands

The Windows hostname was set first:

```powershell
Rename-Computer -NewName "DC01" -Restart
```

AD DS, DNS, and their management tools were installed:

```powershell
Install-WindowsFeature -Name AD-Domain-Services,DNS -IncludeManagementTools
```

The forest promotion used a securely prompted DSRM password:

```powershell
$DSRMPassword = Read-Host "Enter a strong DSRM password" -AsSecureString

Install-ADDSForest `
    -DomainName "corp.hassanlab.test" `
    -DomainNetbiosName "HASSANLAB" `
    -InstallDNS `
    -SafeModeAdministratorPassword $DSRMPassword `
    -Force
```

The password is never written in documentation or embedded in a script.

## How AWS and Active Directory fit together

AWS supplies the virtual computers, IP addresses, routing, and internet access.
Windows supplies the domain inside that network. `DC01` answers private domain
DNS questions; an AWS VPC resolver can answer external questions that `DC01`
forwards, such as lookups for public websites.

```text
FILE01 -> DC01 DNS -> private AD answer
                   -> AWS resolver -> public internet answer
```

External DNS forwarding through the AWS-provided resolver was verified with a
successful public-name lookup.

## Functional verification

The promotion and DNS service were verified through PowerShell:

- ADWS, DNS, Kerberos KDC, and Netlogon were Running and Automatic.
- The active adapter used `127.0.0.1` for its DNS client.
- `corp.hassanlab.test` resolved to `10.20.1.10`.
- The LDAP SRV record targeted `dc01.corp.hassanlab.test` on port `389`.
- Internal and external DNS queries both succeeded.
- The AWS-provided resolver at `10.20.0.2` was available for forwarding public
  DNS questions.

Final sanitized screenshots will be added during the evidence pass.

## Interview explanation

> I renamed the server, installed AD DS and DNS, and promoted it as the first
> domain controller in a new forest named `corp.hassanlab.test`. The domain uses
> `HASSANLAB` as its short NetBIOS name. DC01 now centrally authenticates domain
> identities and publishes the DNS records that domain members use to locate
> Active Directory services.
