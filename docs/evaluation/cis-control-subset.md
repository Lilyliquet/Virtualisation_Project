# CIS control subset

Per the methodology (Section 3.8.3), a subset of the **CIS Microsoft Windows Server 2022
Benchmark, Level 1 profile** is selected *before* hardening begins and fixed here, grouped by the
attack categories the literature review identifies. The settings below are concrete and are what
[`gpo/CIS-Level1-Baseline.inf`](../../gpo/CIS-Level1-Baseline.inf) actually enforces; the **CIS
Benchmark section numbers are representative of the document's typical structure, not copied from
the licensed PDF** — download the specific benchmark version from
<https://www.cisecurity.org/benchmark/microsoft_windows_server> (free registration) and confirm
the exact section numbers against it, since numbering shifts slightly between releases.

| Category | Setting | Target value | Typical CIS section | Verified by |
|---|---|---|---|---|
| Account and password policy | Enforce password history | 24 passwords remembered | ~1.1.1 | Policy Analyzer + Pester |
| Account and password policy | Maximum password age | ≤ 60 days | ~1.1.2 | Policy Analyzer + Pester |
| Account and password policy | Minimum password length | ≥ 14 characters | ~1.1.4 | Policy Analyzer + Pester |
| Account and password policy | Password complexity | Enabled | ~1.1.5 | Policy Analyzer + Pester |
| Account and password policy | Store passwords with reversible encryption | Disabled | ~1.1.6 | Policy Analyzer + Pester |
| Account and password policy | Account lockout duration / threshold / reset counter | 15 min / 5 attempts / 15 min | ~1.2.1–1.2.3 | Policy Analyzer + Pester |
| Kerberos and authentication | LAN Manager authentication level | Send NTLMv2 response only, refuse LM & NTLM | ~2.3.11.7 | Policy Analyzer + Pester |
| Kerberos and authentication | Minimum session security for NTLM SSP | Require NTLMv2 session security, require 128-bit encryption | ~2.3.11.9–10 | Policy Analyzer + Pester |
| Kerberos and authentication | Maximum lifetime for service/user ticket | 600 min / 10 hours | Default domain policy (Kerberos Policy) | Policy Analyzer |
| Administrative rights | Access this computer from the network | Administrators, Authenticated Users only (remove Everyone) | ~2.2.x | Pester (`Get-LocalGroupMember` / secedit export) |
| Administrative rights | Local Administrators group membership | Domain Admins + one documented break-glass account only | N/A (membership audit) | Pester (`Get-LocalGroupMember`) |
| Administrative rights | UAC: admin approval mode / elevation prompt | Enabled / prompt for consent on secure desktop | ~2.3.17.x | Policy Analyzer |
| Audit logging | Audit: logon/logoff, account management, policy change, account logon | Success and Failure | ~17.x | `auditpol /get /category:*` + Pester |
| Unnecessary services | Print Spooler | Disabled on DC01, SRV01, FS01, WEB01 (no print role needed) | ~5.x | Pester (`Get-Service`) |
| Unnecessary services | Remote Registry | Disabled | ~5.x | Pester (`Get-Service`) |
| Unnecessary services | SNMP Service | Disabled (not required by the design) | ~5.x | Pester (`Get-Service`) |

## How compliance is measured

Per Section 3.8.3: compliance is measured **on each host**, not read from the GPO itself, using
exported effective policy (`gpresult`, `secedit`) compared against this baseline with the
Microsoft Security Compliance Toolkit's Policy Analyzer and with Pester checks. Results are
reported as a percentage overall and by category, logged to `results/compliance-log.csv`
(see [`docs/evaluation/measurement-log-templates.md`](measurement-log-templates.md)), before and
after `Set-SecurityBaseline.ps1` is applied.

## Source

Center for Internet Security (2024) *CIS Microsoft Windows Server 2022 Benchmark*.
https://www.cisecurity.org/benchmark/microsoft_windows_server — the specific target values above
are drawn from Microsoft's own published security baseline guidance (commonly aligned with CIS
Level 1), cross-checked against the National Cyber Security Centre's *10 Steps to Cyber Security*
(2021) for the categories that apply to a small network (methodology, Section 3.8.3). **Before
Stage 4 hardening begins, confirm every value above against the official CIS PDF and update this
table with its exact section numbers**, since this is the pre-registered subset the methodology
(Section 3.11) requires to be fixed before data collection.
