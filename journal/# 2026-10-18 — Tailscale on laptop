# 2026-10-18 — Tailscale on laptop

## What I built
- Installed Tailscale on my personal laptop and joined it to the tailnet
- Enabled "Use Tailscale subnets" so the laptop routes 10.10.10.0/24 and 10.10.20.0/24 through ts-gw (CT 209)
- Verified remote access from a phone hotspot with the ethernet cable unplugged: ping, Proxmox UI and WinBox to 10.10.10.1 by IP

## Problems
- `ping 10.10.10.10` timed out from the hotspot
- `tailscale status` returned "not recognized as the name of a cmdlet"
- Root cause: Tailscale was only installed on my phone, not the laptop, so the laptop had no tunnel and no route to the lab
- Fix: installed Tailscale, signed in with the same account, opened a new PowerShell window

## What I learned
- A subnet router only helps devices that are on the tailnet; the client side needs Tailscale too
- `tracert` shows which path traffic takes: a 100.x.x.x first hop means it went through Tailscale, 10.10.10.1 means I was on the lab network directly
- On the lab cable with Tailscale on, the laptop sees the lab subnets two ways; turning off "Use Tailscale subnets" at home avoids routing confusion