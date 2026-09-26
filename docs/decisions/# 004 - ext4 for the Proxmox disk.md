# 004 - ext4 for the Proxmox disk

## Context

When I installed Proxmox on the M70q, the installer asked me to pick a filesystem for the 512GB NVMe. The two main choices were ext4 (the default) and ZFS. My host has 32GB of RAM and only one drive for Proxmox.

## Options

**ext4 (with LVM-thin)**
- Default option, simple and well known
- Uses very little RAM
- VM and container disks go on `local-lvm`, which is thin-provisioned

**ZFS**
- Has checksums to catch data corruption, plus built-in snapshots and compression
- Uses a lot of RAM for its cache (ARC)
- Its biggest benefit, mirroring across drives, doesn't help me with just one drive

## Decision

I went with ext4. I'd rather keep my RAM for VMs and containers than give a big chunk of it to ZFS. With a single drive, I also wouldn't get ZFS's redundancy anyway.

## Consequences

- More RAM free for VMs and containers
- No ZFS checksums, so silent disk corruption wouldn't be caught automatically
- Snapshots still work through LVM-thin in the Proxmox UI
- Because thin provisioning can overcommit the disk, I need to keep an eye on usage and keep it under 80%