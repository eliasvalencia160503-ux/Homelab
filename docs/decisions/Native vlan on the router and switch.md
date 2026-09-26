# ADR 003: Native VLAN on the router and switch

**Date:** 2026-09-25
**Status:** Accepted

## Context

The router (MikroTik) and the switch (TL-SG108E) are connected by one cable: router ether2 to switch port 1. That cable carries two networks:

- Management (10.10.10.0/24)
- Servers (10.10.20.0/24)

On the router, management is VLAN 10 and it's sent **untagged**. On the switch, every port starts in VLAN 1, untagged, and the switch's own IP (10.10.10.2) is on VLAN 1.

I learned that untagged traffic doesn't have a VLAN number on the wire. Each device just puts it into its own default (native) VLAN. So the router and switch don't have to use the same number for the untagged network.

## Options

1. Leave the switch on VLAN 1 and let management travel untagged. Only add VLAN 20 as tagged.
2. Create VLAN 10 on the switch and tag it on the cable so the numbers match. This means changing the switch's management VLAN, which could lock me out of the switch if I get it wrong.

## Decision

I went with option 1. Management is untagged between the router and switch. The router calls it VLAN 10 and the switch calls it VLAN 1. VLAN 20 is tagged on ports 1 and 2.

## Consequences

- Simple setup and I can't lock myself out of the switch by changing VLANs.
- The VLAN numbers don't match between devices, so I documented the mapping here and in `network/switch/vlans.md`.
- Using VLAN 1 as the native VLAN isn't best practice in real networks because of security risks like VLAN hopping. It's fine for an isolated home lab, but it's something I'd do differently at work.