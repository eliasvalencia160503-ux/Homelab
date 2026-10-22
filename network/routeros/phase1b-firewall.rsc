# 2026-10-22 10:20:15 by RouterOS 7.24.4

#
# model = C52iG-5HaxD2HaxD

/interface bridge
add admin-mac=D0:EA:11:F7:B4:D8 auto-mac=no comment=defconf name=bridge \
    vlan-filtering=yes
/interface wifi
set [ find default-name=wifi1 ] channel.band=5ghz-ax .skip-dfs-channels=\
    10min-cac .width=20/40/80mhz configuration.mode=ap .ssid=LAB-TEST \
    security.authentication-types=wpa2-psk,wpa3-psk .ft=yes .ft-over-ds=yes
set [ find default-name=wifi2 ] channel.band=2ghz-ax .skip-dfs-channels=\
    10min-cac .width=20/40mhz configuration.mode=ap .ssid=MikroTik-F7B4DC \
    security.authentication-types=wpa2-psk,wpa3-psk .ft=yes .ft-over-ds=yes
/interface vlan
add interface=bridge name=vlan10-mgmt vlan-id=10
add interface=bridge name=vlan20-servers vlan-id=20
add interface=bridge name=vlan30-clients vlan-id=30
add interface=bridge name=vlan40-dmz vlan-id=40
/interface list
add comment=defconf name=WAN
add comment=defconf name=LAN
add name=MGMT
add name=SERVERS
add name=CLIENTS
add name=DMZ
/ip pool
add name=default-dhcp ranges=10.10.10.100-10.10.10.199
add name=pool-servers ranges=10.10.20.100-10.10.20.199
add name=pool-clients ranges=10.10.30.100-10.10.30.199
/ip dhcp-server
add address-pool=default-dhcp interface=vlan10-mgmt name=defconf
add address-pool=pool-servers interface=vlan20-servers name=dhcp-servers
add address-pool=pool-clients interface=vlan30-clients name=dhcp-clients
/disk settings
set auto-media-interface=bridge auto-media-sharing=yes auto-smb-sharing=yes
/interface bridge port
add bridge=bridge comment=defconf interface=ether2 pvid=10
add bridge=bridge comment=defconf interface=ether3 pvid=10
add bridge=bridge comment=defconf interface=ether4 pvid=10
add bridge=bridge comment=defconf interface=ether5 pvid=10
add bridge=bridge comment=defconf interface=wifi1 pvid=10
add bridge=bridge comment=defconf interface=wifi2 pvid=10
/ip neighbor discovery-settings
set discover-interface-list=LAN
/interface bridge vlan
add bridge=bridge tagged=bridge vlan-ids=10
add bridge=bridge tagged=bridge,ether2 vlan-ids=20
add bridge=bridge tagged=bridge,ether2 vlan-ids=30,40
/interface list member
add comment=defconf interface=bridge list=LAN
add comment=defconf interface=ether1 list=WAN
add interface=vlan10-mgmt list=LAN
add interface=vlan20-servers list=LAN
add interface=vlan30-clients list=LAN
add interface=vlan10-mgmt list=MGMT
add interface=vlan20-servers list=SERVERS
add interface=vlan30-clients list=CLIENTS
add interface=vlan40-dmz list=DMZ
/ip address
add address=10.10.10.1/24 interface=vlan10-mgmt network=10.10.10.0
add address=10.10.20.1/24 interface=vlan20-servers network=10.10.20.0
add address=10.10.30.1/24 interface=vlan30-clients network=10.10.30.0
add address=10.10.40.1/24 interface=vlan40-dmz network=10.10.40.0
/ip dhcp-client
add comment=defconf interface=ether1 name=client1
/ip dhcp-server network
add address=10.10.10.0/24 dns-server=10.10.20.5 gateway=10.10.10.1
add address=10.10.20.0/24 dns-server=10.10.20.5 gateway=10.10.20.1
add address=10.10.30.0/24 dns-server=10.10.20.5 gateway=10.10.30.1
/ip dns
set allow-remote-requests=yes servers=1.1.1.1,9.9.9.9
/ip dns static
add address=10.10.10.1 comment=defconf name=router.lan type=A
/ip firewall address-list
add address=10.10.20.6 comment=kuma list=ADMIN-HOSTS
add address=10.10.20.7 comment=tools list=ADMIN-HOSTS
add address=10.10.20.9 comment=tailscale list=ADMIN-HOSTS
/ip firewall filter
add action=accept chain=input comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=drop chain=input comment="defconf: drop invalid" connection-state=\
    invalid
add action=accept chain=input comment="defconf: accept ICMP" protocol=icmp
add action=accept chain=input comment=\
    "defconf: accept to local loopback (for CAPsMAN)" dst-address=127.0.0.1
add action=drop chain=input comment="defconf: drop all not coming from LAN" \
    in-interface-list=!LAN
add action=accept chain=forward comment="defconf: accept in ipsec policy" \
    ipsec-policy=in,ipsec
add action=accept chain=forward comment="defconf: accept out ipsec policy" \
    ipsec-policy=out,ipsec
add action=fasttrack-connection chain=forward comment="defconf: fasttrack" \
    connection-state=established,related
add action=accept chain=forward comment=\
    "defconf: accept established,related, untracked" connection-state=\
    established,related,untracked
add action=drop chain=forward comment="defconf: drop invalid" \
    connection-state=invalid
add action=drop chain=forward comment=\
    "defconf: drop all from WAN not DSTNATed" connection-nat-state=!dstnat \
    connection-state=new in-interface-list=WAN
add action=accept chain=forward comment="MGMT reaches everything" \
    in-interface-list=MGMT
add action=accept chain=forward comment="admin hosts to MGMT" \
    out-interface-list=MGMT src-address-list=ADMIN-HOSTS
add action=accept chain=forward comment="clients to servers" \
    in-interface-list=CLIENTS out-interface-list=SERVERS
add action=accept chain=forward comment="DMZ DNS udp" dst-address=10.10.20.5 \
    dst-port=53 in-interface-list=DMZ protocol=udp
add action=accept chain=forward comment="DMZ DNS tcp" dst-address=10.10.20.5 \
    dst-port=53 in-interface-list=DMZ protocol=tcp
add action=accept chain=forward comment="dash ping proxmox" dst-address=\
    10.10.10.10 protocol=icmp src-address=10.10.20.8
add action=accept chain=forward comment="dash ping switch" dst-address=\
    10.10.10.2 protocol=icmp src-address=10.10.20.8
add action=accept chain=forward comment="tailscale reaches everything" \
    src-address=10.10.20.9
add action=drop chain=forward comment="drop all other inter-VLAN" log=yes \
    log-prefix=IVLAN-DROP out-interface-list=!WAN
add action=drop chain=input comment="router mgmt only from MGMT/admin hosts" \
    dst-port=22,8291 in-interface-list=!MGMT protocol=tcp src-address-list=\
    !ADMIN-HOSTS
/ip firewall nat
add action=masquerade chain=srcnat comment="defconf: masquerade" \
    ipsec-policy=out,none out-interface-list=WAN
/ip service
set ftp disabled=yes
set telnet disabled=yes
set www disabled=yes
set api disabled=yes
set api-ssl disabled=yes
/ipv6 firewall address-list
add address=::/128 comment="defconf: unspecified address" list=bad_ipv6
add address=::1/128 comment="defconf: lo" list=bad_ipv6
add address=fec0::/10 comment="defconf: site-local" list=bad_ipv6
add address=::ffff:0.0.0.0/96 comment="defconf: ipv4-mapped" list=bad_ipv6
add address=::/96 comment="defconf: ipv4 compat" list=bad_ipv6
add address=100::/64 comment="defconf: discard only " list=bad_ipv6
add address=2001:db8::/32 comment="defconf: documentation" list=bad_ipv6
add address=2001:10::/28 comment="defconf: ORCHID" list=bad_ipv6
add address=3ffe::/16 comment="defconf: 6bone" list=bad_ipv6
/ipv6 firewall filter
add action=accept chain=input comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=drop chain=input comment="defconf: drop invalid" connection-state=\
    invalid
add action=accept chain=input comment="defconf: accept ICMPv6" protocol=\
    icmpv6
add action=accept chain=input comment="defconf: accept UDP traceroute" \
    dst-port=33434-33534 protocol=udp
add action=accept chain=input comment=\
    "defconf: accept DHCPv6-Client prefix delegation." dst-port=546 protocol=\
    udp src-address=fe80::/10
add action=accept chain=input comment="defconf: accept IKE" dst-port=500,4500 \
    protocol=udp
add action=accept chain=input comment="defconf: accept ipsec AH" protocol=\
    ipsec-ah
add action=accept chain=input comment="defconf: accept ipsec ESP" protocol=\
    ipsec-esp
add action=accept chain=input comment=\
    "defconf: accept all that matches ipsec policy" ipsec-policy=in,ipsec
add action=drop chain=input comment=\
    "defconf: drop everything else not coming from LAN" in-interface-list=\
    !LAN
add action=fasttrack-connection chain=forward comment="defconf: fasttrack6" \
    connection-state=established,related
add action=accept chain=forward comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=drop chain=forward comment="defconf: drop invalid" \
    connection-state=invalid
add action=drop chain=forward comment=\
    "defconf: drop packets with bad src ipv6" src-address-list=bad_ipv6
add action=drop chain=forward comment=\
    "defconf: drop packets with bad dst ipv6" dst-address-list=bad_ipv6
add action=drop chain=forward comment="defconf: rfc4890 drop hop-limit=1" \
    hop-limit=equal:1 protocol=icmpv6
add action=accept chain=forward comment="defconf: accept ICMPv6" protocol=\
    icmpv6
add action=accept chain=forward comment="defconf: accept HIP" protocol=139
add action=accept chain=forward comment="defconf: accept IKE" dst-port=\
    500,4500 protocol=udp
add action=accept chain=forward comment="defconf: accept ipsec AH" protocol=\
    ipsec-ah
add action=accept chain=forward comment="defconf: accept ipsec ESP" protocol=\
    ipsec-esp
add action=accept chain=forward comment=\
    "defconf: accept all that matches ipsec policy" ipsec-policy=in,ipsec
add action=drop chain=forward comment=\
    "defconf: drop everything else not coming from LAN" in-interface-list=\
    !LAN
/ipv6 nd
# automatic dns option advertising is not started, re-apply dns config
set [ find default=yes ] advertise-dns=yes
/system clock
set time-zone-name=America/New_York
/system identity
set name=mt-router
/system ntp client
set enabled=yes
/system ntp client servers
add address=time.cloudflare.com
/tool mac-server
set allowed-interface-list=LAN
/tool mac-server mac-winbox
set allowed-interface-list=LAN
