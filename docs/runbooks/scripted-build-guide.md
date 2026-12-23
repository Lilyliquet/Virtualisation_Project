# Scripted build guide (Stage 4 — Automation and Hardening)

How to actually run `src/VirtualNetworkAutomation/` against the real lab, after FW01 and DC01
exist (domain `lab.local` promoted, per
[`docs/runbooks/manual-build-runbook.md`](manual-build-runbook.md), Steps 1–2). Start every
repetition from the same `clean-base` snapshots used for the manual build (Section 3.6.3), with
DC01 already promoted to a domain controller — that OS/role install time is identical for both
methods and is excluded from the comparison per Section 3.8.1.

## 1. Prerequisites (once per VM)

On **DC01** (or a management workstation with line-of-sight to the domain):

```powershell
Install-WindowsFeature -Name RSAT-AD-PowerShell, GPMC
```

`RSAT-AD-PowerShell` provides the `ActiveDirectory` module (`Get-ADUser`, `New-ADUser`, ...);
`GPMC` provides the `GroupPolicy` module (`Get-GPO`, `Import-GPO`, `New-GPLink`). Both are
required by the module's public functions.

Copy or clone this repository onto DC01 (or a share DC01 can reach):

```powershell
git clone https://github.com/Lilyliquet/Virtualisation_Project.git C:\VirtualisationProject
cd C:\VirtualisationProject
```

## 2. Time the run

Start a transcript so the start/end timestamps are recorded automatically, per Section 3.8.1:

```powershell
Start-Transcript -Path .\results\scripted-run-transcript.log
$sw = [System.Diagnostics.Stopwatch]::StartNew()
```

## 3. Provision users, groups and OUs

```powershell
Import-Module .\src\VirtualNetworkAutomation\VirtualNetworkAutomation.psd1

New-BulkUsers -CsvPath .\config\Users.csv -DomainDN 'DC=lab,DC=local' -Verbose
```

Run it a second time with no changes to `config/Users.csv` and confirm no OU/group/user is
recreated (the idempotence property Section 3.5 requires) — note this check, with its result, in
`results/configuration-errors-log.csv`.

## 4. Configure file shares

Run this **on FS01** (or remotely if `Set-FileShares` is invoked through `Invoke-Command`/a
session to FS01 — the function assumes local paths):

```powershell
Set-FileShares -ConfigPath .\config\Shares.psd1 -Verbose
```

## 5. Apply the security baseline

Only after the un-hardened functional tests (step 6) have already passed and been recorded —
hardening is measured as its own before/after step (Section 3.7, H3):

```powershell
Set-SecurityBaseline -GpoBackupPath .\gpo\CIS-Level1-Baseline `
                      -GpoName 'CIS-Level1-Baseline' `
                      -TargetOU 'OU=Staff,DC=lab,DC=local'
```

The GPO backup itself is produced once, by building the baseline in the GPO Management Editor
(import `gpo/CIS-Level1-Baseline.inf` via **Computer Configuration > Policies > Windows Settings
> Security Settings > right-click > Import Policy**) and then `Backup-GPO -Name
'CIS-Level1-Baseline' -Path .\gpo`. See
[`docs/evaluation/cis-control-subset.md`](../evaluation/cis-control-subset.md) for what the
template covers.

## 6. Run the functional tests

```powershell
Test-Network -ConfigPath .\config\NetworkConfig.psd1
```

Run this once **before** step 5 (baseline, un-hardened) and once **after** — both runs' CSV logs
land in `results/` automatically, timestamped.

## 7. Stop timing and record

```powershell
$sw.Stop()
Stop-Transcript
[pscustomobject]@{
    Run             = <n>
    BuildMethod     = 'Scripted'
    StartTime       = $sw.Elapsed # or read from the transcript's own timestamps
    DurationMinutes = $sw.Elapsed.TotalMinutes
} | Export-Csv -Path .\results\deployment-time-log.csv -Append -NoTypeInformation
```

Also record, separately (Section 3.8.1), the time spent **writing and debugging** the scripts
themselves — this is a one-off development cost, not part of the per-repetition deployment time,
but the methodology requires it to be reported so the comparison is fair.

## 8. Revert and repeat

Revert DC01 (and any other VM the run touched) to `clean-base`, then repeat from step 2 — at
least five repetitions (Section 3.9), since the marginal cost per scripted run is low.
