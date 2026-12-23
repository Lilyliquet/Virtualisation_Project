# Virtualisation Project — Design, Automation and Security Hardening of a Virtualised Windows Server Enterprise Network

A small enterprise network — domain controller, member server, file server, web server, pfSense
firewall and domain-joined clients — built inside one host with VMware Workstation Pro, then
automated and hardened with a PowerShell/Infrastructure-as-Code layer. The project compares a
manual (Server Manager, GUI) build against a scripted build on deployment time, configuration
errors, security compliance, exposure and recovery time.

Full background, rationale and methodology are in [`docs/proposal/`](docs/proposal/) and
[`docs/thesis/`](docs/thesis/).

## Status

The automation module, its tests and CI are implemented and passing. The network itself
(VMware VMs, AD DS, pfSense) is built on a local host per [`docs/design/`](docs/design/) and is
not part of this repository's checked-in state — see [Project stages](#project-stages) below.

## Repository layout

```
.
├── src/VirtualNetworkAutomation/   PowerShell module: New-BulkUsers, Set-FileShares,
│                                   Set-SecurityBaseline, Test-Network
├── config/                         Data files the module reads (users, shares, IP/network plan)
├── tests/                          Pester tests (mocked — run without a real AD/GPO environment)
├── docs/
│   ├── proposal/                   Original project proposal
│   ├── thesis/                     Report chapters (Introduction, Literature Review, Methodology)
│   ├── design/                     Network topology, OU/group structure, security policy,
│   │                               firewall comparison
│   └── evaluation/                 CIS control subset, design checklist, measurement log
│                                   templates — the instruments used to produce results/
├── gpo/                            Group Policy backups (added once the baseline is built)
├── pfsense/                        pfSense configuration export (added once FW01 is built)
├── results/                        Raw measurement logs from the manual/scripted comparison
└── .github/workflows/ci.yml        PSScriptAnalyzer + Pester on every push/PR
```

## The automation module

```powershell
Import-Module .\src\VirtualNetworkAutomation\VirtualNetworkAutomation.psd1

New-BulkUsers        -CsvPath .\config\Users.csv -DomainDN 'DC=lab,DC=local'
Set-FileShares       -ConfigPath .\config\Shares.psd1
Set-SecurityBaseline -GpoBackupPath .\gpo\CIS-Level1-Baseline -GpoName 'CIS-Level1-Baseline' -TargetOU 'OU=Staff,DC=lab,DC=local'
Test-Network         -ConfigPath .\config\NetworkConfig.psd1
```

`New-BulkUsers`, `Set-FileShares` and `Set-SecurityBaseline` all check current state before
making a change, so running them again against an unchanged configuration is a no-op (verified
by the idempotence tests in `tests/`). `New-BulkUsers` and `Set-FileShares` support `-WhatIf`.

These four functions require the `ActiveDirectory` and `GroupPolicy` RSAT modules and run
against a real domain; they are not exercised against a live domain in CI (see below).

## Running the tests locally

```powershell
Install-Module Pester -MinimumVersion 5.5.0 -Scope CurrentUser
Install-Module PSScriptAnalyzer -Scope CurrentUser

Invoke-ScriptAnalyzer -Path .\src -Recurse -Settings .\PSScriptAnalyzerSettings.psd1
Invoke-Pester -Path .\tests
```

The AD and GPO cmdlets (`Get-ADUser`, `Get-GPO`, etc.) are not installed on a typical build
agent or dev machine. The tests mock them, which requires the command name to resolve first —
each test file defines a no-op stub under that name if it is not already present, purely so
Pester has something to intercept (see the `BeforeAll` block in each `tests/*.Tests.ps1` file).

## CI

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs PSScriptAnalyzer and the Pester suite
on every push and pull request, on `windows-latest`. A merge is only safe once both pass.

## Project stages

1. **Research** — literature review, requirements and evaluation measures (`docs/thesis/`).
2. **Design** — topology, IP plan, OU structure, security policy, firewall comparison
   (`docs/design/`).
3. **Base build** — manual build in VMware Workstation Pro, timed and logged against
   [`docs/evaluation/design-checklist.md`](docs/evaluation/design-checklist.md).
4. **Automation and hardening** — this module, run from a clean snapshot; GPO baseline imported
   from `gpo/`; firewall rules exported to `pfsense/`.
5. **Testing and evaluation** — both builds measured against the same checklist and scans;
   results in `results/`, analysed per
   [`docs/evaluation/measurement-log-templates.md`](docs/evaluation/measurement-log-templates.md).

## Ethics and safety

No human participants, surveys or personal data are involved. All accounts in
[`config/Users.csv`](config/Users.csv) are synthetic. Nmap and Wireshark are used only inside the
isolated lab network, never against the university network, the internet, or any third-party
system — see [`docs/design/security-policy.md`](docs/design/security-policy.md).
