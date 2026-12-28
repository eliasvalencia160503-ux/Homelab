# Tailscale subnet router (CT 209)

## What I built

- Created CT 209 (`ts-gw`), Debian, unprivileged with nesting, 4 GB disk, 1 core, 512 MB RAM
- Network: VLAN 20, static `10.10.20.9/24`, gateway `10.10.20.1`
- DNS: `10.10.20.5` with `1.1.1.1` as a backup. This box is my way into the lab from outside, so it can't depend on Pi-hole being up
- Gave the container access to the tunnel device by adding two lines to `/etc/pve/lxc/209.conf` before its first boot:
  - `lxc.cgroup2.devices.allow: c 10:200 rwm` allows the container to use the tun device
  - `lxc.mount.entry: /dev/net/tun dev/net/tun none bind,create=file` makes the host's tun device appear inside the container
- Installed Tailscale and turned on IPv4 and IPv6 forwarding in `/etc/sysctl.d/99-tailscale.conf`
- Ran `tailscale up` advertising `10.10.10.0/24` and `10.10.20.0/24`, with `--accept-dns=false` so the container keeps the DNS servers I set in Proxmox
- Approved both subnet routes in the Tailscale admin console and disabled key expiry for ts-gw
- Added a ping monitor for `10.10.20.9` in Uptime Kuma and a Tailscale card on the Homepage dashboard

## How I tested it

I turned off Wi-Fi on my phone and opened `https://10.10.10.10:8006` over cellular. Proxmox loaded. The traffic went from my phone through Tailscale's encrypted tunnel to ts-gw, and from there into the lab. I didn't have to open any ports on the home network.

## Problem I ran into

Proxmox loaded from my phone, but Uptime Kuma didn't.

- **What I checked:** whether both subnet routes were approved, and whether other servers on the same subnet loaded.
- **Root cause:** I had typed `https://10.10.20.6:3001`. Kuma only serves plain HTTP on that port.
- **Fix:** I used `http://10.10.20.6:3001` and it loaded.
- **Lesson:** when one service fails and others on the same network work, check the exact URL, including the protocol and port, before suspecting the network.

## What I learned

- `ls -l /dev/net/tun` inside the container showed the owner as `nobody nogroup`. That's normal for an unprivileged container. The device belongs to root on the host, and the container can't see who owns it, but the permissions still allow Tailscale to use it.
- Advertised routes do nothing until they're approved in the admin console, which stops a random device from claiming it routes my network.
- No extra routes were needed on the MikroTik. Tailscale makes my phone's traffic appear to come from ts-gw (`10.10.20.9`), so lab devices reply to ts-gw and it sends the replies back through the tunnel.