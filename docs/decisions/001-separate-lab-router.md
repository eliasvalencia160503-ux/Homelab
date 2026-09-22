# 001 – Separate lab router (double NAT)
## Context
Shared house network (roommate's eero); lab changes must never affect it.
## Options
1. Plug lab gear into the eero directly
2. Dedicated MikroTik router behind the eero (double NAT)
## Decision
Option 2.
## Consequences
+ Full isolation, own VLANs/firewall, free to break things
- Double NAT: no inbound port forwarding (solved later with Tailscale/WireGuard)