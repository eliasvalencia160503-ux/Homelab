# Homelab

A segmented, virtualized lab built on Proxmox VE behind its own MikroTik router. I use it to practice infrastructure and network administration hands-on, and I document every build step, decision and failure in this repo.

## At a glance

- **Hypervisor:** Proxmox VE on a Lenovo ThinkCentre M70q (32 GB RAM, 512 GB NVMe)
- **Network:** MikroTik hAP ax² router + TP-Link TL-SG108E managed switch, 4 VLANs over 802.1Q trunks
- **Security:** default-deny inter-VLAN firewall, management access limited to the MGMT VLAN and a small admin-host list
- **Services:** Pi-hole, Uptime Kuma, Homepage, an admin tooling box and a Tailscale subnet router, all as LXC containers
- **Remote access:** Tailscale subnet routing with no port forwarding on the home network

## Network design

The lab sits behind its own router (double NAT), so nothing in the lab can affect the shared home network it connects through. Only the router's WAN port touches the home network.

```mermaid
flowchart LR
  ISP[ISP modem] --> HOME[Shared home router]
  HOME --> SW5[Unmanaged switch]
  SW5 -->|ether1 WAN| MT[MikroTik hAP ax2<br/>10.10.10.1]
  MT -->|ether2 trunk| SW[TL-SG108E<br/>10.10.10.2]
  SW -->|P2 trunk| PVE[Proxmox pve01<br/>10.10.10.10]
  SW -->|P3 MGMT access| PC[Admin PC]
  SW -->|P7 VLAN 30 access| CLI[Client test port]
```

### VLANs

| VLAN | Name | Subnet | Gateway | Addressing |
| --- | --- | --- | --- | --- |
| 10 | MGMT | 10.10.10.0/24 | 10.10.10.1 | Static for infrastructure, DHCP .100–.199 |
| 20 | SERVERS | 10.10.20.0/24 | 10.10.20.1 | Static for services, DHCP .100–.199 for testing |
| 30 | CLIENTS | 10.10.30.0/24 | 10.10.30.1 | DHCP .100–.199 |
| 40 | DMZ | 10.10.40.0/24 | 10.10.40.1 | Static only |

On the switch, the router's untagged VLAN 10 is the switch's native VLAN 1. See [ADR 003](docs/decisions/003-native-vlan.md) for why.

### Physical ports

| Device | Port | Connects to | Mode |
| --- | --- | --- | --- |
| hAP ax² | ether1 | Home network | WAN |
| hAP ax² | ether2 | TL-SG108E P1 | Trunk: MGMT untagged, 20/30/40 tagged |
| TL-SG108E | P1 | hAP ax² ether2 | Trunk |
| TL-SG108E | P2 | Proxmox host | Trunk: MGMT untagged, 20/30/40 tagged |
| TL-SG108E | P3–P6, P8 | Admin PC / spare | MGMT access |
| TL-SG108E | P7 | Client test port | VLAN 30 access |

Full switch layout: [network/switch/vlans.md](network/switch/vlans.md)

### Static IPs

| IP | Hostname | Role |
| --- | --- | --- |
| 10.10.10.1 | mt-router | MikroTik router / firewall |
| 10.10.10.2 | sw-core | Managed switch |
| 10.10.10.10 | pve01 | Proxmox VE host |
| 10.10.20.5 | pihole | DNS and ad blocking |
| 10.10.20.6 | kuma | Uptime monitoring |
| 10.10.20.7 | tools | Admin tooling box |
| 10.10.20.8 | dash | Homepage dashboard |
| 10.10.20.9 | ts-gw | Tailscale subnet router |

Proxmox IDs follow the VLAN: 2xx for containers on SERVERS (e.g. `pihole` is CT 205).

## Firewall policy

The MikroTik forward chain allows only what each zone needs. Anything else between VLANs hits a logged drop rule.

| From \ To | MGMT | SERVERS | CLIENTS | DMZ | Internet |
| --- | --- | --- | --- | --- | --- |
| **MGMT** | — | Allow | Allow | Allow | Allow |
| **SERVERS** | Admin hosts only (kuma, tools, ts-gw); ICMP from dash for status checks | — | Block | Block | Allow |
| **CLIENTS** | Block | Allow | — | Block | Allow |
| **DMZ** | Block | DNS to Pi-hole only | Block | — | Allow |

- Router management (WinBox and SSH) is accepted only from MGMT and the admin-host list.
- The DMZ is left out of the router's `LAN` interface list, so DMZ hosts can't reach the router's management services at all.
- Return traffic for allowed connections is handled by the established/related rules above the custom ones.

Details and reasoning: [ADR 006](docs/decisions/006-firewall-policy.md)

## Services

| CT | Service | What it does |
| --- | --- | --- |
| 205 | **Pi-hole** | DNS for MGMT, SERVERS and CLIENTS, with local records for lab hosts and network-wide ad blocking |
| 206 | **Uptime Kuma** | Monitors the router, switch, Proxmox, DNS and internet reachability, with alert notifications |
| 207 | **tools** | Ubuntu admin box with Git, Ansible, Terraform and the Azure CLI; clones and pushes this repo over SSH |
| 208 | **Homepage** | Single dashboard linking every service and device |
| 209 | **Tailscale** | Subnet router advertising all four lab VLANs for remote access without opening ports |

All containers are unprivileged, start at boot and use static IPs on VLAN 20.

## How I make changes

- **Export before every change.** The router config is exported before any edit, and the exports (serial number removed) are kept in [`network/routeros/`](network/routeros/).
- **Safe Mode for router changes.** RouterOS Safe Mode rolls back automatically if a change cuts off my session.
- **Static IPs for infrastructure.** Only clients use DHCP.
- **Narrow exceptions over broad ones.** When the dashboard's health checks were blocked by the firewall, I allowed only ICMP from it rather than adding it to the admin-host list.
- **2FA on Proxmox.** The root login uses TOTP.
- **No secrets in Git.** `.gitignore` blocks keys, `.env` files, backups and Terraform state; device backups that contain passwords are stored outside the repo.

## Repo layout

```
docs/
  decisions/   Architecture decision records (one per major choice)
journal/       Dated build notes, including break-and-fix exercises
network/
  routeros/    MikroTik config exports
  switch/      Switch VLAN and port layout
services/
  homepage/    Homepage dashboard config
```

## Decision records

| ADR | Decision |
| --- | --- |
| [001](docs/decisions/001-separate-lab-router.md) | Separate, double-NATed lab router |
| [002](docs/decisions/002-vlan-plan.md) | VLAN and subnet plan |
| [003](docs/decisions/003-native-vlan.md) | Native VLAN handling on the switch |
| [004](docs/decisions/004-ext4-storage.md) | ext4 instead of ZFS for Proxmox storage |
| [005](docs/decisions/005-pihole-dns.md) | Pi-hole as DNS for the lab |
| [006](docs/decisions/006-firewall-policy.md) | Inter-VLAN firewall policy |

## What I've broken (on purpose) and learned

Each build step ends with a deliberate failure that I then troubleshoot. These are written up in [`journal/`](journal/), including:

- Removing the router's management IP inside Safe Mode and watching it roll back automatically
- Moving my PC into VLAN 20 and finding I could still reach the switch, because the router was routing between VLANs with no rules yet
- Tagging a container with a VLAN that didn't exist on the trunk, then removing an existing VLAN from the trunk port, and tracing why each one got no address
- Stopping Pi-hole to see what fails (name resolution) and what keeps working (IP connectivity)
- Moving the inter-VLAN drop rule to the top of the firewall and seeing why the router stayed reachable (input chain vs. forward chain)

## Hardware

| Item | Role |
| --- | --- |
| Lenovo ThinkCentre M70q, 32 GB RAM | Proxmox host |
| WD SN740 512 GB NVMe | VM and container storage |
| Crucial P310 500 GB NVMe | Second drive, reserved for backups |
| MikroTik hAP ax² | Router and firewall |
| TP-Link TL-SG108E | Managed switch |