# 2026-10-22: Client and DMZ VLANs, firewall rules

## What I built

- Added VLAN 30 (CLIENTS, 10.10.30.0/24) and VLAN 40 (DMZ, 10.10.40.0/24) on the MikroTik, tagged on the bridge and ether2, with router DHCP on VLAN 30
- On the switch: tagged VLANs 30 and 40 on P1 and P2, and made P7 an access port (untagged VLAN 30, PVID 30, removed from VLAN 1)
- Created test container CT 399 on VLAN 30. It got 10.10.30.199 and had internet and DNS.
- Added the inter-VLAN firewall policy (ADR 005)
- Advertised all four lab subnets through Tailscale and allowed ts-gw to reach every VLAN
- Did most of this remotely from my laptop over Tailscale, using Safe Mode on the router for every change

## Problems

**Dashboard showed Proxmox and the switch as down after the firewall went in**
- How I noticed: Homepage had red status dots, but the web UIs still opened from my PC
- What I checked: `services.yaml` on CT 208. Proxmox and the switch use `ping:` checks, and the router does too.
- Root cause: dash (10.10.20.8) is on SERVERS and isn't an admin host, so SERVERS → MGMT pings hit the drop rule. The router check kept working because pings to the router use the input chain, and the default rules accept ICMP there.
- Fix: two rules allowing ICMP from dash to 10.10.10.10 and 10.10.10.2 only

**`dst-address` rejected two addresses**
- Error: `value of range expects range of ip addresses`
- Cause: `dst-address` in a filter rule takes one address, range or subnet, not a comma-separated list
- Fix: one rule per address. For more targets I'd use an address list with `dst-address-list=`.

**`apt install curl` returned 404 on CT 399**
- Cause: the container's package list came from the template and pointed at an older curl version that Debian had replaced
- Fix: `apt update` first. The 404 itself proved DNS and internet worked, because the container reached Debian's server.

**Smaller mistakes**
- Ran a RouterOS command (`/ip dhcp-server lease print`) inside the Debian container. RouterOS commands only work in the router's terminal.
- Typed a file path on its own in bash, which tries to run the file and gave "Permission denied". Reading a file needs `cat` or `grep` in front.

## Tests

| Test from VLAN 30 (CT 399) | Before firewall | After firewall |
| --- | --- | --- |
| `ping 10.10.10.10` (Proxmox) | Replies, `ttl=63` | 100% loss |
| Internet and DNS | Works | Works |
| `curl http://10.10.20.6:3001` (Kuma) | — | `302 Found` |

From my laptop at work over Tailscale, `ping 10.10.30.199` got replies with `TTL=62`: two hops, through ts-gw and the MikroTik.

## What I learned

- A firewall rule set is read top to bottom and the first match wins, so accept rules have to sit above the final drop. `place-before=[find comment="..."]` adds a rule in the right place.
- The forward chain is traffic passing through the router; the input chain is traffic to the router itself. That's why the router stayed green on the dashboard while Proxmox didn't.
- The firewall is stateful. I only write rules for who can start a connection, and replies come back through the established/related rule.
- TTL shows how many routers a packet crossed: 64 minus the number of hops.
- On the TL-SG108E, set a port's PVID to the new VLAN before removing it from VLAN 1. When editing VLAN 1, every port has to be set explicitly, because the form defaults to Not Member.
- `tailscale set --advertise-routes` replaces the whole list, so all existing subnets have to be included or they disappear.