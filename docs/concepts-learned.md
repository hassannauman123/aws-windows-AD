# Concepts Learned

## AWS versus Windows

AWS provides the virtual building: computers, private addresses, routing,
firewall rules, and internet access. Windows Active Directory provides the
company organization inside that building: identities, computers, groups, and
rules.

```text
AWS network
├── DC01: Windows identity and DNS authority
└── FILE01: Windows domain member and SMB file server
```

The Mac uses its current internet connection to reach AWS by RDP. The Windows
servers themselves use the AWS VPC network, not the Mac's Wi-Fi.

## Domain controller

A domain controller is the server that other domain computers trust to verify
central identities and provide domain rules.

```text
User signs in to FILE01
        -> FILE01 asks DC01 whether the domain identity is valid
        -> DC01 answers
        -> FILE01 allows or rejects the sign-in
```

Active Directory is the organized identity information. `DC01` is the computer
that stores and serves it. `corp.hassanlab.test` is the domain governed by it.

## DNS

DNS is a name-to-address directory. Active Directory uses special private DNS
records so member computers can find the domain controller and its services.

```text
Question about corp.hassanlab.test -> DC01 answers
Question about a public website    -> DC01 can forward it to AWS DNS
```

`FILE01` asks `DC01` first because the AWS resolver does not own this lab's
private Active Directory records.

## Local and domain identities

The prefix tells Windows where an account is stored:

```text
FILE01\Administrator    -> local to FILE01
HASSANLAB\Administrator -> central domain account verified by DC01
```

The same domain identity can sign in to multiple domain computers. That is the
point of central identity management.

## DSRM password

The Directory Services Restore Mode password is a separate emergency recovery
credential for the domain controller. It is not an AWS password, a normal domain
password, or a member-server password.

## OUs versus security groups

An Organizational Unit determines where objects live and where Group Policy can
apply. A security group determines which identities receive access to a
resource.

```text
OU=Finance             -> organizes Finance users
GG_Finance_Users       -> grants Finance resource access
```

Placing a user in an OU does not automatically give that user file access.

## Group-based authorization

Permissions were assigned to department groups instead of individual users.
When an employee changes departments, changing group membership is safer and
easier to audit than editing every folder permission separately.

## Share and NTFS permissions

Share permissions apply across the network. NTFS permissions apply both locally
and across the network. A network user receives the most restrictive effective
combination.

```text
Share permission: Change
NTFS permission:  Modify
Effective access: Modify
```

## Idempotent automation

An idempotent script can be rerun without producing unwanted duplicates. The
user-creation script created 18 missing users, skipped two existing users, and
then skipped all 20 on a second run.

Independent verification mattered: a faulty preview once displayed 20 existing
users even though only two existed. Counting the actual directory objects
exposed the problem, and the lookup logic was corrected before any changes were
made.

## Group Policy scope and targeting

A GPO defines centrally managed settings, but its link determines which site,
domain, or OU receives those settings.

```text
Departments OU -> user screen lock and mapped drives
Servers OU     -> FILE01 login banner
Domain root    -> password and account-lockout policy
```

OU scope and security-group targeting solve different problems. The
`Departments` link places all departmental users in scope, while mapped-drive
item-level targeting chooses the correct department drive based on group
membership.

Group Policy configuration should be checked at several layers:

```text
setting -> GPO link -> inheritance -> client refresh -> effective result
```

`Get-GPRegistryValue` and `Get-GPInheritance` verified configuration and scope.
`gpupdate` and `gpresult` verified effective policy on `FILE01`. A real
`jbrooks` session confirmed that an IT user received only the IT and Public
mapped drives.

## Structured troubleshooting

The most useful troubleshooting pattern in this lab was to compare the intended
state, the configured state, and an independent observation:

```text
expected design
    -> inspect the relevant layer
    -> identify the first mismatch
    -> make the smallest correction
    -> verify through a separate check
```

That pattern caught an incorrect EC2 foundation, a malformed security-group
rule, and misleading PowerShell preview output before each problem could be
carried further into the build.

Support runbooks follow the same approach. A missing mapped drive is not only a
"drive problem"; it can involve the user OU, group membership, GPO targeting,
DNS, SMB connectivity, share permissions, or NTFS permissions. Checking the
dependency chain in order is faster and safer than granting direct access or
recreating resources without identifying the cause.
