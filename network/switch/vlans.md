# TL-SG108E Switch — VLAN Configuration

**Device:** TP-Link TL-SG108E
**Management IP:** 10.10.10.2
**Last updated:** 2026-09-25

## VLANs

| VLAN ID | Name    | Tagged Ports | Untagged Ports | Notes |
|---------|---------|--------------|----------------|-------|
| 1       | Default | —            | 1–8            | Native VLAN; carries the MikroTik's VLAN 10 (MGMT) traffic untagged |
| 20      | SERVERS | 1–2          | —              | Trunked between the router and the Proxmox host |

## Port map

| Port | PVID | VLAN Membership                  | Connects to               |
|------|------|----------------------------------|---------------------------|
| P1   | 1    | VLAN 1 untagged, VLAN 20 tagged  | MikroTik hAP ax² (ether2) |
| P2   | 1    | VLAN 1 untagged, VLAN 20 tagged  | M70q (pve01)              |
| P3   | 1    | VLAN 1 untagged                  | Admin PC                  |
| P4   | 1    | VLAN 1 untagged                  | Unused                    |
| P5   | 1    | VLAN 1 untagged                  | Unused                    |
| P6   | 1    | VLAN 1 untagged                  | Unused                    |
| P7   | 1    | VLAN 1 untagged                  | Unused                    |
| P8   | 1    | VLAN 1 untagged                  | Unused                    |

## Notes

- Untagged frames carry no VLAN ID on the wire. The MikroTik labels its untagged network VLAN 10; this switch labels the same network VLAN 1. Keeping the switch's native VLAN at 1 keeps its management interface reachable.
- The switch's config backup (System Tools → Backup and Restore) is stored outside this repo because it can contain the admin password.