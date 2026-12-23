# Group Policy backups

This folder holds the GPO backups produced by `Backup-GPO`, which `Set-SecurityBaseline`
(`src/VirtualNetworkAutomation/Public/Set-SecurityBaseline.ps1`) imports and links during
Stage 4 (automation and hardening).

Each backup is a folder named with the GUID `Backup-GPO` generates, containing `gpreport.xml`
and the registry/security template data for that policy. To add a baseline here once it has
been built and backed up on DC01:

```powershell
Backup-GPO -Name 'CIS-Level1-Baseline' -Path '.\gpo'
```

No backup is committed yet — the baseline itself is built against the CIS control subset in
[`docs/evaluation/cis-control-subset.md`](../docs/evaluation/cis-control-subset.md), per Stage 4
of the methodology (`docs/thesis/Chapter_3_Methodology.docx`, Section 3.8.3).
