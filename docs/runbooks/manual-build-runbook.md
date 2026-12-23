# Manual build runbook (Stage 3 — Base Implementation)

This is the written runbook the methodology requires before Stage 3 begins (Section 3.9, Step 3):
every step below is followed identically on every repetition, and its start/end time and any
error or rework is logged to `results/deployment-time-log.csv` and
`results/configuration-errors-log.csv` (templates in
[`docs/evaluation/measurement-log-templates.md`](../evaluation/measurement-log-templates.md)).

**Do not apply the security baseline in this runbook.** Hardening is Stage 4
(`Set-SecurityBaseline.ps1`), applied identically after both the manual and scripted builds, so
it is not part of the manual-vs-scripted comparison itself.

## Before you start (once, not timed)

1. Install VMware Workstation Pro 17+.
2. Download: Windows Server 2022 evaluation ISO, Windows 10/11 Enterprise evaluation ISO,
   pfSense CE installer (CE 2.7+), from their respective official sites. Record the SHA-256 hash
   of each file — Section 3.6.3 requires every build to start from the same media.
3. Create each VM shell in VMware Workstation (New Virtual Machine wizard) per
   [`docs/design/network-topology.md`](../design/network-topology.md):

   | VM | vCPU | RAM | Disk | Network adapters |
   |---|---|---|---|---|
   | FW01 | 1 | 1 GB | 8 GB | 3 (WAN=NAT, LAN=host-only "VMnet-LAN", DMZ=host-only "VMnet-DMZ") |
   | DC01 | 2 | 4 GB | 60 GB | 1 (VMnet-LAN) |
   | SRV01 | 2 | 3 GB | 60 GB | 1 (VMnet-LAN) |
   | FS01 | 2 | 3 GB | 80 GB | 1 (VMnet-LAN) |
   | WEB01 | 2 | 3 GB | 60 GB | 1 (VMnet-DMZ) |
   | CL01, CL02 | 2 | 3 GB | 60 GB | 1 (VMnet-LAN) |

   Create the two host-only networks first (**Edit > Virtual Network Editor**), both with DHCP
   disabled (DC01 and FW01 own addressing, not VMware).

4. Install each OS from the recorded ISOs, with no roles/features yet, Windows Update disabled
   for the duration of the study (keeps the environment constant across repetitions).
5. On every VM, take a VMware snapshot named `clean-base` once the OS is installed and
   shut down. **Every manual and scripted run reverts to `clean-base` first** — never build on
   top of a previous run.

## Timed procedure

Start the stopwatch / write the start timestamp now. Each numbered step is one row in
`configuration-errors-log.csv` (`ChecklistItem` = the matching row number in
[`docs/evaluation/design-checklist.md`](../evaluation/design-checklist.md)).

### 1. FW01 — pfSense

1.1. Boot the pfSense installer, install to disk, reboot.
1.2. At the console menu, assign interfaces: WAN → the NAT adapter, LAN → VMnet-LAN, OPT1 (DMZ)
     → VMnet-DMZ; enable OPT1.
1.3. Set LAN IP to `10.10.10.1/24`, DMZ IP to `10.10.20.1/24` (console option 2), per
     [`config/NetworkConfig.psd1`](../../config/NetworkConfig.psd1).
1.4. From a LAN client's browser, complete the pfSense web setup wizard (hostname, DNS,
     timezone, admin password).
1.5. Configure firewall rules and NAT per
     [`docs/runbooks/pfsense-setup-guide.md`](pfsense-setup-guide.md).
1.6. Export the configuration (**Diagnostics > Backup & Restore**) and save it to `pfsense/`.

### 2. DC01 — Active Directory, DNS, DHCP

2.1. Set the static IP `10.10.10.10/24`, gateway `10.10.10.1`, DNS `127.0.0.1`.
2.2. **Server Manager > Add Roles and Features**: install AD DS, DNS, DHCP.
2.3. Promote to a new forest `lab.local` (Functional level: Windows Server 2016+), DSRM password
     recorded in your password manager, not in the repository.
2.4. In DHCP console, authorize the server, create a scope `10.10.10.100–10.10.10.200/24`,
     gateway `10.10.10.1`, DNS `10.10.10.10`, activate it.
2.5. In DNS Manager, confirm the forward lookup zone `lab.local` and the `dc01` A record exist
     automatically; add an A record `web01` → `10.10.20.10`.
2.6. Create the OUs, groups and users **by hand**, following
     [`config/Users.csv`](../../config/Users.csv) and
     [`docs/design/ou-and-group-structure.md`](../design/ou-and-group-structure.md) exactly —
     this manual data entry is what `New-BulkUsers.ps1` replaces in Stage 4, so the two must
     build identical AD content to be comparable.

### 3. SRV01, FS01, WEB01 — member servers

3.1. Set static IPs `10.10.10.11` (SRV01), `10.10.10.12` (FS01); WEB01 gets `10.10.20.10` on the
     DMZ adapter, gateway `10.10.20.1`, DNS `10.10.10.10`.
3.2. Join each to `lab.local` via **System Properties > Change** (or Server Manager), reboot.
3.3. On FS01: create the folders and SMB shares **by hand** with the NTFS permissions in
     [`config/Shares.psd1`](../../config/Shares.psd1) (Finance$, IT, Public) — again, the manual
     equivalent of `Set-FileShares.ps1`.
3.4. On WEB01: **Add Roles and Features > Web Server (IIS)**, leave the default site, confirm it
     serves the default page.

### 4. CL01, CL02 — clients

4.1. Set each to obtain an IP via DHCP (should lease from DC01's scope).
4.2. Join each to `lab.local`.
4.3. Log on as a domain user from [`config/Users.csv`](../../config/Users.csv), confirm the
     password-change-at-logon prompt appears (proves the account was created correctly).

### 5. Functional verification

5.1. From CL01: ping DC01, FS01 and WEB01; browse `\\fs01\Public`; browse `http://web01.lab.local`.
5.2. Record the end timestamp — this is the same end condition `Test-Network.ps1` automates in
     Stage 4 ("all functional tests pass"), so run the equivalent checks by hand here and note
     any that fail in `configuration-errors-log.csv`.

## After each repetition

1. Record total duration in `results/deployment-time-log.csv` (`BuildMethod = Manual`).
2. Revert every VM to its `clean-base` snapshot before the next repetition.
3. Repeat at least three times total (Section 3.9); report the learning-effect trend across runs
   openly (Section 3.11), don't discard early slower runs.
