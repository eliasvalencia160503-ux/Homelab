# ADR 006: Firewall policy between VLANs

**Status:** Accepted
**Date:** 2026-10-22

## Context

After adding VLAN 30 (CLIENTS) and VLAN 40 (DMZ), the MikroTik was routing between every VLAN with no restrictions. I tested this with a container on VLAN 30: it could ping Proxmox on the management network (`ttl=63`, one hop through the router). A client machine should never be able to reach the hypervisor or the router's management.

## Options

1. **Leave routing open.** Simple, but any compromised client or DMZ machine could reach everything.
2. **Block specific things I don't want.** Easy to start, but anything I forget to block stays open.
3. **Default deny between VLANs.** Allow only the flows I need, and drop and log everything else.

## Decision

I went with option 3. The policy is:

| From \ To | MGMT (10) | SERVERS (20) | CLIENTS (30) | DMZ (40) | Internet |
| --- | --- | --- | --- | --- | --- |
| MGMT | — | Allow | Allow | Allow | Allow |
| SERVERS | Admin hosts only | — | Block | Block | Allow |
| CLIENTS | Block | Allow | — | Block | Allow |
| DMZ | Block | DNS to Pi-hole only | Block | — | Allow |

How I built it on the MikroTik:

- Interface lists `MGMT`, `SERVERS`, `CLIENTS` and `DMZ` group the VLAN interfaces so the rules are readable.
- An address list `ADMIN-HOSTS` holds kuma (10.10.20.6), tools (10.10.20.7) and ts-gw (10.10.20.9). These are the only servers allowed to reach MGMT.
- Accept rules come first, then a final rule drops all other inter-VLAN traffic and logs it with the prefix `IVLAN-DROP`. The drop uses `out-interface-list=!WAN`, so internet access isn't affected.
- MikroTik's default "accept established, related" rule sits above mine, so replies always get back. My rules only decide who can start a connection.
- WinBox and SSH to the router are only allowed from MGMT or `ADMIN-HOSTS`.
- The DMZ isn't in the router's `LAN` list, so the default rules already block it from talking to the router at all.

**Exceptions I added:**

- **dash (10.10.20.8) can ping Proxmox and the switch.** After the drop rule went in, my Homepage dashboard showed Proxmox and the switch as down. Its status checks are pings from dash, and dash isn't an admin host. I allowed ICMP from dash to only those two addresses instead of adding dash to `ADMIN-HOSTS`, so it can check that they're up but can't open their web UIs.
- **ts-gw (10.10.20.9) can reach every VLAN.** Tailscale source-NATs remote traffic, so everything I do remotely arrives from ts-gw. Only my own devices are on my tailnet, so I treat ts-gw as a management path, the same as sitting on MGMT. This lets me work on the CLIENTS and DMZ VLANs remotely.

## Consequences

- Clients can't reach Proxmox, the router or the switch. I confirmed it: the same ping from VLAN 30 that worked before now gets 100% loss.
- Every new flow between VLANs needs an explicit rule placed above the drop rule. The dashboard problem showed me that tightening a firewall can break things I didn't know depended on that traffic.
- Blocked traffic shows up in `/log print where message~"IVLAN-DROP"`, which makes troubleshooting easier.
- Clients can reach anything on SERVERS. That's wider than strictly needed.
- If my Tailscale account were compromised, an attacker would have the same access as MGMT. I accept that because only my devices are on the tailnet, and the account is protected by its own sign-in.