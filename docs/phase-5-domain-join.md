# Phase 5: Join FILE01 to the Domain

## Objective

Change `FILE01` from an independent workgroup server into a trusted member of
`corp.hassanlab.test`.

## Before and after

```text
Before
FILE01 -> WORKGROUP -> local accounts only

After
FILE01 -> corp.hassanlab.test -> trusts DC01 for domain identities
```

`FILE01` remains a separate computer. Joining the domain does not turn it into a
domain controller. It means the server trusts `DC01` to verify domain accounts
and provide domain services.

## DNS requirement

The active network adapter on `FILE01` uses `10.20.1.10` (`DC01`) as its DNS
server. This is necessary because `DC01` holds the private Active Directory DNS
records that identify the domain controller. Using only the AWS VPC resolver
would allow public internet lookups but would bypass those AD records.

## Domain join

The join used a domain credential prompt rather than storing a password in the
command:

```powershell
$DomainCredential = Get-Credential `
    -UserName "HASSANLAB\Administrator" `
    -Message "Enter the domain Administrator password"

Add-Computer `
    -DomainName "corp.hassanlab.test" `
    -Credential $DomainCredential `
    -Restart
```

A successful join created a computer account for `FILE01` in Active Directory
and restarted the server.

## Local versus domain accounts

The name before the backslash identifies where Windows should look for the
account:

```text
FILE01\Administrator    = local account stored only on FILE01
HASSANLAB\Administrator = domain account stored and verified by DC01
```

After the join, Windows App can still connect to the `FILE01` destination while
presenting `HASSANLAB\Administrator` as the login identity. The destination and
the identity are separate choices.

## Functional verification

- TCP port `53` from `FILE01` to `DC01` succeeded.
- The domain A record resolved to `10.20.1.10`.
- The LDAP SRV record targeted `dc01.corp.hassanlab.test` on port `389`.
- External DNS resolution succeeded through `DC01`.
- `nltest /dsgetdc:corp.hassanlab.test` discovered `DC01` as a writable domain
  controller, DNS server, Kerberos server, Global Catalog, and time source.
- `FILE01` restarted after the join and accepted
  `HASSANLAB\Administrator`.
- `Test-ComputerSecureChannel` returned `True`.
- `FILE01.corp.hassanlab.test` resolved to `10.20.1.20`.
- The computer account appeared in Active Directory and was later moved into
  the custom Servers OU.

Final screenshots and command output will be added during the sanitized evidence
pass.

## Interview explanation

> I configured FILE01 to use the domain controller for DNS, verified that it
> could locate the private domain, and joined it to `corp.hassanlab.test` using a
> securely prompted domain credential. After restart, I verified domain
> authentication by signing in with the centralized HASSANLAB Administrator
> account.
