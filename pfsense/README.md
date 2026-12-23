# Firewall configuration

This folder holds the pfSense configuration export (`config.xml`, via **Diagnostics > Backup &
Restore > Download configuration**) for FW01, once the firewall rules for the LAN/DMZ design in
[`docs/design/network-topology.md`](../docs/design/network-topology.md) are built.

Export after every change that affects the rule set, so the file in this folder always matches
what is deployed, and so the before/after Nmap exposure comparison in the evaluation chapter can
be tied to a specific, version-controlled rule set.

No export is committed yet — it is produced in Stage 2/3 of the methodology once the firewall
option comparison in [`docs/design/firewall-comparison.md`](../docs/design/firewall-comparison.md)
is finalised and FW01 is built.
