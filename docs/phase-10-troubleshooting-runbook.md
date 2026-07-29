# Phase 10: Troubleshooting and Operational Runbook

## Scope and evidence standard

This phase replaces artificial break-and-fix demonstrations with two honest
forms of documentation:

1. Three incidents that actually occurred while building the lab.
2. Three operational runbooks for plausible support requests.

The runbooks describe what to check and the expected result after a correction.
They are not presented as incidents that were deliberately created or tests
that were performed.

## Actual incident 1: Incorrect initial DC01 instance

### Symptom

The first instance intended for `DC01` was launched with Windows Server 2019 and
an automatically assigned private address instead of the planned Windows Server
2022 image and `10.20.1.10` private address.

### Investigation

The instance configuration was compared with the build plan before Active
Directory was installed. The Windows version and private IPv4 address did not
match the documented server specification.

### Root cause

The wrong Windows AMI was selected and the planned private address was not
assigned correctly during the EC2 launch workflow.

### Correction

Because the server had not yet been configured as a domain controller, it was
safer and cleaner to terminate it rather than repair an incorrect foundation.
A replacement instance was launched using Windows Server 2022 with private IPv4
address `10.20.1.10`.

### Verification

The replacement passed both EC2 health checks, reported the intended Windows
Server version, and showed `10.20.1.10` in Windows network configuration before
AD DS installation began.

### Lesson learned

Validate immutable or foundational settings immediately after provisioning.
Recreating an unconfigured server is lower risk than carrying an incorrect OS
or network identity into a domain-controller deployment.

## Actual incident 2: Incorrect internal security-group rule

### Symptom

The intended server-to-server rule appeared as `Custom TCP`, port `0`, with the
lab security group as its source. That rule did not represent the intended
internal communication policy.

### Investigation

The inbound-rule table was reviewed by type, protocol, port range, and source.
The source correctly referenced the security group itself, but the protocol and
port fields showed that only TCP port 0 had been selected.

### Root cause

The AWS rule-type selector was left on `Custom TCP` instead of `All traffic`
when the self-referencing rule was created.

### Correction

The invalid rule was replaced with an `All traffic` inbound rule whose source
was the same `hassanlab-windows-sg` security group. Restricted RDP from the
administrator's single `/32` address remained a separate rule.

### Verification

The final inbound-rule view showed:

```text
RDP          TCP 3389    administrator /32
All traffic  All         hassanlab-windows-sg
```

Subsequent private communication supported DNS, the domain join, Kerberos,
LDAP, SMB, and Group Policy between `DC01` and `FILE01`.

### Lesson learned

Review firewall rules as a complete tuple: direction, protocol, port, source,
and purpose. A correct-looking source does not compensate for an incorrect
protocol or port.

## Actual incident 3: False AD user-import preview

### Symptom

A read-only preview reported all 20 CSV users as already existing even though
only the two manually created accounts were present.

### Investigation

The preview output was compared with an independent directory count:

```powershell
$DepartmentsOU = "OU=Departments,OU=HassanLab,$((Get-ADDomain).DistinguishedName)"

Get-ADUser -Filter * -SearchBase $DepartmentsOU
```

Only `jbrooks` and `eclarke` were returned. The script's result CSV also did not
exist because the creation script had not yet run. The mismatch isolated the
problem to preview lookup logic rather than Active Directory state.

### Root cause

The preview used `Get-ADUser -Identity` with suppressed lookup errors. When a
lookup failed, a variable from a previous successful iteration could survive,
causing later missing usernames to be classified using stale data.

### Correction

The identity lookup was replaced with:

```powershell
$ExistingUser = Get-ADUser `
    -LDAPFilter "(sAMAccountName=$SamAccountName)" `
    -Properties MemberOf
```

An LDAP filter returns no object for an absent username, which made the
existence check predictable.

### Verification

The corrected preview reported:

```text
Existing     2
Create      18
```

The first real execution then reported 18 Created and 2 Skipped. Independent
checks confirmed 20 users total, five correctly placed users and five group
members per department. A second execution reported 20 Skipped and created no
duplicates.

### Lesson learned

Do not treat formatted preview output as proof of system state. Initialize or
replace per-iteration variables safely, prefer lookup methods with predictable
not-found behavior, and verify automation with an independent query before
making changes.

---

## Operational runbooks

> **Runbook status:** The following scenarios were not deliberately induced.
> The investigation steps and outcomes are procedures to follow if these support
> requests occur.

## Runbook 1: Departmental mapped drive is missing

### Reported symptom

A departmental user reports that their department drive is absent, while the
Public drive may still be available.

### Investigation

Work from broad policy scope toward the specific resource:

1. **GPO link:** Confirm `HassanLab - Mapped Drives` is linked and enabled on
   the `Departments` OU.
2. **User location:** Confirm the user object is inside the correct department
   child OU.
3. **Group membership:** Confirm the user belongs to the matching
   `GG_<Department>_Users` group.
4. **Item-level targeting:** Confirm the drive preference targets that same
   security group and uses the correct fixed drive letter.
5. **Applied policy:** Run `gpresult /r` in the affected user's session and
   confirm the mapped-drive GPO is listed.
6. **Policy refresh:** Run `gpupdate /target:user /force`. Start a fresh sign-in
   session after a group-membership correction because the old logon token can
   retain previous group membership.
7. **DNS:** Confirm `FILE01` resolves through the domain DNS server.
8. **SMB path:** Test the UNC path directly, such as `\\FILE01\Finance`.
9. **Permissions:** Inspect both `Get-SmbShareAccess` and NTFS permissions with
   `icacls`; effective network access is the most restrictive combination.

Useful commands:

```powershell
Get-ADUser jbrooks -Properties MemberOf
Get-ADPrincipalGroupMembership jbrooks
gpresult /r
gpupdate /target:user /force
Resolve-DnsName FILE01
Test-NetConnection FILE01 -Port 445
Get-SmbShareAccess -Name IT
icacls C:\CompanyData\IT
```

### Likely root cause

Common causes include a missing department-group membership, incorrect
item-level targeting, a disabled or incorrectly linked GPO, stale user logon
credentials, DNS failure, an incorrect UNC path, or restrictive share/NTFS
permissions.

### Correction

Correct only the failed layer. For example, restore the intended group
membership rather than granting permissions directly to the individual user.
Then start a fresh user session and refresh policy.

### Expected verification

The correct drive appears with `net use`, the UNC path opens, and the user can
perform only the actions allowed by their department's share and NTFS
permissions.

### Lesson

A mapped drive depends on identity, policy scope, targeting, name resolution,
SMB availability, and authorization. Troubleshoot the chain in that order
instead of repeatedly remapping the drive by hand.

## Runbook 2: Domain account is locked

### Reported symptom

A user receives an account-lockout message and cannot authenticate with their
domain credentials.

### Investigation

Confirm identity and lockout state from `DC01`:

```powershell
Get-ADUser jbrooks `
    -Properties LockedOut,Enabled,LastBadPasswordAttempt,BadPwdCount |
    Select-Object `
        SamAccountName,
        Enabled,
        LockedOut,
        BadPwdCount,
        LastBadPasswordAttempt
```

Confirm that the account is enabled and distinguish a lockout from an expired
password, disabled account, DNS problem, or disconnected domain controller.
Ask whether an old password is stored in another RDP profile, service, mobile
device, or mapped-drive credential before unlocking repeatedly.

### Likely root cause

The domain policy locks an account after five failed attempts. The failures may
come from typing the wrong password or from a saved credential that continues
to retry.

### Correction

Remove or update the stale credential first when one is identified, then unlock
the account:

```powershell
Unlock-ADAccount -Identity jbrooks
```

Reset the password only if required by the support case and the organization's
identity-verification procedure.

### Expected verification

```powershell
Get-ADUser jbrooks -Properties LockedOut |
    Select-Object SamAccountName,LockedOut
```

The expected value is `LockedOut: False`, followed by a successful user sign-in
with the correct credential and no immediate relock.

### Lesson

Unlocking treats the symptom. Finding the source of repeated bad credentials
prevents the account from locking again.

## Runbook 3: Access denied to a departmental share

### Reported symptom

A user can authenticate to the domain but receives Access Denied when opening
their department's UNC path.

### Investigation

Check:

1. The user's department-group membership.
2. The exact UNC path and DNS resolution for `FILE01`.
3. TCP port 445 reachability.
4. SMB share permissions.
5. NTFS permissions and inheritance.
6. Whether the user is intentionally being denied cross-department access.

Example commands:

```powershell
Get-ADPrincipalGroupMembership eclarke |
    Select-Object Name

Resolve-DnsName FILE01
Test-NetConnection FILE01 -Port 445

Get-SmbShareAccess -Name Finance
icacls C:\CompanyData\Finance
```

### Likely root cause

Typical causes are missing group membership, an incorrect share path, missing
share-level Change access, missing NTFS Modify access, or unexpected inherited
permissions. A denial to another department may instead be the intended
least-privilege result.

### Correction

Restore the documented group-based access model:

- Department group: Change at the share and Modify in NTFS.
- `GG_IT_Users`: Full control at the share and in NTFS.
- Built-in Administrators: Full control at the share and in NTFS.
- SYSTEM: Full control in NTFS.

Do not grant the individual user direct access as a shortcut.

### Expected verification

Test with the affected identity:

- Creating and deleting a test file in the user's own department succeeds.
- Access to an unrelated department remains denied.
- Public access behaves according to the documented `Domain Users` permission.

### Lesson

Network access is determined by both share and NTFS permissions. Effective
access cannot be diagnosed by inspecting only one layer.

## Interview explanation

> I documented three problems that actually occurred during the build: an
> incorrect initial EC2 server, a malformed internal security-group rule, and a
> stale-variable bug in an AD automation preview. For common support requests I
> wrote operational runbooks rather than claiming I deliberately broke the
> environment. The runbooks use a structured path through identity, policy,
> DNS, connectivity, share permissions, and NTFS permissions.
