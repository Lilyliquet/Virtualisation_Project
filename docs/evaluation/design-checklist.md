# Design checklist

Per the methodology (Section 3.8.2), this checklist lists every setting the design specifies. It
is derived from the current design docs and fixed **before** any build begins; after each build
(manual or scripted), every item is verified — automatically where a Pester test exists, and by
manual sampling otherwise — and the "configuration errors" measure is the count of items that
fail plus any build step that had to be repeated.

| # | Item | Source | Verified by |
|---|---|---|---|
| 1 | OU `Staff` exists under the domain root | [`docs/design/ou-and-group-structure.md`](../design/ou-and-group-structure.md) | Pester (`Get-ADOrganizationalUnit`) |
| 2 | OU `Management` exists under the domain root | same | Pester |
| 3 | Groups `IT-Staff`, `Finance-Staff`, `Sales-Staff`, `Management-Staff` exist | same | Pester (`Get-ADGroup`) |
| 4 | Every user in `config/Users.csv` exists, in the correct OU, in the correct group | [`config/Users.csv`](../../config/Users.csv) | Pester (`Get-ADUser`) |
| 5 | Shares `Finance$`, `IT`, `Public` exist on FS01 with the configured NTFS permissions | [`config/Shares.psd1`](../../config/Shares.psd1) | Pester (`Get-SmbShare`, `Get-Acl`) |
| 6 | DNS record `dc01.lab.local` resolves to `10.10.10.10` | [`config/NetworkConfig.psd1`](../../config/NetworkConfig.psd1) | `Test-Network.ps1` |
| 7 | WEB01 is reachable over HTTP from the LAN | same | `Test-Network.ps1` |
| 8 | FS01 share `Public` is accessible from a domain-joined client | same | `Test-Network.ps1` |
| 9 | DHCP issues a lease to a client on the LAN | DC01 role config | Manual / Pester (`Get-DhcpServerv4Lease`) |
| 10 | FW01 blocks all unsolicited inbound traffic from WAN to LAN and DMZ | [`docs/design/network-topology.md`](../design/network-topology.md), `pfsense/` | Nmap scan + Wireshark capture |
| 11 | FW01 allows only the designed traffic between LAN and DMZ | same | Nmap scan |
| 12 | Security baseline GPO is linked to the Staff and Management OUs | [`docs/evaluation/cis-control-subset.md`](cis-control-subset.md) | Pester (`Get-GPInheritance`) |

Extend this table as the design in Chapter 4 is finalised — every row added here should have a
corresponding row in `config/NetworkConfig.psd1`, `config/Users.csv` or `config/Shares.psd1` and,
where feasible, a Pester test under `tests/`.
