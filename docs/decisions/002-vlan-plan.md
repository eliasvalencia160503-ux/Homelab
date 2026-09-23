# ADR 002: VLAN plan for the homelab

- **Status:** Accepted
- **Date:** 2026-09-22
- **Related:** [001 Separate lab router](001-separate-lab-router.md), 003 Native VLAN (upcoming), 005 Firewall policy (upcoming)

## Context

The lab runs behind its own MikroTik hAP ax² (see ADR 001), which connects to a TL-SG108E managed switch and a single Proxmox host (Lenovo M70q) with one NIC. Over the build I'll be running infrastructure devices, servers, test clients, internet-facing services and a routing lab on the same hardware.

If everything shares one flat network:

- Any compromised or misconfigured VM can reach the router, switch and Proxmox management interfaces.
- There's no place to practice firewall policy between segments, which is a core skill for network roles.
- Broadcast traffic (DHCP, ARP) from every device reaches every other device.
- It doesn't look like a real enterprise network, which weakens the lab as a portfolio piece.

I needed a way to split the network into separate segments while having only one cable to the Proxmox host.

## Options considered

1. **Flat network (one subnet for everything).** Simplest to set up, but no segmentation and nothing to learn about firewalling between zones.
2. **Separate physical networks.** A router port and cable per segment. Clean separation, but the M70q has one NIC and the router has only four LAN ports, so it doesn't scale.
3. **802.1Q VLANs with a trunk to the switch and the Proxmox host.** One cable carries several isolated networks, each identified by a VLAN tag. The MikroTik routes between them and enforces firewall rules.

## Decision

Use **802.1Q VLANs**, with the MikroTik as the gateway and firewall for every VLAN (a "router-on-a-stick" design using bridge VLAN filtering).

### VLAN table

| VLAN | Name | Subnet | Gateway | Addressing | Purpose | Phase |
| --- | --- | --- | --- | --- | --- | --- |
| 10 | MGMT | 10.10.10.0/24 | 10.10.10.1 | MikroTik DHCP (.100–.199) | Router, switch, Proxmox, PBS, AP; my admin PC | 0 |
| 20 | SERVERS | 10.10.20.0/24 | 10.10.20.1 | Static (MikroTik pool .100–.199 for testing) | DCs, Pi-hole, monitoring, app servers | 0 |
| 30 | CLIENTS | 10.10.30.0/24 | 10.10.30.1 | Windows DHCP on DC01 via relay | Domain-joined test clients | 1–2 |
| 40 | DMZ | 10.10.40.0/24 | 10.10.40.1 | Static only | Reverse proxy, OPNsense WAN | 1 |
| 50 | ROUTING-LAB | 10.10.50.0/24 | None (lab routers) | Static only | OSPF/BGP practice with VyOS | 6 |

**Addressing conventions**

- The third octet matches the VLAN ID (VLAN 20 = 10.10.20.0/24), so any IP tells me which VLAN it belongs to.
- `.1` is always the gateway. `.2–.99` is for static infrastructure. `.100–.199` is for DHCP.
- Proxmox VM IDs start with the VLAN digit (dc01 = VM 210), so VM IDs, VLANs and subnets line up.
- The lab uses 10.10.0.0/16, which doesn't overlap the house network (192.168.4.0/22) or the planned Azure VNet (10.20.0.0/16).

### How it's built on the MikroTik

```mermaid
flowchart LR
  PC[Admin PC] -->|untagged| E3[ether3<br/>PVID 10]
  E3 --> BR[bridge<br/>vlan-filtering=yes]
  BR -->|VLAN 10 tagged to CPU| V10[vlan10-mgmt<br/>10.10.10.1]
  BR -->|VLAN 20 tagged to CPU| V20[vlan20-servers<br/>10.10.20.1]
  BR -->|VLAN 10 untagged<br/>VLAN 20 tagged| E2[ether2 trunk]
  E2 --> SW[TL-SG108E P1]
  V10 <-->|routing + firewall| V20
```

- **Bridge ports** (ether2–ether5) have **PVID 10**, so any untagged device plugged into them lands in MGMT.
- **ether2 is the trunk** to the switch: VLAN 10 untagged (native), VLAN 20 tagged. More VLANs get added to this trunk as later phases need them.
- **The bridge's CPU port is tagged** on VLAN 10 and VLAN 20. This is what lets traffic reach the router itself. Without it, frames would be switched between ports but never reach `vlan10-mgmt` or `vlan20-servers`.
- **VLAN interfaces** (`vlan10-mgmt`, `vlan20-servers`) hold the gateway IPs and DHCP servers. They're the MikroTik equivalent of Cisco SVIs.
- Both VLAN interfaces are in the `LAN` interface list, so MikroTik's default firewall treats them as inside networks.

## Consequences

**Positive**

- One cable to the switch and one to Proxmox carry every lab network.
- Each segment gets its own broadcast domain and subnet.
- The MikroTik becomes a single choke point where firewall policy between VLANs can be written and logged (ADR 005).
- Adding a VLAN later is a repeatable procedure: VLAN interface, bridge VLAN entry, IP, DHCP, switch config, Proxmox VLAN tag.

**Negative / trade-offs**

- **VLANs alone don't isolate anything.** The router has connected routes to every VLAN, so until firewall rules are added in Phase 1b, all VLANs can reach each other. I demonstrated this in the Phase 0c "Break it" exercise.
- **Native VLAN labels differ between devices.** The router calls the untagged network VLAN 10; the TL-SG108E calls the same untagged traffic VLAN 1. It works because untagged frames carry no VLAN number, but it has to be documented carefully (ADR 003).
- **All inter-VLAN traffic routes through the hAP ax².** That's fine at lab traffic levels but would be a bottleneck in a larger network.
- **Changes are easy to lock yourself out with.** Moving the gateway IP and enabling VLAN filtering must happen together. See lessons learned.

## Lessons learned while implementing

- **`vlan-filtering=yes` goes last, and the cutover must be one paste.** Before filtering is on, the bridge ignores PVIDs and the VLAN table. Moving `10.10.10.1` to `vlan10-mgmt` without enabling filtering (or the reverse) leaves my PC with no gateway, and I get disconnected.
- **Safe Mode rolls back the whole session, not just the last command.** One line that cut me off undid every change. Closing WinBox while still in `<SAFE>` also counts as a disconnect.
- **Move everything that lived on the old interface.** The `defconf` DHCP server stayed on `bridge` after its IP moved, and RouterOS flagged it as invalid. My PC kept working only because of its existing lease.
- **`tagged` vs `current-tagged`:** `tagged` is the configured rule; `current-*` only shows ports with an active link. ether2 didn't appear under VLAN 20 until the switch was cabled, and that was expected.

## Verification

- `/interface bridge vlan print detail` shows VLAN 10 `tagged=bridge` and VLAN 20 `tagged=bridge,ether2`.
- `/ip address print` shows `10.10.10.1/24` on `vlan10-mgmt` and `10.10.20.1/24` on `vlan20-servers`.
- `/ip dhcp-server print` shows `defconf` on `vlan10-mgmt` and `dhcp-servers` on `vlan20-servers`, with no invalid flags.
- My PC on ether3 renews a `10.10.10.1xx` address and reaches the internet.
- (Phase 0d) A container tagged VLAN 20 on Proxmox gets a `10.10.20.1xx` address, proving the full trunk path works.
