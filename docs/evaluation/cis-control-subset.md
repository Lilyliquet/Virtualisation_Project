# CIS control subset

Per the methodology (Section 3.8.3), a subset of the **CIS Microsoft Windows Server 2022
Benchmark, Level 1 profile** is selected *before* hardening begins and fixed here, grouped by the
attack categories the literature review identifies. This file is a template with illustrative
entries — **replace the placeholder control numbers with the actual CIS Benchmark section/control
IDs from the official document before Stage 4 hardening starts**, since the Center for Internet
Security's exact wording and numbering is licensed content not reproduced here.

| Category | Example control area | CIS Benchmark section (fill in) | Verified by |
|---|---|---|---|
| Account and password policy | Minimum password length, complexity, lockout threshold | _TBC_ | Policy Analyzer + Pester |
| Kerberos and authentication | Kerberos ticket lifetimes, LAN Manager auth level | _TBC_ | Policy Analyzer + Pester |
| Administrative rights | Local Administrators group membership, UAC settings | _TBC_ | Pester (`Get-LocalGroupMember`) |
| Audit logging | Audit policy subcategories (logon, account management, policy change) | _TBC_ | `auditpol /get` + Pester |
| Unnecessary services | Disabled/removed legacy or unused services and features | _TBC_ | Pester (`Get-Service`) |

## How compliance is measured

Per Section 3.8.3: compliance is measured **on each host**, not read from the GPO itself, using
exported effective policy (`gpresult`, `secedit`) compared against this baseline with the
Microsoft Security Compliance Toolkit's Policy Analyzer and with Pester checks. Results are
reported as a percentage overall and by category, logged to `results/compliance-log.csv`
(see [`docs/evaluation/measurement-log-templates.md`](measurement-log-templates.md)), before and
after `Set-SecurityBaseline.ps1` is applied.

## Source

Center for Internet Security (2024) *CIS Microsoft Windows Server 2022 Benchmark*.
https://www.cisecurity.org/benchmark/microsoft_windows_server — cross-checked against the
National Cyber Security Centre's *10 Steps to Cyber Security* (2021) for the categories that
apply to a small network (methodology, Section 3.8.3).
