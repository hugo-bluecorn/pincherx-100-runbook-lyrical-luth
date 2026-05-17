---
name: QEMU repository top-level structural map
description: One-line purpose for each top-level directory in the QEMU source tree, tagged by project relevance
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Local tree: `/home/hugo-bluecorn/robots/pincherx_100/git/qemu`
Indexed at `v11.0.0-759-gee7eb612be` (master). See `qemu_version.md` for the
exact commit.

Tags: `[T1]` deep-indexed for this project, `[T2]` shallow/structural only,
`[skip]` not relevant to PincherX-100 / Ubuntu-22.04-guest / x86_64 host.

## Build / config / packaging
- `configure`, `Makefile`, `meson.build`, `meson_options.txt`, `Kconfig*` —
  build system entry points. Upstream uses meson for the actual build;
  `configure` is a wrapper.  [T2]
- `scripts/`, `python/`, `pyvenv/`, `pythondeps.toml` — build-time tooling
  written in Python.  [T2]
- `subprojects/` — vendored deps (DTC, keycodemapdb, slirp, etc.).  [T2]
- `linux-headers/` — kernel UAPI snapshot QEMU compiles against
  (`linux/kvm.h` etc.). Useful when looking up KVM ioctl numbers.  [T2]
- `pc-bios/` — prebuilt firmware blobs (SeaBIOS, EDK2/OVMF, vgabios) shipped
  with QEMU. `OVMF` is the UEFI firmware libvirt picks for q35.  [T2]
- `roms/` — source for those firmwares + their build glue.  [T2]
- `pyvenv/`, `tests/`, `po/` (i18n), `gitdm.config`, `clippy.toml` —
  development metadata.  [T2 / skip]
- `rust/`, `ebpf/`, `contrib/`, `docs/sphinx*/`, `qemu.nsi`, `qemu.sasl` —
  niche/peripheral.  [skip]

## Top-level translation units (host-side)
- `system/` — system-emulation main loops, `vl.c` historically lived here.
  Entry to "QEMU as full-system emulator".  [T2]
- `linux-user/`, `bsd-user/`, `common-user/` — user-mode emulation
  (run a foreign-arch binary on host). Not used here.  [skip]
- `os-posix.c`, `os-win32.c`, `os-wasm.c` — host OS abstraction.  [T2]

## Accelerators
- `accel/` — pluggable accelerator backends. Subdirs: `kvm/` (Linux,
  what we use), `tcg/` (software emulation, fallback), `hvf/` (macOS),
  `whpx/` (Windows), `xen/`, `mshv/`, `nitro/`, `qtest/` (test harness).
  KVM is `[T1]`; the rest are `[skip]` for us. See `qemu_kvm_accel.md`.

## Hardware models (the giant `hw/` tree)
- `hw/usb/` — USB host controllers + emulated devices + host pass-through.
  See `qemu_usb_passthrough.md`.  [T1]
- `hw/virtio/` — virtio transport (PCI, MMIO) wrappers; per-device logic
  lives in `hw/block/`, `hw/net/`, etc.  [T1 — see virtio memory]
- `hw/block/` — virtio-blk, scsi-block, NVMe emulation, etc.  [T1 partial]
- `hw/net/` — virtio-net, e1000e, vmxnet3, etc.  [T1 partial]
- `hw/i386/` — x86 machine types (`pc_q35.c`, `pc_piix.c`). Where
  `-M q35`/`-M pc` are registered. Defaults like `default_nic` set here. [T1]
- `hw/pci*`, `hw/pci-host/`, `hw/pci-bridge/`, `hw/cxl/` — PCIe topology
  glue.  [T2]
- `hw/scsi/`, `hw/ide/`, `hw/nvme/`, `hw/ufs/`, `hw/sd/`, `hw/cxl/`,
  `hw/9pfs/`, `hw/fsi/` — storage backends; only virtio-blk used here. [T2]
- `hw/display/`, `hw/audio/`, `hw/input/`, `hw/sensor/`, `hw/timer/`,
  `hw/rtc/`, `hw/intc/` (interrupt controllers — APIC etc.)  [T2]
- `hw/vfio/`, `hw/vfio-user/` — PCI pass-through via VFIO. Not used for
  USB; would matter only if we did GPU/NIC passthrough later.  [T2]
- `hw/{arm,riscv,ppc,sparc,sparc64,mips,microblaze,m68k,sh4,xtensa,
  alpha,hppa,or1k,rx,s390x,loongarch,tricore,avr,nubus,xen,xenpv,
  vmapple,nitro,remote,nvram,smbios,acpi,...}` — non-x86 platforms or
  niche devices.  [skip]

## Block layer
- `block/` — generic block layer + format drivers (qcow2, raw, qcow,
  vmdk, vhdx, parallels, ...). qcow2 is `[T1]`. `block.c`, `blockdev.c`,
  `blockjob.c` at top level are the public API. See
  `qemu_block_qcow2_snapshots.md`.

## Networking
- `net/` — netdev backends: tap, bridge helper, slirp, socket, vde,
  vhost-user, vhost-vdpa, netmap, af-xdp. tap+bridge is `[T1]`. See
  `qemu_networking_tap_bridge.md`.
- `qemu-bridge-helper.c` (top-level file, not in `net/`) — the SUID
  helper invoked when an unprivileged QEMU adds a tap to a bridge.  [T1]

## VM lifecycle / migration
- `migration/` — live migration + savevm framework. `savevm.c` is the
  backend for `virsh save` and internal-snapshot VM-state serialization.
  Critical for "why `virsh save` files don't transfer between hosts".  [T1]
- `replay/` — record/replay (deterministic execution).  [skip]

## Monitor / management interfaces
- `monitor/` — HMP (human) and QMP (machine) monitor plumbing.  [T2]
- `qapi/` — JSON schema for QMP, code-generated into C. `block-core.json`,
  `net.json` are referenced when looking up snapshot/netdev semantics.  [T2]
- `qobject/`, `qom/` — QEMU Object Model + dynamic types.  [T2]
- `hmp-commands*.hx`, `qemu-options.hx` — mixed C+RST sources for the
  `-help` text and man page. **`qemu-options.hx` is the canonical source
  for valid CLI flags**.  [T1]

## Storage tools (top-level)
- `qemu-img.c` — image manipulation (create/convert/snapshot/check/rebase).
  `[T1]` — we will use this directly.
- `qemu-nbd.c` — NBD server fronting a block image.  [T2]
- `qemu-io.c` — low-level block I/O debugger.  [T2]
- `storage-daemon/` — out-of-process block layer.  [T2]
- `nbd/`, `scsi/`, `chardev/`, `ui/` (SPICE/VNC/GTK), `audio/` — backends
  + frontends.  [T2]

## Misc
- `gdbstub/` — gdbserver in QEMU for in-guest debugging.  [T2]
- `qga/` — QEMU Guest Agent source (runs *inside* the guest as a separate
  binary).  [T2]
- `crypto/`, `authz/`, `io/`, `util/`, `trace/`, `qom/`, `qobject/`,
  `stubs/`, `disas/`, `dump/`, `fpu/`, `fsdev/`, `host/`, `include/`,
  `libdecnumber/`, `tcg/`, `tools/`, `target/` (per-arch CPU emulation),
  `target-info*.c`, `module-common.c`, `replication.c`, `iothread.c`,
  `job*.c`, `cpu-*.c`, `page-vary*.c` — common infrastructure / arch
  emulation. Mostly skip; consult on demand.
- `docs/` — documentation tree. See `qemu_docs_index.md`.

## How to use this map
- For a topic: jump to its dedicated memory file (named `qemu_*.md`).
- For "where would feature X live?": grep this file for keywords first,
  then `git grep` inside the matching directory.
- Top-level entry to assemble a CLI flag's full picture: read
  `qemu-options.hx` for the syntax, then the device's `hw/.../...c` for
  the implementation.
