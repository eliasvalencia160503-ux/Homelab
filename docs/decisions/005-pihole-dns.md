# 005 - Pi-hole as DNS for the lab

## Context

I wanted one DNS server for the lab so I can give my lab machines names under `lab.home.arpa`, block ads and trackers, and see what every device is looking up. I set up Pi-hole in a container on VLAN 20 at `10.10.20.5`. I had to decide who uses it, and what happens when it goes down.

## Options

**Only the router does DNS**
- Simple, nothing extra to run
- No ad blocking and no query log showing which device asked for what

**Pi-hole for every device, including the router**
- Everything is filtered and logged
- If Pi-hole goes down, the router can't resolve names either, which makes troubleshooting harder

**Pi-hole for lab devices, router keeps its own upstream DNS**
- Lab devices get ad blocking, local names and logging
- The router still resolves names on its own through `1.1.1.1` if Pi-hole is down

## Decision

I went with the third option. The MikroTik hands out `10.10.20.5` as the DNS server on VLAN 10 and VLAN 20, but the router itself keeps using `1.1.1.1`. Pi-hole uses `1.1.1.1` for its own container DNS, and I turned on "Permit all origins" so it answers devices on other VLANs.

## Consequences

- Lab devices get ad blocking, local names and a query log
- If Pi-hole goes down, lab devices can't resolve names, but pinging by IP still works and the router keeps working
- Uptime Kuma needs DNS to send alerts to Discord. With Pi-hole as its only DNS, it couldn't send a DOWN alert for Pi-hole. I gave Kuma `1.1.1.1` as a second DNS server so alerts still go out
- Pi-hole can't block ads that come from the same domain as the content, like Instagram or YouTube ads
- To roll back, I change the DHCP DNS server on the MikroTik back to `10.10.10.1`