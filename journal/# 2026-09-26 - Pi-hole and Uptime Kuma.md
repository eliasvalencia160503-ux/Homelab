# 2026-09-26 - Pi-hole and Uptime Kuma

## What I did

### Pi-hole (CT 205)
- Created CT 205 (`pihole`): Debian, 4 GB disk, 1 core, 512 MB RAM, VLAN 20, static `10.10.20.5/24`, gateway `10.10.20.1`. DNS set to `1.1.1.1` since Pi-hole can't use itself before it's installed.
- Installed Pi-hole with the official install script and set the admin password with `pihole setpassword`.
- Turned on **Permit all origins** so Pi-hole answers devices on other VLANs, not just VLAN 20.
- Added local DNS records for the router, switch, Proxmox and the lab containers under `lab.home.arpa`.
- Changed the MikroTik DHCP networks for VLAN 10 and VLAN 20 to hand out `10.10.20.5` as DNS. The router itself still uses `1.1.1.1`.
- Tested from my PC: `nslookup pve01.lab.home.arpa` answered `10.10.10.10` from `10.10.20.5`.

### Phone test over MikroTik Wi-Fi
- Temporarily turned on one MikroTik radio with my own SSID and password. The Wi-Fi interface is a bridge port with PVID 10, so my phone got a `10.10.10.x` address and Pi-hole as DNS.
- Pi-hole's query log showed my phone's queries, and ads on websites were blocked.
- Instagram ads still showed up. That's expected: Instagram serves ads from the same Meta domains as the posts, so DNS blocking can't separate them without breaking the app. Pi-hole blocks third-party ad and tracking domains.
- Turned the Wi-Fi back off afterward so my phone isn't on the management network.

### Uptime Kuma (CT 206)
- Created CT 206 (`kuma`): Debian, 8 GB disk, 1 core, 1 GB RAM, VLAN 20, static `10.10.20.6/24`, DNS `10.10.20.5`. Nesting on, because Kuma runs in Docker.
- Installed Docker and ran Uptime Kuma 2 (`louislam/uptime-kuma:2`) with a Docker volume for its data. Picked SQLite as the database.
- Added monitors: Router (ping), Switch (ping), Proxmox (HTTPS, ignoring the self-signed cert), Pi-hole DNS (resolve `google.com` through `10.10.20.5`), Internet (ping `1.1.1.1`). All green.
- Set up Discord alerts with a webhook. "Apply on all existing monitors" is a one-time action, not a setting that stays on, so the toggle resetting is normal.

## Problem: no DOWN alert when Pi-hole stopped

- **What happened:** I shut down Pi-hole to test alerts. Kuma marked it down, but no DOWN alert came to Discord. When I started Pi-hole again, the UP alert came through.
- **How I noticed:** Only the UP message showed up in Discord.
- **What I checked:** What Kuma needs to send an alert. It has to look up `discord.com` first.
- **Root cause:** CT 206's only DNS server was Pi-hole. With Pi-hole down, Kuma couldn't resolve `discord.com`, so the alert couldn't be sent. My monitoring depended on the thing it was monitoring.
- **Fix:** Set CT 206's DNS servers to `10.10.20.5 1.1.1.1` and rebooted it so Docker picked up the change. Pi-hole is tried first, and `1.1.1.1` is only used if Pi-hole doesn't answer. Tested again and got both DOWN and UP alerts.
- **Prevention:** The monitoring box shouldn't depend only on services it's watching.

## Things I learned

- DNS is a single point of failure. With Pi-hole down, sites stopped loading by name, but pinging IPs still worked.
- Alerts still can't be sent if the internet itself is down. The Kuma dashboard shows it, but Discord won't get a message until the connection is back.