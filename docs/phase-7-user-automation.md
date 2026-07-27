# Phase 7: PowerShell User Automation

## Objective

Create a complete 20-user fictional company roster while keeping the operation
repeatable, auditable, and safe to rerun.

## Inputs

[`users.csv`](../scripts/users.csv) contains synthetic identities only:

| Department | Users |
| --- | ---: |
| IT | 5 |
| Finance | 5 |
| Support | 5 |
| Operations | 5 |
| **Total** | **20** |

The CSV stores names, usernames, and departments. It does not contain passwords.
The script securely prompts for a temporary password only when at least one new
account must be created.

## Script behavior

[`create-users.ps1`](../scripts/create-users.ps1):

1. Imports the Active Directory module.
2. Confirms the CSV, OUs, and department groups exist.
3. Rejects duplicate or invalid usernames.
4. Maps each department to its OU and global security group.
5. Looks for an existing `sAMAccountName`.
6. Skips an existing account with correct membership.
7. Repairs missing membership for an existing account.
8. Creates a missing account in the correct OU.
9. Sets the Department attribute and UPN.
10. Adds the account to the matching department group.
11. Requires a password change at first sign-in.
12. Exports a result log without credentials.

The script uses `LDAPFilter` for account lookup. A missing user returns no object
rather than raising an identity-not-found error.

## Verified results

The first successful run produced:

```text
Created    18
Skipped     2
```

The two skipped accounts were the manually created `jbrooks` and `eclarke`
accounts. Post-run checks showed:

```text
Total departmental users: 20
```

Every department contained five users, all five Department attributes were
correct, and every global group contained five members.

The script was run a second time to test idempotency:

```text
Skipped    20
```

No duplicates were created.

## Problem encountered and correction

The first read-only preview used `Get-ADUser -Identity` with suppressed errors.
After the first successful lookup, failed lookups could leave the previous
variable value in place, causing the preview to label missing users as existing.
The actual directory count exposed the false result: only the two manual users
existed.

The lookup was replaced with an LDAP filter that safely returns no object when a
username is absent. A corrected preview then reported 18 Create and 2 Existing
actions before the script was executed.

This is an example of why automation should include independent verification
rather than trusting formatted output alone.

## Security decisions

- Passwords are never stored in the CSV, script, log, or repository.
- The prompt uses `SecureString`.
- New accounts must change the temporary password at first sign-in.
- The result log records status and messages only.
- Synthetic names are used throughout the lab.

## Interview explanation

> I wrote an idempotent PowerShell script that imports a CSV, validates each
> record, derives the correct OU and security group, skips existing accounts,
> creates missing users, and logs the results. I verified 18 creations and two
> skips on the first run, then reran it and confirmed all 20 were safely skipped.
