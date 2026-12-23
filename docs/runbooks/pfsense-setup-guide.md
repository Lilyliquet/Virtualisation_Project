# pfSense setup guide

Covers FW01's firewall rules and NAT, referenced from
[`docs/runbooks/manual-build-runbook.md`](manual-build-runbook.md) (Step 1.5) and reused
unchanged for the scripted build, since FW01 is built once per repetition cycle and is not itself
part of the manual-vs-scripted PowerShell comparison (there's no pfSense PowerShell layer).

## Interfaces

| Interface | Network | IP |
|---|---|---|
| WAN | NAT (host-provided) | DHCP from host |
| LAN | VMnet-LAN (host-only) | `10.10.10.1/24` |
| OPT1 (DMZ) | VMnet-DMZ (host-only) | `10.10.20.1/24` |

## NAT

- **Outbound NAT**: automatic outbound NAT for LAN and DMZ to WAN (default pfSense behaviour),
  so WEB01 and LAN hosts can reach the internet for updates/documentation during the build.
- **Port forward**: WAN:80/443 → WEB01 (`10.10.20.10`) — optional, only needed if the HTTP test
  must be reachable from outside the DMZ; the design checklist's HTTP test
  (`docs/evaluation/design-checklist.md`, item 7) runs from the LAN, so this is not required for
  the core measurements.

## Firewall rules

Default pfSense behaviour is "block all inbound, allow all outbound" per interface. Rules below
are added on top of that default; **rule order matters** (first match wins).

### WAN

| # | Action | Protocol | Source | Destination | Notes |
|---|---|---|---|---|---|
| 1 | Block | any | any | any | Default-deny; no WAN rule is added unless the optional port forward above is used |

### LAN

| # | Action | Protocol | Source | Destination | Notes |
|---|---|---|---|---|---|
| 1 | Allow | any | LAN net | any | Default LAN-out rule (pfSense ships this); leave in place |
| 2 | Allow | TCP | LAN net | DMZ net:80,443 | LAN clients reach WEB01 over HTTP/HTTPS |
| 3 | Block | any | LAN net | DMZ net | Catch-all: no other LAN→DMZ traffic |

### DMZ (OPT1)

| # | Action | Protocol | Source | Destination | Notes |
|---|---|---|---|---|---|
| 1 | Allow | TCP | DMZ net | LAN net:53,88,389,445,464 | WEB01 → DC01: DNS, Kerberos, LDAP, SMB (domain join/auth only) |
| 2 | Allow | UDP | DMZ net | LAN net:53,88,123,389 | Same, UDP equivalents + NTP |
| 3 | Block | any | DMZ net | LAN net | Catch-all: DMZ cannot otherwise reach LAN — this is the control a breached WEB01 is tested against |
| 4 | Allow | any | DMZ net | any | DMZ hosts can still reach WAN (updates) |

This is the rule set the exposure measurement (`docs/evaluation/measurement-log-templates.md`,
`exposure-log.csv`) is run against before and after: an Nmap scan from the DMZ should show every
LAN port **except** 53/88/123/389/445/464 as filtered/closed, and a scan from the LAN into the
DMZ should show only 80/443 open on WEB01.

## Exporting the configuration

**Diagnostics > Backup & Restore > Download configuration as XML**, save the file into `pfsense/`
(see [`pfsense/README.md`](../../pfsense/README.md)) after every change that affects the rule
set, so the committed config always matches what was actually tested.
