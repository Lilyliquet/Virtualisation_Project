# Virtualisation Project — Design, Automation and Security Hardening of a Virtualised Windows Server Enterprise Network

A small enterprise network — domain controller, member server, file server, web server, pfSense
firewall and domain-joined clients — built inside one host with VMware Workstation Pro, then
automated and hardened with a PowerShell/Infrastructure-as-Code layer. The project compares a
manual (Server Manager, GUI) build against a scripted build on deployment time, configuration
errors, security compliance, exposure and recovery time.

Full background and rationale are in [`docs/proposal/`](docs/proposal/); the report chapters are
kept locally alongside this repository, not committed here.

## Status

The automation module, its tests, CI, and the full set of runbooks/scripts for Stages 3-5 are
implemented and passing. The network itself (VMware VMs, AD DS, pfSense) is built by hand on a
local host, following the runbooks below — that hands-on build and its timings are the measured
phenomenon the methodology compares, so it is deliberately not something this repository (or any
automated tool) performs on your behalf. See [Project stages](#project-stages).

## Repository layout

```
.
├── src/VirtualNetworkAutomation/   PowerShell module: New-BulkUsers, Set-FileShares,
│                                   Set-SecurityBaseline, Test-Network
├── scripts/                        Standalone tooling: exposure scans, results analysis,
│                                   VM snapshot reset (not part of the manual/scripted comparison)
├── notebooks/                      Jupyter notebooks that run Stage 4-5 and analyse results
│                                   interactively (wrap the same module/scripts, no new logic)
├── config/                         Data files the module/scripts read (users, shares, network
│                                   plan, local VM paths)
├── tests/                          Pester tests (mocked — run without a real AD/GPO environment)
├── docs/
│   ├── proposal/                   Original project proposal
│   ├── design/                     Network topology, OU/group structure, security policy,
│   │                               firewall comparison
│   ├── evaluation/                 CIS control subset, design checklist, measurement log
│   │                               templates — the instruments used to produce results/
│   └── runbooks/                   Step-by-step guides for Stages 3-5 (manual build, scripted
│                                   build, pfSense setup), plus a plain-language Word version
│                                   of the scripted-build guide (Automation-Guide.docx)
├── gpo/                            Group Policy backups and the baseline security template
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

'.\src', '.\scripts' | ForEach-Object { Invoke-ScriptAnalyzer -Path $_ -Recurse -Settings .\PSScriptAnalyzerSettings.psd1 }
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

1. **Research** — literature review, requirements and evaluation measures (kept in the thesis
   chapters, local-only for now).
2. **Design** — topology, IP plan, OU structure, security policy, firewall comparison
   (`docs/design/`).
3. **Base build** — manual build in VMware Workstation Pro, by hand, following
   [`docs/runbooks/manual-build-runbook.md`](docs/runbooks/manual-build-runbook.md) and
   [`docs/runbooks/pfsense-setup-guide.md`](docs/runbooks/pfsense-setup-guide.md); timed and
   logged against [`docs/evaluation/design-checklist.md`](docs/evaluation/design-checklist.md).
4. **Automation and hardening** — this module, run from the same clean snapshot, following
   [`docs/runbooks/scripted-build-guide.md`](docs/runbooks/scripted-build-guide.md); GPO baseline
   (`gpo/CIS-Level1-Baseline.inf`) imported and applied with `Set-SecurityBaseline.ps1`; firewall
   rules exported to `pfsense/`.
5. **Testing and evaluation** — both builds measured against the same checklist, `Test-Network`
   and `scripts/Invoke-ExposureScan.ps1`; results in `results/`, analysed with
   [`scripts/Analyze-Results.ps1`](scripts/Analyze-Results.ps1) per
   [`docs/evaluation/measurement-log-templates.md`](docs/evaluation/measurement-log-templates.md).

`scripts/Reset-LabSnapshots.ps1` (with your own `config/Vmx.psd1`, copied from
`config/Vmx.example.psd1`) reverts every VM to its clean snapshot between repetitions — this is
test-harness tooling, identical for both build methods, not an automation of the build itself.

### An easier way to run Stages 4-5

[`notebooks/01_Run_And_Measure.ipynb`](notebooks/01_Run_And_Measure.ipynb) runs the scripted
build, the exposure scan, and the timing/compliance logging in order, and
[`notebooks/02_Analyze_Results.ipynb`](notebooks/02_Analyze_Results.ipynb) turns whatever is in
`results/` into descriptive statistics and charts (saved to `results/charts/`). See
[`notebooks/README.md`](notebooks/README.md) for setup. Neither notebook invents or estimates a
number — a cell with no data just says so.
[`docs/runbooks/Automation-Guide.docx`](docs/runbooks/Automation-Guide.docx) is a plain-language,
step-by-step version of the scripted-build guide if you'd rather follow the commands directly in
PowerShell without the notebook.

## Ethics and safety

No human participants, surveys or personal data are involved. All accounts in
[`config/Users.csv`](config/Users.csv) are synthetic. Nmap and Wireshark are used only inside the
isolated lab network, never against the university network, the internet, or any third-party
system — see [`docs/design/security-policy.md`](docs/design/security-policy.md).
