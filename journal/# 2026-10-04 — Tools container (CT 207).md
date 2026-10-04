# 2026-10-04 — Tools container (CT 207)

## What I built
I created an Ubuntu 26.04 container (CT 207, `tools`, 10.10.20.7 on VLAN 20)
to use as my management host inside the lab. I gave it two DNS servers:
Pi-hole (10.10.20.5) first and 1.1.1.1 as a backup.

I made a normal user with sudo instead of working as root, and installed
Git, Ansible, Terraform (HashiCorp's apt repo) and the Azure CLI
(Microsoft's apt repo). Both vendors already had packages for Ubuntu 26.04,
so I didn't need a fallback.

I generated an Ed25519 SSH key on tools and added the public key to my
GitHub account, then cloned my homelab repo over SSH.

## Problems I hit
- The HashiCorp keyring command stopped at "Enter new filename" because
  the keyring file already existed from an earlier attempt. The download
  output covered the overwrite prompt. I cancelled it and re-ran it with
  `gpg --yes` and `wget -q`.

## Break it
I removed 1.1.1.1 from the container's DNS and stopped Pi-hole, then ran
`git pull`. At first it still worked. The DNS change hadn't applied to the
running container, and Ubuntu's systemd-resolved still had github.com
cached. After restarting the container and flushing the cache with
`resolvectl flush-caches`, `git pull` failed with "Could not resolve
hostname github.com". When I added 1.1.1.1 back, it worked again with
Pi-hole still down.

## What I learned
- DNS failures don't always show up right away, because resolvers cache
  answers. I need to flush the cache to see the real behavior.
- A management host shouldn't depend only on a service it might need to
  fix. That's the same reason I gave Uptime Kuma a backup DNS server.
- SSH keys identify me to GitHub. The private key stays on tools, and I
  can revoke just this key from GitHub without affecting anything else.