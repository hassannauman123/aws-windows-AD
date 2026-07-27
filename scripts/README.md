# User Provisioning Scripts

## Files

- `users.csv` contains the complete 20-user synthetic roster.
- `create-users.ps1` validates the roster and provisions missing users.
- `create-users-results.csv` is generated at runtime and intentionally ignored
  by Git.

## Prerequisites

Run the script from `DC01` after creating:

- `OU=HassanLab`
- The Departments OU and its IT, Finance, Support, and Operations child OUs
- `GG_IT_Users`
- `GG_Finance_Users`
- `GG_Support_Users`
- `GG_Operations_Users`

The Active Directory PowerShell module must be installed.

## Usage

Place the script and CSV in the same directory, then run from an elevated
PowerShell session:

```powershell
Set-ExecutionPolicy `
    -Scope Process `
    -ExecutionPolicy Bypass `
    -Force

.\create-users.ps1
```

To use a CSV in another location:

```powershell
.\create-users.ps1 -CsvPath "C:\LabFiles\users.csv"
```

The script prompts for a temporary password only when it finds an account that
must be created. Passwords are never read from or written to repository files.

## Expected behavior

With the two manual accounts already present, the first run should report:

```text
Created    18
Skipped     2
```

A second run should report:

```text
Skipped    20
```

Review the generated result log for any `Failed` or `Updated` status.
