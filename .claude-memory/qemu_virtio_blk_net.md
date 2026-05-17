---
name: QEMU virtio-blk and virtio-net
description: virtio-blk/-net implementation pointers, vhost-net acceleration, libvirt XML translation, knobs relevant to a desktop ROS 2 guest
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Tree paths valid at `v11.0.0-759-gee7eb612be`. See `qemu_version.md`.

# virtio-blk

## Files
- `hw/block/virtio-blk.c` (≈1955 LOC) — request handling, WCE config,
  multiqueue, iothread binding.
- `hw/block/virtio-blk-common.c` — shared with vhost-user-blk.
- `hw/virtio/virtio-blk-pci.c` (≈108 LOC) — PCI transport wrapper.
- `include/hw/virtio/virtio-blk.h` — `VirtIOBlock` struct (line 37).

## Mental model
A `<disk type='file'><driver name='qemu' type='qcow2'/>...<target
bus='virtio'/></disk>` becomes a `-blockdev` chain (file driver +
qcow2 driver, both with node-names) plus `-device virtio-blk-pci,
drive=...`. The `virtio-blk-pci` device wraps a `VirtIOBlock` core
(in `hw/block/virtio-blk.c`) which talks to QEMU's block layer
through `BlockBackend *blk`. Each guest queue can be bound to a
dedicated AioContext (iothread) so I/O completes off the main thread.

## Request flow (virtio-blk.c:854–971)
1. Guest writes virtio descriptors → ioeventfd kicks the host.
2. `virtio_blk_handle_output()` dequeues `VirtIOBlockReq`s.
3. Adjacent reads/writes optionally merged (`request_merging` config).
4. `blk_aio_preadv()` / `blk_aio_pwritev()` issued; on completion
   `virtio_blk_rw_complete()` line 98 pushes the status byte and
   `virtio_notify()` raises an interrupt (typically MSI-X).

## Knobs we care about
- **`<driver cache='writeback|writethrough|none|directsync|unsafe'/>`**
  - `writeback` (default): host-backed cache, fastest, fsync needed.
  - `none`: O_DIRECT, bypass host page cache. Often best for qcow2
    on SSD (avoids double-caching).
  - `directsync`: O_DIRECT + WCE off — strongest durability.
  - `unsafe`: ignores guest fsync. Don't.
- **`<driver discard='unmap'/>`** — guest TRIM passes through to
  qcow2 → host filesystem. Reclaims unused clusters in qcow2.
  Recommended for thin-provisioned storage.
- **`<driver io='threads'|'native'|'io_uring'/>`** — backend AIO mode.
  `io_uring` is the modern default on Linux 5.x+; `native` is libaio;
  `threads` is glib threadpool fallback.
- **`<iothread>N</iothread>`** + multiqueue — bind virtio-blk queues
  to an iothread so block I/O doesn't run on the vCPU thread.
  Worthwhile for I/O-heavy workloads; less critical for ROS 2.
- **`num_queues` / `iothread_vq_mapping`** (virtio-blk.c:1487) —
  per-queue iothread binding.

## WCE feature negotiation quirk (virtio-blk.c:1287–1333)
qcow2 + writeback host cache → WCE=1 in config. Guest reads features,
sees `VIRTIO_BLK_F_CONFIG_WCE`, can flip WCE at runtime. If your guest
filesystem is unexpectedly slow, check `cat /sys/block/vda/queue/
write_cache` inside the guest.

# virtio-net

## Files
- `hw/net/virtio-net.c` (≈4358 LOC) — TX/RX queues, vhost-net
  activation, RSS, offloads, MQ.
- `hw/virtio/virtio-net-pci*` — PCI transport wrapper (in `hw/virtio/`).
- `include/hw/virtio/virtio-net.h` — feature bits, struct layout.
- `net/vhost_net.h`, `hw/net/vhost_net.c` — kernel vhost-net glue.

## Mental model
A `<interface type='bridge'><source bridge='br0'/><model
type='virtio-net'/></interface>` becomes:
```
-netdev tap,id=net0,fd=NN,vhost=on,vhostfd=MM
-device virtio-net-pci,netdev=net0,mac=...,bus=...
```
libvirtd opens the tap (and `/dev/vhost-net`) as root, attaches the
tap to br0, and passes both fds to QEMU. The guest's virtio-net driver
talks to the QEMU device model for control-plane (feature negotiation,
config space) and **directly to the kernel vhost-net thread for the
data plane** when `vhost=on` is enabled.

## vhost-net activation (virtio-net.c:282–338)
On `DRIVER_OK`, `virtio_net_vhost_status()` → `vhost_net_start()`.
Required:
- guest negotiated MSI-X (vhost-net needs IRQ delivery via irqfd)
- `vnet_hdr=on` on the tap (so TSO/UFO offload headers ride on the
  ring)
- `vhost=on` set, `/dev/vhost-net` opened (libvirt does this)
If MSI-X is missing, vhost silently falls back to userspace I/O —
*no error in QEMU log* — and you wonder why throughput tanks. Check
`virtio-net.c:780`-area for the warning string.

## Offload features
On by default for virtio-net + vhost-net + tap-vnet_hdr:
- TX: `VIRTIO_NET_F_HOST_TSO4/TSO6`, `HOST_ECN`, `HOST_UFO`
- RX: `VIRTIO_NET_F_GUEST_TSO4/TSO6`, `GUEST_CSUM`, `GUEST_UFO`
- `VIRTIO_NET_F_MQ`, `RSS` for multi-queue load distribution
- `VIRTIO_NET_F_GUEST_ANNOUNCE` — guest sends gratuitous ARP after
  link-up (for live migration; harmless here)

## Implications for ROS 2 + bridged net (FastDDS / CycloneDDS)
- DDS discovery uses **multicast UDP**. QEMU does not filter; the
  Linux bridge does. Multicast frames (dest MAC `01:00:5e:xx:xx:xx`
  for IPv4) are forwarded between bridge ports by default.
- vhost-net offload **does not bypass the bridge**: bridge filtering
  (`net.bridge.bridge-nf-call-iptables`) and ebtables still apply. If
  iptables drops, vhost-net can't help.
- `<model type='virtio-net'/>` + `vhost=on` is the right baseline.
  e1000e default from q35 also works but tops out lower in throughput
  and adds emulation overhead — switch to virtio-net.
- **Latency** with virtio-net + vhost-net + bridge is typically
  10–30 µs end-to-end on a modern laptop. Plenty for PincherX-100
  control rates (≤ 1 kHz).
- **MTU mismatch** between bridge and guest will silently corrupt
  large multicast frames. Verify both sides match (default 1500).

## Bookmarks
- `hw/block/virtio-blk.c:854`   — request handler entry
- `hw/block/virtio-blk.c:1209`  — WCE init from BlockBackend
- `hw/block/virtio-blk.c:1287`  — WCE feature negotiation quirk
- `hw/virtio/virtio-blk-pci.c:43` — ioeventfd default-on
- `hw/net/virtio-net.c:282`     — vhost-net status switch (start/stop)
- `hw/net/virtio-net.c:1497`    — multiqueue/RSS handling
- `include/hw/virtio/virtio-blk.h:37` — VirtIOBlock struct
- `include/hw/virtio/virtio-net.h` — feature flag definitions
