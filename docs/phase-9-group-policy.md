# Phase 9: Group Policy

## Objective

Use Group Policy to apply centralized password, lockout, session-security,
server-banner, and mapped-drive settings. Keep each policy scoped to the
smallest appropriate Active Directory container and verify both configuration
and effective behavior.

## Policy design

| GPO | Link and scope | Purpose |
| --- | --- | --- |
| `Default Domain Policy` | Domain root | Domain password and account-lockout policy |
| `HassanLab - User Security Baseline` | `Departments` OU | Screen locking for departmental users |
| `HassanLab - Server Security Baseline` | `Servers` OU | Authorized-use banner for member servers |
| `HassanLab - Mapped Drives` | `Departments` OU | Group-targeted departmental and Public drives |

The custom GPO links are enabled but not enforced. The user policies linked to
`Departments` are inherited by the IT, Finance, Support, and Operations child
OUs. The server policy applies to `FILE01`, which resides in the `Servers` OU;
it does not apply to `DC01`.

## Domain account policy

The existing `Default Domain Policy` was backed up to a local administrative
folder before it was changed. Account policy remained in this domain-root GPO
instead of being mixed into the custom user or server policies.

The verified effective domain policy is:

| Setting | Value |
| --- | ---: |
| Minimum password length | 12 characters |
| Password complexity | Enabled |
| Reversible encryption | Disabled |
| Password history | 24 passwords |
| Minimum password age | 1 day |
| Maximum password age | 42 days |
| Account-lockout threshold | 5 failed attempts |
| Account-lockout duration | 15 minutes |
| Lockout observation window | 15 minutes |

Verification used:

```powershell
Get-ADDefaultDomainPasswordPolicy |
    Select-Object `
        MinPasswordLength,
        ComplexityEnabled,
        ReversibleEncryptionEnabled,
        PasswordHistoryCount,
        MinPasswordAge,
        MaxPasswordAge,
        LockoutThreshold,
        LockoutDuration,
        LockoutObservationWindow
```

## User security baseline

The user baseline configures:

| User policy | Value |
| --- | --- |
| Enable screen saver | Enabled |
| Password protect the screen saver | Enabled |
| Screen saver timeout | 900 seconds |
| Force specific screen saver | `scrnsave.scr` |

The GPO registry values and the direct link on `Departments` were inspected.
Inheritance was also verified from the IT child OU:

```text
HassanLab - User Security Baseline    Enabled=True    Enforced=False
```

The 900-second configuration represents a 15-minute inactivity period. The GPO
configuration and scope were verified; the documentation does not claim that a
15-minute timed wait was performed.

## Server security baseline

The member-server GPO presents an authorized-use notice at sign-in:

```text
HassanLab - Authorized Access Only
```

The message states that the system is restricted to authorized lab users and
that unauthorized access is prohibited. After a computer-policy refresh on
`FILE01`, the corresponding `LegalNoticeCaption` and `LegalNoticeText` values
were present and `gpresult` listed the server baseline as applied.

The visible behavior was then verified by signing out and reconnecting to
`FILE01`: the banner appeared and the authorized administrator could continue
to the desktop.

## Departmental mapped drives

Group Policy Preferences maps fixed drive letters:

| Department or use | UNC path | Drive | Item-level target |
| --- | --- | ---: | --- |
| IT | `\\FILE01\IT` | `I:` | `GG_IT_Users` |
| Finance | `\\FILE01\Finance` | `F:` | `GG_Finance_Users` |
| Support | `\\FILE01\Support` | `S:` | `GG_Support_Users` |
| Operations | `\\FILE01\Operations` | `O:` | `GG_Operations_Users` |
| Public | `\\FILE01\Public` | `P:` | All users in the linked `Departments` OU |

Each map uses a fixed letter rather than the first available letter. Department
maps use security-group item-level targeting, while the Public map relies on
the GPO's OU scope.

For functional verification, `jbrooks` was temporarily permitted to sign in to
`FILE01`. As an IT-group member he received only:

```text
I:  \\FILE01\IT
P:  \\FILE01\Public
```

His temporary Remote Desktop permission on `FILE01` was removed immediately
after the test. Regular employees would not normally receive interactive Remote
Desktop access to a production file server.

## Verification commands

Commands used during policy verification included:

```powershell
gpupdate /force
gpresult /r
Get-GPRegistryValue
Get-GPInheritance
Get-ADDefaultDomainPasswordPolicy
```

The checks covered stored GPO settings, OU links and inheritance, effective
computer policy on `FILE01`, the visible login banner, and one real
group-targeted mapped-drive session.

## Interview explanation

> I separated domain account policy, user security settings, member-server
> settings, and drive mappings into appropriately scoped GPOs. Department users
> inherit screen-lock and drive-map settings from their parent OU, drive maps
> use security-group item-level targeting, and FILE01 receives a server login
> banner from its own computer GPO. I verified the policy values, links,
> inheritance, effective server policy, visible banner, and an IT user's actual
> mapped drives.
