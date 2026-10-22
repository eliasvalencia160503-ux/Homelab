# TL-SG108E — VLAN configuration

Switch: TP-Link TL-SG108E (`sw-core`), management IP `10.10.10.2`, gateway `10.10.10.1`.
Mode: 802.1Q VLAN enabled.

## VLANs

| VLAN ID | Name | Member ports | Tagged | Untagged |
| --- | --- | --- | --- | --- |
| 1 | Default | 1–6, 8 | — | 1–6, 8 |
| 20 | SERVERS | 1–2 | 1–2 | — |
| 30 | CLIENTS | 1–2, 7 | 1–2 | 7 |
| 40 | DMZ | 1–2 | 1–2 | — |

## Ports

| Port | VLAN membership | PVID | Role | Connected to |
| --- | --- | --- | --- | --- |
| P1 | 1 untagged; 20, 30, 40 tagged | 1 | Trunk | hAP ax² ether2 |
| P2 | 1 untagged; 20, 30, 40 tagged | 1 | Trunk | M70q (Proxmox, vmbr0) |
| P3 | 1 untagged | 1 | Access (MGMT) | My PC |
| P4 | 1 untagged | 1 | Access (MGMT) | Spare |
| P5 | 1 untagged | 1 | Access (MGMT) | Spare |
| P6 | 1 untagged | 1 | Access (MGMT) | Spare |
| P7 | 30 untagged | 30 | Access (CLIENTS) | Client test port |
| P8 | 1 untagged | 1 | Access (MGMT) | Spare |

## Notes

- **VLAN 1 on the switch = VLAN 10 on the router.** Untagged frames carry no VLAN number on the wire. The router calls its untagged network VLAN 10 and the switch calls the same network VLAN 1. See `docs/decisions/003-native-vlan.md`.
- **Trunks (P1, P2):** carry the management network untagged and VLANs 20, 30 and 40 tagged with 802.1Q. A tagged frame for a VLAN the port isn't a member of gets dropped.
- **Access port (P7):** a device plugged in here sends untagged frames. PVID 30 puts them into VLAN 30, and VLAN 30 frames leave the port untagged.
- **Change order for access ports:** set the PVID to the new VLAN before removing the port from VLAN 1. The switch won't remove a port from the VLAN its PVID points to.
- **Remote changes:** P1 and P2 must stay untagged members of VLAN 1. Removing either one cuts management access to the router, Proxmox and the Tailscale subnet router.
- **No SNMP:** this Easy Smart model has a web UI only.
- Config backup is stored outside this repo because it can contain the admin password.