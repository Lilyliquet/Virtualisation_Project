# Results

Raw measurement logs for the comparative experiment described in the methodology
(`docs/thesis/Chapter_3_Methodology.docx`, Sections 3.8–3.10), published here so the study can be
replicated, per Section 3.11.

| File / pattern | Produced by | Measure |
|---|---|---|
| `test-network-*.csv` | `Test-Network.ps1` | Connectivity and services (pass/fail per check); also the end condition for deployment-time timing |
| `deployment-time-log.csv` | Manual stopwatch log / `Measure-Command` + `Start-Transcript` | Deployment time (manual vs scripted) |
| `configuration-errors-log.csv` | Design checklist verification (manual + Pester) | Configuration errors |
| `compliance-log.csv` | Policy Analyzer / Pester against `docs/evaluation/cis-control-subset.md` | Security compliance, before vs after hardening |
| `exposure-log.csv` | Nmap scans from LAN and DMZ | Exposure, before vs after firewall rules |
| `recovery-log.csv` | Windows Server Backup restore and scripted rebuild timings | Recovery time |

Templates for the logs not yet produced by a script are in
[`docs/evaluation/measurement-log-templates.md`](../docs/evaluation/measurement-log-templates.md).
Each test is repeated at least three times (manual) or five times (scripted), per Section 3.9, and
every run's raw row is kept — only the mean/median/range are summarised in the final report.
