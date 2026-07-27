# Phase 8: SMB Shares and NTFS Permissions

## Objective

Configure departmental file shares on `FILE01` using group-based access and
least privilege, then verify the effective permissions with real domain
accounts.

## Folder and share layout

```text
C:\CompanyData
├── IT          -> \\FILE01\IT
├── Finance     -> \\FILE01\Finance
├── Support     -> \\FILE01\Support
├── Operations  -> \\FILE01\Operations
└── Public      -> \\FILE01\Public
```

All shares use access-based enumeration.

## Share permissions versus NTFS permissions

Share permissions apply only when a folder is accessed through a UNC path.
NTFS permissions apply both locally and across the network. Effective network
access is the most restrictive combination of the two.

For example:

```text
Finance share: Change
Finance NTFS:  Modify
Effective:     Modify
```

## Permission model

| Folder | Department access | IT access | Other departments |
| --- | --- | --- | --- |
| IT | `GG_IT_Users`: Full | Full | None |
| Finance | `GG_Finance_Users`: Modify | Full | None |
| Support | `GG_Support_Users`: Modify | Full | None |
| Operations | `GG_Operations_Users`: Modify | Full | None |
| Public | `Domain Users`: Modify | Full | Modify |

SYSTEM and the built-in Administrators group retain Full control on every
folder. Inherited permissions were removed, and explicit entries apply to the
folder, child folders, and files.

`Domain Users` was used for Public instead of Everyone so access is limited to
authenticated domain employees rather than anonymous or unrelated local
identities.

## Example NTFS configuration

The Finance folder established the pattern:

```powershell
$FinancePath = "C:\CompanyData\Finance"

icacls $FinancePath /inheritance:r

icacls $FinancePath /grant:r `
    "NT AUTHORITY\SYSTEM:(OI)(CI)F" `
    "BUILTIN\Administrators:(OI)(CI)F" `
    "HASSANLAB\GG_IT_Users:(OI)(CI)F" `
    "HASSANLAB\GG_Finance_Users:(OI)(CI)M"
```

`(OI)` applies permissions to files, `(CI)` applies them to child folders, `F`
means Full control, and `M` means Modify.

The matching SMB share was created with:

```powershell
New-SmbShare `
    -Name "Finance" `
    -Path $FinancePath `
    -FullAccess "BUILTIN\Administrators","HASSANLAB\GG_IT_Users" `
    -ChangeAccess "HASSANLAB\GG_Finance_Users" `
    -FolderEnumerationMode AccessBased
```

The same verified pattern was applied to the other four folders.

## Functional testing

### Finance user

`eclarke`, a Finance group member, was tested through SMB:

- Creating a file in `\\FILE01\Finance` succeeded.
- Accessing `\\FILE01\Support` was denied.
- Creating a file in `\\FILE01\Public` succeeded.

### IT user

`jbrooks`, an IT group member, successfully created and removed test files in
all five shares:

```text
PASS: IT can modify IT
PASS: IT can modify Finance
PASS: IT can modify Support
PASS: IT can modify Operations
PASS: IT can modify Public
```

These tests validated the combined share and NTFS permissions rather than only
inspecting configuration screens.

## Security considerations

- Permissions are assigned to groups, not individual users.
- Cross-department access is absent by default.
- IT has administrative access to every share.
- Public access still requires an authenticated domain identity.
- SMB is available only inside the shared lab security group and is not exposed
  directly to the internet.

## Interview explanation

> I created department shares on the domain member server and configured both
> share and NTFS permissions. Department groups receive Modify access only to
> their own folders, IT receives Full control across all folders, and Domain
> Users can modify Public. I tested effective access using Finance and IT
> accounts, including a successful cross-department denial.
