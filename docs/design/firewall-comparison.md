# Firewall/routing option comparison

The proposal (Objective 2) requires comparing at least two firewall/routing options before FW01
is built. This table is a template — fill in the right-hand columns once Stage 2 (design) is
carried out; the row for pfSense reflects the proposal's chosen tool.

| Option | Features | Resource use | Ease of management | Notes |
|---|---|---|---|---|
| **pfSense CE** (proposed) | Stateful firewall, NAT, VLANs, OpenVPN, package ecosystem (e.g. Suricata) | Low (1 vCPU / 1 GB RAM per Table 3.3) | Web UI; well documented ([Netgate docs](https://docs.netgate.com/pfsense/en/latest/)) | Free, widely used in labs and small business; chosen as the baseline option |
| **OPNsense** | Similar feature set to pfSense (shared FreeBSD/m0n0wall lineage), different UI and plugin model | Similar to pfSense | Web UI; actively documented | Comparable alternative; evaluate if pfSense licensing/roadmap changes during the study |
| _(optional third option, e.g. Windows Server RRAS)_ | Native Windows routing/NAT, no separate VM | Runs on an existing server role | Server Manager / PowerShell | Weaker stateful-inspection and VLAN support than a dedicated firewall distribution |

## Decision

To be recorded here once Stage 2 is complete, with the specific criteria and scores that led to
the choice (features, resource use, ease of management — per the methodology, Section 3.0 of the
proposal). pfSense is the working assumption used throughout the rest of this repository
(`config/NetworkConfig.psd1`, `pfsense/`) until this decision is finalised.
