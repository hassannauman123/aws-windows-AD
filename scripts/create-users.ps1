[CmdletBinding()]
param (
    [string]$CsvPath
)

$ErrorActionPreference = "Stop"

Import-Module ActiveDirectory

if ([string]::IsNullOrWhiteSpace($CsvPath)) {
    $CsvPath = Join-Path $PSScriptRoot "users.csv"
}

if (-not (Test-Path -LiteralPath $CsvPath)) {
    throw "CSV file not found: $CsvPath"
}

$Domain = Get-ADDomain
$DomainDN = $Domain.DistinguishedName
$UpnSuffix = $Domain.DNSRoot
$DepartmentsOU = "OU=Departments,OU=HassanLab,$DomainDN"

$DepartmentConfig = @{
    IT = @{
        OU    = "OU=IT,$DepartmentsOU"
        Group = "GG_IT_Users"
    }
    Finance = @{
        OU    = "OU=Finance,$DepartmentsOU"
        Group = "GG_Finance_Users"
    }
    Support = @{
        OU    = "OU=Support,$DepartmentsOU"
        Group = "GG_Support_Users"
    }
    Operations = @{
        OU    = "OU=Operations,$DepartmentsOU"
        Group = "GG_Operations_Users"
    }
}

$Users = Import-Csv -LiteralPath $CsvPath

if (-not $Users) {
    throw "CSV file contains no user records: $CsvPath"
}

$Duplicates = $Users |
    Group-Object SamAccountName |
    Where-Object Count -gt 1

if ($Duplicates) {
    $DuplicateNames = $Duplicates.Name -join ", "
    throw "Duplicate usernames found in CSV: $DuplicateNames"
}

foreach ($Config in $DepartmentConfig.Values) {
    Get-ADOrganizationalUnit -Identity $Config.OU | Out-Null
    Get-ADGroup -Identity $Config.Group | Out-Null
}

$TemporaryPassword = $null

$Results = foreach ($User in $Users) {
    $FirstName = ([string]$User.FirstName).Trim()
    $LastName = ([string]$User.LastName).Trim()
    $SamAccountName = ([string]$User.SamAccountName).Trim()
    $Department = ([string]$User.Department).Trim()
    $DisplayName = "$FirstName $LastName"

    if (
        [string]::IsNullOrWhiteSpace($FirstName) -or
        [string]::IsNullOrWhiteSpace($LastName) -or
        [string]::IsNullOrWhiteSpace($SamAccountName) -or
        [string]::IsNullOrWhiteSpace($Department)
    ) {
        [PSCustomObject]@{
            SamAccountName = $SamAccountName
            Department     = $Department
            Status         = "Failed"
            Message        = "One or more required fields are empty"
        }

        continue
    }

    if ($SamAccountName -notmatch "^[A-Za-z][A-Za-z0-9._-]{0,19}$") {
        [PSCustomObject]@{
            SamAccountName = $SamAccountName
            Department     = $Department
            Status         = "Failed"
            Message        = "Username format is invalid"
        }

        continue
    }

    if (-not $DepartmentConfig.ContainsKey($Department)) {
        [PSCustomObject]@{
            SamAccountName = $SamAccountName
            Department     = $Department
            Status         = "Failed"
            Message        = "Unknown department"
        }

        continue
    }

    $Config = $DepartmentConfig[$Department]

    try {
        $TargetOU = Get-ADOrganizationalUnit -Identity $Config.OU
        $TargetGroup = Get-ADGroup -Identity $Config.Group

        # LDAPFilter returns no object when a username is absent. This avoids
        # Identity-not-found errors and prevents stale lookup variables.
        $ExistingUser = Get-ADUser `
            -LDAPFilter "(sAMAccountName=$SamAccountName)" `
            -Properties MemberOf

        if ($ExistingUser) {
            if (
                $ExistingUser.MemberOf -notcontains
                $TargetGroup.DistinguishedName
            ) {
                Add-ADGroupMember `
                    -Identity $TargetGroup `
                    -Members $ExistingUser

                $Status = "Updated"
                $Message = "Existing user added to expected group"
            }
            else {
                $Status = "Skipped"
                $Message = "User already exists with expected membership"
            }
        }
        else {
            if (-not $TemporaryPassword) {
                $TemporaryPassword = Read-Host `
                    "Enter the temporary password for new users" `
                    -AsSecureString
            }

            $NewUserParameters = @{
                Name                  = $DisplayName
                DisplayName           = $DisplayName
                GivenName             = $FirstName
                Surname               = $LastName
                SamAccountName        = $SamAccountName
                UserPrincipalName     = "$SamAccountName@$UpnSuffix"
                Department            = $Department
                Path                  = $TargetOU.DistinguishedName
                AccountPassword       = $TemporaryPassword
                Enabled               = $true
                ChangePasswordAtLogon = $true
                PassThru              = $true
            }

            $NewUser = New-ADUser @NewUserParameters

            Add-ADGroupMember `
                -Identity $TargetGroup `
                -Members $NewUser

            $Status = "Created"
            $Message = "User created and added to department group"
        }
    }
    catch {
        $Status = "Failed"
        $Message = $_.Exception.Message
    }

    [PSCustomObject]@{
        SamAccountName = $SamAccountName
        Department     = $Department
        Status         = $Status
        Message        = $Message
    }
}

$ResultPath = Join-Path `
    -Path (Split-Path -Parent $CsvPath) `
    -ChildPath "create-users-results.csv"

$Results |
    Export-Csv -Path $ResultPath -NoTypeInformation

$Results |
    Format-Table SamAccountName,Department,Status,Message -AutoSize

Write-Host ""
Write-Host "Result log: $ResultPath"

$Results |
    Group-Object Status |
    Sort-Object Name |
    Select-Object Name,Count |
    Format-Table -AutoSize

if ($Results.Status -contains "Failed") {
    Write-Warning "One or more user records failed. Review the result log."
}
