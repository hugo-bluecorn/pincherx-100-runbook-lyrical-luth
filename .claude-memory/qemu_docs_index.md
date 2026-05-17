---
name: Pointer index into the QEMU docs/ tree
description: Which pages in QEMU's docs/ tree to read for which questions, prioritized by project relevance
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Tree paths valid at `v11.0.0-759-gee7eb612be`. See `qemu_version.md`.
The `docs/` tree is built with Sphinx; the published version lives at
https://www.qemu.org/docs/master/ but the local source is what we
should read for our pinned commit.

## docs/system/ — user-facing system emulation
**HIGH relevance:**
- `docs/system/invocation.rst` — master invocation doc; pulls help
  from `qemu-options.hx`. Read alongside `qemu-options.hx` itself
  for the full picture.
- `docs/system/devices/net.rst` — TAP, user-mode, passt, socket,
  vde. Documents `/dev/net/tun` requirements and bridge setup.
- `docs/system/devices/usb.rst` — USB controller selection
  (recommends `qemu-xhci` for 3.0), pass-through syntax. Lines
  160–164 are the canonical pass-through docs.
- `docs/system/images.rst` — disk image formats; qcow2 caveats and
  basic snapshot semantics.
- `docs/system/target-i386.rst` — x86 specifics, machine type
  comparison (pc vs q35), CPU model recommendations.

**MEDIUM:**
- `docs/system/qemu-manpage.rst` — full man page, generated.
- `docs/system/cpu-models-x86*.rst` — CPU feature negotiation.
- `docs/system/devices/virtio-pmem.rst` etc. — per-device docs;
  consult on demand.
- `docs/system/introduction.rst`, `docs/system/quickstart.rst` —
  general orientation, low signal once you know the basics.

**LOW for us (skip unless needed):**
- All `docs/system/{arm,riscv,ppc,s390x,...}/` directories — non-x86.
- `docs/system/secrets.rst`, `docs/system/security.rst` — only if
  hardening matters.
- `docs/system/multi-process.rst`, `docs/system/replay.rst` — niche.

## docs/interop/ — interfaces other tools consume
**HIGH:**
- `docs/interop/qcow2.rst` — full qcow2 format spec. Read end-to-end
  once. Authoritative for understanding header, snapshot table, VM
  state placement.
- `docs/interop/qemu-ga.rst` — QEMU Guest Agent (the in-guest
  helper that lets `virsh shutdown`, `virsh fsfreeze`, etc. work
  cleanly). We want this installed in the guest.
- `docs/interop/qmp-spec.rst` — QMP machine-readable monitor
  protocol. Libvirt uses it; we may dip in via
  `virsh qemu-monitor-command`.

**MEDIUM:**
- `docs/interop/firmware.json` (and rst) — how libvirt picks OVMF
  variants.
- `docs/interop/live-block-operations.rst` — relevant if we ever do
  live storage migration.
- `docs/interop/parallels.txt`, `docs/interop/vhdx.rst`,
  `docs/interop/vmdk.rst` — other image formats; informational.

**LOW:**
- `docs/interop/vhost-user*.rst`, `docs/interop/vhost-vdpa.rst` —
  out-of-process backends. Not used here.
- `docs/interop/dbus*.rst` — only if running QEMU under systemd
  socket activation.

## docs/devel/ — internals for debugging
**HIGH if hacking on QEMU itself:**
- `docs/devel/qdev-api.rst` — how `-device` and properties work;
  needed if we ever read device source.
- `docs/devel/virtio-backends.rst` — vhost-net handoff, virtio
  feature negotiation.
- `docs/devel/tracing.rst` — how to enable trace events for
  performance debugging. Each subsystem has a `trace-events` file
  (e.g., `net/trace-events`, `block/trace-events`).
- `docs/devel/docs.rst` — explains the `.hx` mixed-format files.

**MEDIUM:**
- `docs/devel/qom.rst` — QEMU Object Model.
- `docs/devel/index-internals.rst` — sitemap of internals docs.
- `docs/devel/migration/` — live migration internals.

**LOW:** the rest, on demand.

## docs/specs/ — hardware specs
Mostly low-relevance; consult when debugging specific device
behavior. The two that occasionally matter:
- `docs/specs/virtio-*.rst` — virtio device specs.
- `docs/specs/pci-ids.rst` — vendor/device IDs we'd reference.

## Top-level docs (loose `.txt` and `.rst`)
- `docs/qcow2-cache.txt` — L2/refcount cache tuning math. **Read
  before tuning cache sizes for large images.**
- `docs/bypass-iommu.txt` — only if we do PCI passthrough.
- `docs/multiseat.txt`, `docs/colo-proxy.txt`, `docs/spin/`,
  `docs/igd-assign.txt` — niche; skip.

## How to use this index
- Question first; doc second. For "how do I do X with QEMU?", check
  `docs/system/`. For "what does libvirt expect from QEMU?", check
  `docs/interop/`. For "why does QEMU do this internally?", check
  `docs/devel/`.
- The published Sphinx render at qemu.org is more browsable than the
  raw .rst, but our pinned commit may differ from current master, so
  the local files are the source of truth.
