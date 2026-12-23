# Network topology

Status: draft — matches the proposal and methodology chapters; to be superseded by the final
design in Chapter 4 once the base build is complete.

## Overview

A self-contained enterprise network running entirely inside one VMware Workstation Pro host,
with three zones: a NAT'd WAN segment, a LAN, and a DMZ. All inter-zone traffic passes through
FW01; the LAN and DMZ are never bridged directly (NIST SP 800-41r1).

```mermaid
flowchart LR
    WAN((WAN / NAT)) --- FW01[FW01 — pfSense<br/>firewall & router]
    FW01 --- LAN{{LAN — 10.10.10.0/24}}
    FW01 --- DMZ{{DMZ — 10.10.20.0/24}}

    LAN --- DC01[DC01<br/>AD DS, DNS, DHCP]
    LAN --- SRV01[SRV01<br/>management/backup]
    LAN --- FS01[FS01<br/>file server]
    LAN --- CL01[CL01<br/>client]
    LAN --- CL02[CL02<br/>client]

    DMZ --- WEB01[WEB01<br/>IIS web server]
```

## Virtual machines

See [`config/NetworkConfig.psd1`](../../config/NetworkConfig.psd1) for the machine-readable
version of this table, which `Test-Network.ps1` reads directly.

| VM | OS | Role | Network | vCPU / RAM |
|---|---|---|---|---|
| FW01 | pfSense CE | Firewall and router between WAN, LAN and DMZ | WAN (NAT), LAN, DMZ | 1 / 1 GB |
| DC01 | Windows Server 2022 | AD DS, DNS, DHCP | LAN | 2 / 4 GB |
| SRV01 | Windows Server 2022 | Member server (management, backup) | LAN | 2 / 3 GB |
| FS01 | Windows Server 2022 | File server | LAN | 2 / 3 GB |
| WEB01 | Windows Server 2022 | IIS web server | DMZ | 2 / 3 GB |
| CL01, CL02 | Windows 10/11 Enterprise | Domain-joined clients | LAN | 2 / 3 GB each |

Total planned memory is ~23 GB. On a 16 GB host, run fewer VMs concurrently (fallback in the
proposal, Section 2.1) — apply the same reduced set to both the manual and scripted builds, since
co-located VM count affects performance (Lin et al., 2023).

## Source

Derived from the proposal (`docs/proposal/Virtualisation-Project-Proposal.docx`, Section 3.0) and
the methodology (`docs/thesis/Chapter_3_Methodology.docx`, Section 3.6.2, Table 3.3). The final
topology diagram for the report should be drawn in draw.io per the proposal's software list and
exported alongside this file.
