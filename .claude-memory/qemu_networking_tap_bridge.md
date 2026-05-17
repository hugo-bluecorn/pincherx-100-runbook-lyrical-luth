---
name: QEMU networking — TAP, bridge helper, and ROS 2 multicast on a bridged libvirt network
description: How `-netdev tap`/`-netdev bridge` work, the qemu-bridge-helper SUID model, and the kernel knobs that decide whether ROS 2 multicast survives the bridge
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Tree paths valid at `v11.0.0-759-gee7eb612be`. See `qemu_version.md`.

## Files
- `net/tap.c` (≈1066 LOC) — main TAP backend.
  - `net_init_tap()` line 818 — entry point for `-netdev tap,...`
  - `net_tap_fd_init()` line 415 — wraps a passed fd in `TAPState`
  - `net_bridge_run_helper()` line 537 — fork/exec qemu-bridge-helper
- `net/tap-linux.c` — `tap_open()` line 40 opens `/dev/net/tun` with
  `IFF_TAP | IFF_NO_PI | IFF_VNET_HDR | IFF_MULTI_QUEUE`.
- `net/tap_int.h`, `net/tap-stub.c`, `net/tap-bsd.c` — cross-platform
  glue.
- `net/net.c` (≈2175 LOC) — `-netdev`/`-nic`/`-net` parser; netdev
  registration. `qemu_netdev_opts` line 2041.
- `qemu-bridge-helper.c` (top-level, **not** in `net/`) — the SUID
  helper. ≈466 LOC.
  - `parse_acl_file()` line 74 — reads `/etc/qemu/bridge.conf`
  - tap open + bridge attach in `main()` around line 338
  - drops privileges to caller's UID/GID, retains only `CAP_NET_ADMIN`
- `qapi/net.json` — `NetdevTapOptions` struct (line 360) defines all
  tap parameters in QAPI form.
- `qemu-options.hx` — canonical CLI documentation. `-netdev tap` at
  ≈line 2970, `-netdev bridge` follows it.
- `docs/system/devices/net.rst` — user-facing network backend doc.

## Mental model: two ways to get a tap into QEMU
**(1) libvirt-managed (the default).** libvirtd runs as root. It
opens `/dev/net/tun`, configures the tap (vnet_hdr, multiqueue),
adds it to `br0` via netlink (`ip link set tap0 master br0`), opens
`/dev/vhost-net` if vhost is requested, then spawns QEMU with both
fds passed via SCM_RIGHTS. QEMU receives `-netdev
tap,id=net0,fd=N,vhost=on,vhostfd=M`. **No helper invoked.**

**(2) Unprivileged-user manual launch.** User runs QEMU directly, no
libvirtd. Specifies `-netdev bridge,id=net0,br=br0` (or `-netdev
tap,br=br0,helper=...`). QEMU forks `qemu-bridge-helper`, the SUID
binary opens `/dev/net/tun`, attaches to br0, and SCM-RIGHTS-passes
the tap fd back. ACL: `/etc/qemu/bridge.conf` must contain `allow
br0` (or `allow all`).

We will be on path (1) for the project. Path (2) only matters for
quick manual tests outside libvirt.

## Why bridged (not NAT) for ROS 2
- ROS 2 default DDS uses **multicast UDP** (FastDDS: 239.255.0.x;
  Cyclone: similar; mDNS/zeroconf at 224.0.0.251 too).
- **slirp / user-mode networking** doesn't forward multicast — it's
  a userspace stub that NATs unicast only.
- **A Linux bridge is L2.** Multicast Ethernet frames (dest MAC
  `01:00:5e:xx:xx:xx`) are forwarded between bridge ports by default
  — guest's tap, host NIC, and any other taps all see them.
- That's why CLAUDE.md mandates a bridged libvirt network, not the
  default `virbr0`/NAT setup.

## Key tap parameters (qapi/net.json:360, qemu-options.hx:2970)
- `fd=N` / `fds=N:M:K` — pre-opened tap fds (libvirt path). Mutually
  exclusive with `ifname`/`script`/`downscript`/`helper`/`br`.
- `ifname=NAME` — tap device name when QEMU creates it.
- `br=BRIDGE` — bridge name to attach to (helper path).
- `helper=PATH` — override default
  `/usr/libexec/qemu-bridge-helper`.
- `vnet_hdr=on|off` — required for TSO/UFO offloads with vhost-net.
  Already set when libvirt opened the tap.
- `vhost=on|off`, `vhostfd=N`, `vhostfds=N:M:K` — kernel vhost-net
  data-plane acceleration.
- `queues=N` + `fds`/`vhostfds` — multiqueue.
- `sndbuf=BYTES` — kernel-side send queue cap. **Don't tune blindly**
  — comment in `tap-linux.c:136` warns it can deadlock the sender if
  the receiver is slow.
- `script=PATH`, `downscript=PATH` — legacy, deprecated, dangerous.

## ROS 2 multicast traps (will bite us in the networking phase)
1. **`net.bridge.bridge-nf-call-iptables=1`** (sysctl) — by default
   on Ubuntu, bridge frames *are* run through iptables. If `INPUT`
   or `FORWARD` chains drop multicast, ROS 2 discovery dies silently.
   Either disable: `sysctl net.bridge.bridge-nf-call-iptables=0`,
   or whitelist multicast (`224.0.0.0/4` and `ff00::/8`).
2. **`net.bridge.bridge-nf-call-ebtables`** — similar, for ebtables.
3. **MTU mismatch** — large multicast frames silently fragmented or
   dropped. `ip link show br0` and `ip link show eth0` (in guest)
   should match (typically 1500).
4. **vhost-net offload of multicast** — vhost-net delivers multicast
   to the bridge OK, but on the guest RX side the bridge has to
   replicate to all ports including the tap. Confirm bridge
   multicast snooping isn't filtering: `bridge link show` and
   `cat /sys/class/net/br0/bridge/multicast_snooping`.
5. **IGMP querier** — without one, snooping flushes multicast groups
   periodically. On a small home lab, disable snooping:
   `echo 0 > /sys/class/net/br0/bridge/multicast_snooping`.
6. **`vhost=on` silent fallback** — if the guest virtio-net doesn't
   negotiate MSI-X (extremely rare on modern Linux), vhost falls
   back to userspace and throughput tanks. Check QEMU log
   `/var/log/libvirt/qemu/<dom>.log` for vhost-net warnings.

## qemu-bridge-helper ACL trap (path 2 only)
- Path: `/etc/qemu/bridge.conf` (compile-time configurable but this
  is the standard).
- Format: `allow BRIDGE`, `deny BRIDGE`, `allow all`.
- **Failure mode is silent**: helper exits status 1, QEMU sees no
  bridge attached, and unless you read `qemu-bridge-helper`'s
  stderr you'll think QEMU is broken. If we ever launch QEMU
  outside libvirt: write this file first.

## Bookmarks
- `net/tap.c:818`              — `net_init_tap()` (entry)
- `net/tap.c:415`              — `net_tap_fd_init()` (fd → TAPState)
- `net/tap.c:537`              — `net_bridge_run_helper()` (helper fork)
- `net/tap.c:778`              — vhost-net init call site
- `net/tap-linux.c:40`         — Linux tap open
- `net/tap-linux.c:136`        — sndbuf deadlock warning comment
- `qemu-bridge-helper.c:74`    — ACL parse
- `qemu-bridge-helper.c:338`   — tap open in helper
- `net/net.c:2041`             — netdev option registry
- `qapi/net.json:360`          — `NetdevTapOptions`
- `qemu-options.hx:2970`       — `-netdev tap`/`bridge` docs
