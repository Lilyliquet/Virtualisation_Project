# Security policy

Status: draft baseline statement. The enforceable version of this policy is the CIS control
subset in [`docs/evaluation/cis-control-subset.md`](../evaluation/cis-control-subset.md), applied
by `Set-SecurityBaseline.ps1` as a GPO.

## Scope

Applies to every domain-joined host in the lab (DC01, SRV01, FS01, WEB01, CL01, CL02). FW01
(pfSense) is governed separately by its own firewall rule set
(see [`docs/design/network-topology.md`](network-topology.md) and `pfsense/`).

## Principles

1. **Least privilege.** Standard users are never members of Domain Admins or local
   Administrators groups; administrative tasks use a separate, logged account.
2. **Measurable baseline.** Hardening targets a named, published subset of the CIS Microsoft
   Windows Server 2022 Benchmark (Level 1), not ad-hoc settings, so compliance is auditable.
3. **No standing secrets in the repository.** No password, API key or certificate private key is
   ever committed (enforced by `.gitignore` and manual review before each commit).
4. **Defensive use only.** Scanning and traffic-capture tooling (Nmap, Wireshark) is used only
   inside the isolated lab network, to verify the firewall policy and measure exposure — never
   against the university network, the internet, or any third-party system.
5. **Synthetic data only.** All user accounts, departments and documents in the lab are
   fictitious; no real personal data is processed.

## Password and account policy (target)

These targets are enforced by the GPO baseline, not by this document; they are restated here for
readability and should match the CIS control subset exactly:

- Minimum password length and complexity per the selected CIS controls.
- Account lockout after a defined number of failed attempts.
- No accounts with non-expiring passwords except documented service accounts.
- Unused/default accounts (e.g. built-in Guest) disabled.

## Change control

Every change to this policy, the CIS control subset, or the GPO baseline is made on a short-lived
branch and merged through a pull request (methodology, Section 3.5), so the history of what was
hardened and when is preserved in Git rather than only in memory.
