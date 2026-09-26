# 2026-09-25 - Proxmox install

## What I did

- Installed Proxmox VE on the M70q (WD SN740 512GB NVMe, ext4). Hostname `pve01.lab.home.arpa`, static IP `10.10.10.10/24`, gateway and DNS `10.10.10.1`. Cabled to switch P2.
- Logged into the web UI at `https://10.10.10.10:8006`. Accepted the self-signed certificate warning and the "No valid subscription" pop-up.
- Disabled the enterprise repos and added the No-Subscription repo. The enterprise repos need a paid license, so updates fail without one. Ran a full upgrade, which included a kernel update, so I rebooted to load the new kernel.
- Made `vmbr0` VLAN aware so VMs and containers can be tagged into different VLANs over the one NIC.
- Set up 2FA on root: a TOTP entry for my authenticator app, plus a separate Recovery Keys entry saved in my password manager.
- Downloaded the Debian standard and `ubuntu-26.04-standard` container templates. I picked 26.04 because it's the newest LTS; 25.04 is an interim release with short support.

## Test: VLAN 20 end to end

Created test container CT 299 (`vlan-test`) on `vmbr0` with VLAN tag 20 and DHCP.

- Got `10.10.20.199` from the MikroTik (it hands out leases from the top of the pool)
- `ping 10.10.20.1` - worked
- `ping 1.1.1.1` - worked
- `ping google.com` - worked

Path: container → vmbr0 (tag 20) → M70q NIC → switch P2 → switch P1 → router ether2 → vlan20-servers → internet.

## Break it 1: VLAN that doesn't exist

- **What happened:** Changed CT 299's VLAN tag to 21. It got no IPv4 address.
- **How I noticed:** `ip -4 addr show eth0` showed no address.
- **Root cause:** VLAN 21 isn't allowed on the switch trunk and has no interface or DHCP server on the router. The DHCP request had nowhere to go.
- **Fix:** Set the tag back to 20.
- **Lesson:** A VLAN tag on a VM does nothing unless every hop in the path knows about that VLAN.

## Break it 2: VLAN not allowed on the trunk port

- **What happened:** Put CT 299 back on VLAN 20, then set switch P2 to Not Member of VLAN 20. It got no address again.
- **How I noticed:** Same check, `ip -4 addr show eth0` showed no address.
- **Root cause:** The switch dropped the tagged VLAN 20 frames coming in on P2 because that port wasn't a member of VLAN 20.
- **Fix:** Set P2 back to Tagged in VLAN 20. CT 299 got a `10.10.20.x` address again.
- **Lesson:** "Tagged traffic dropped because the VLAN wasn't allowed on the trunk" is a very common network problem. When a device gets no DHCP address, check the VLAN membership on every trunk port in the path.

## Cleanup

Removed CT 299.

## Things I learned

- Proxmox recovery keys aren't created when you set up TOTP. They're a separate 2FA type you have to add yourself.
- Kernel updates need a reboot before they're actually running.