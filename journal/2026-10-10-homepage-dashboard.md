# 2026-10-10 — Homepage dashboard (CT 208)

## What I built

- Created CT 208 (`dash`), Debian, unprivileged with nesting, 8 GB disk, 1 core, 1 GB RAM
- Network: VLAN 20, static `10.10.20.8/24`, gateway `10.10.20.1`
- DNS: `10.10.20.5` with `1.1.1.1` as a backup, so Docker can still pull images if Pi-hole is down
- Installed Docker and ran Homepage on port 3000, with its config stored on the host in `/opt/homepage`
- Set up `services.yaml` with two groups:
  - Infrastructure: Proxmox, router, switch
  - Services: Pi-hole, Uptime Kuma, tools
- Every card has a ping or site check, so the dashboard shows at a glance whether something is down
- Removed the sample bookmarks
- Added an HTTP monitor for the dashboard in Uptime Kuma, with Discord alerts

## Problems I ran into

**Config files were missing after the first start.** After starting the container, `/opt/homepage` only had `settings.yaml` and `kubernetes.yaml`. Homepage doesn't create all of its default files at startup. It creates each one the first time the page needs it. Once I opened the page in a browser, the rest showed up.

**The sample bookmarks didn't go away.** `bookmarks.yaml` didn't exist yet when I first tried to clear it. After the page created it, I replaced its contents with `[]` and the samples disappeared.

**The memory number looked wrong.** The resources widget showed about 28 GiB of free RAM, even though the container only has 1 GB. It reads the Proxmox host's memory, not the container's limit. The disk number does match the container's own 8 GB disk.

## Break it: host validation

I browsed to `http://dash.lab.home.arpa:3000` instead of the IP. The name resolved through Pi-hole, but Homepage showed "host validation failed."

- **Cause:** the IP and port were the same, but the `Host` header my browser sent was different. Homepage only accepts hosts listed in `HOMEPAGE_ALLOWED_HOSTS`, which protects against DNS-rebinding attacks.
- **Fix:** I removed the container and recreated it with both `10.10.20.8:3000` and `dash.lab.home.arpa:3000` allowed. Environment variables can't be changed on a running container, so recreating it was the only way.

## What I learned

- A container is disposable, but the volume isn't. My `services.yaml` survived deleting and recreating the container because it lives on the host in `/opt/homepage`.
- When an app works by IP but not by name, check whether the app validates the hostname before blaming DNS.