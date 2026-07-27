# Phase 6: Directory Structure and Department Groups

## Objective

Create a clear Active Directory structure for a fictional company with four
departments, then separate policy organization from resource authorization.

## OU structure

```text
corp.hassanlab.test
└── OU=HassanLab
    ├── OU=Departments
    │   ├── OU=IT
    │   ├── OU=Finance
    │   ├── OU=Support
    │   └── OU=Operations
    ├── OU=Groups
    └── OU=Servers
```

All custom OUs are protected from accidental deletion. `FILE01` was moved from
the built-in Computers container to `OU=Servers,OU=HassanLab`. `DC01` remains in
the built-in Domain Controllers OU.

## OU versus security group

An OU organizes directory objects and provides a scope for Group Policy. It does
not grant file access. A security group collects identities so permissions can
be assigned once to the group instead of separately to every employee.

| Object | Main purpose |
| --- | --- |
| Organizational Unit | Organization and Group Policy targeting |
| Security group | Authorization to files, shares, and other resources |

## Department security groups

The `GG` prefix identifies each group as a global group:

| Department | Global security group |
| --- | --- |
| IT | `GG_IT_Users` |
| Finance | `GG_Finance_Users` |
| Support | `GG_Support_Users` |
| Operations | `GG_Operations_Users` |

Each group uses Global scope and Security type. Global groups are appropriate
for collecting users from this domain; Security groups can be placed in access
control lists.

## Manual users

Two users were created manually before automation:

| Name | Username | Department | Group |
| --- | --- | --- | --- |
| Jordan Brooks | `jbrooks` | IT | `GG_IT_Users` |
| Emma Clarke | `eclarke` | Finance | `GG_Finance_Users` |

The username convention is first initial plus last name. Both accounts were
enabled, placed in the correct department OU, assigned a Department attribute,
and added to the matching global security group.

## Verification

PowerShell verification confirmed:

- The custom OU hierarchy exists.
- `FILE01` is in the Servers OU.
- All four groups are Global Security groups.
- Jordan and Emma are enabled and have the expected department and membership.

## Interview explanation

> I organized the lab using department OUs for policy targeting and separate
> global security groups for resource access. OUs and groups are not
> interchangeable: an OU controls organization and policy scope, while a
> security group is used for authorization.
