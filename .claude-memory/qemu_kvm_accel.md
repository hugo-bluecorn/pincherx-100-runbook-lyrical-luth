---
name: QEMU KVM accelerator backend
description: How `-accel kvm` plugs into QEMU; vCPU thread model; knobs that matter for a desktop laptop guest
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Tree paths valid at `v11.0.0-759-gee7eb612be`. See `qemu_version.md`.
Depth target: API surface only — KVM kernel internals are out of scope
(see project decision in conversation 2026-05-09).

## Files
- `accel/kvm/kvm-all.c` — the whole KVM userspace driver (≈4800 LOC).
  VM creation, vCPU loop, memory slots, dirty ring, irqchip, ioctl
  dispatch.
- `accel/kvm/kvm-accel-ops.c` — `kvm_cpu_exec()` and the vCPU thread
  start/stop/reset hooks plugged into `accel-ops`.
- `accel/kvm/kvm-cpus.h` — vCPU thread declarations.
- `accel/accel-common.c`, `accel/accel-system.c` — generic accelerator
  selection / registration; routes `-accel kvm` to the kvm backend.
- `include/system/kvm.h`, `include/system/kvm_int.h` — public + private
  API. `KVMState` is at `kvm_int.h:104`.
- `linux-headers/linux/kvm.h` — the UAPI snapshot QEMU compiles
  against (KVM_CREATE_VM, KVM_RUN, KVM_IRQFD, etc. ioctl numbers).

## How `-accel kvm` flows
1. Startup parses `-machine accel=kvm` (or legacy `-enable-kvm` /
   `-accel kvm`). The accelerator class registers and is chosen.
2. `kvm_init()` opens `/dev/kvm` (line ≈2683 area) → ioctl
   `KVM_CREATE_VM` → vmfd stored in `KVMState`.
3. Per-vCPU thread is spawned by `accel/kvm/kvm-accel-ops.c`; each
   thread issues `KVM_CREATE_VCPU` and mmaps the per-vCPU `kvm_run`
   page (and dirty ring if enabled).
4. The vCPU thread enters `kvm_cpu_exec()` which loops on `KVM_RUN`
   (line ≈3476). KVM returns on every VM exit; QEMU dispatches by
   `run->exit_reason`.
5. **Exit dispatch (3520–3617):**
   - `KVM_EXIT_IO` → PIO → `address_space_io` → device emulation
   - `KVM_EXIT_MMIO` → `address_space_rw()` on `address_space_memory`
   - `KVM_EXIT_DIRTY_RING_FULL` → reaper under BQL
   - `KVM_EXIT_INTERNAL_ERROR` → bug or unhandled instruction
   - `KVM_EXIT_SYSTEM_EVENT` → guest-issued shutdown/reset/crash
6. **ioeventfd / irqfd** (1519–1564, 2491) bypass the trap-to-QEMU
   path: virtio queue notifications and MSI delivery happen entirely
   in-kernel. Critical for performance — without these, every virtio
   kick would be a VM exit.

## Per-vCPU thread model
- One host pthread per guest vCPU. `KVM_RUN` blocks the thread in
  kernel until exit.
- BQL (Big QEMU Lock) is **dropped** around `KVM_RUN`. MMIO/PIO trap
  handlers re-acquire it. This is what allows multi-vCPU guests to
  scale.
- Thread affinity is set by libvirt via cgroups (`<cputune>`/cpuset).

## Knobs that matter for our project (Ubuntu 22.04 guest, 4 vCPU, 8 GB)
- **`-cpu host`** — exposes all host CPU features to the guest (best
  perf, breaks live migration to a different CPU model — fine here,
  we don't migrate). Libvirt `<cpu mode='host-passthrough'/>`.
- **`-accel kvm,kernel-irqchip=on|split|off`** (kvm-all.c:4309)
  - `on` (default): full in-kernel APIC. Best latency, larger
    kernel attack surface.
  - `split`: LAPIC + IOAPIC split between kernel and userspace.
    Recommended for SMM/secure-boot setups; small latency cost.
  - `off`: everything in userspace. Don't use.
- **`-accel kvm,dirty-ring-size=N`** (kvm-all.c:4321)
  - 0 (default): use bitmap dirty tracking.
  - 4096+: use per-vCPU ring; better at scale, irrelevant for an
    8 GB desktop guest. Leave at 0 unless we hit migration issues.
- **`-accel kvm,kvm-shadow-mem=N`** — deprecated on modern Intel/AMD
  with NPT/EPT. Don't tune.
- **`halt_poll_ns`** is a *kernel module parameter* (`/sys/module/kvm/
  parameters/halt_poll_ns`), not a QEMU flag. Higher = lower wakeup
  latency, more idle CPU burn. Default is fine for ROS 2 control rates.
- **`<features><kvm><hidden state='on'/></kvm></features>`** in
  libvirt — only relevant for hiding KVM-ness from anti-VM software,
  not us.

## ioeventfd / irqfd — why they matter
For a virtio-blk write under load, the guest's queue notification
becomes a single `eventfd_signal` to a vhost-net or QEMU iothread —
*no VM exit*. Without these, every queue kick traps. They are enabled
by default for virtio devices via `DEFINE_PROP_BIT("ioeventfd", ...,
true)` at `hw/virtio/virtio-blk-pci.c:43`. If you ever see horrible
virtio perf, check that ioeventfd hasn't been disabled.

## Verification commands (host)
- `kvm-ok` (from `cpu-checker` package) — verifies BIOS virt extension
  is enabled and `/dev/kvm` is accessible.
- `lsmod | grep kvm` — should show `kvm_intel` or `kvm_amd`.
- `ls -l /dev/kvm` — group `kvm`, mode `660`. User must be in the
  `kvm` group (added in CLAUDE.md phase 1).
- Inside guest: `dmesg | grep -i kvm` will show `KVM clocksource`
  registration if running under KVM.

## Gotchas
1. **Nested virt** is *off* by default in Ubuntu's `kvm_intel`/
   `kvm_amd` modules. Not needed for us, but if a future test ever
   wants nested KVM: set `options kvm-intel nested=Y` in
   `/etc/modprobe.d/kvm.conf`, reload module.
2. **Coalesced MMIO** — QEMU registers coalesced MMIO zones with KVM
   (`kvm-all.c:1375, 1409`) so e.g. graphics flushes don't trap on
   every write. Disable only if debugging.
3. **`-machine accel=kvm:tcg`** — fallback chain. If KVM init fails
   (no `/dev/kvm`, no virt support), QEMU silently falls back to TCG
   software emulation, which is ~10× slower. Always check `dmesg`
   inside the guest for `kvm-clock` to confirm KVM is actually active.

## Bookmarks
- `accel/kvm/kvm-all.c:476`   — `KVM_CREATE_VCPU`
- `accel/kvm/kvm-all.c:2683`  — `KVM_CREATE_VM`
- `accel/kvm/kvm-all.c:3476`  — vCPU `KVM_RUN` loop
- `accel/kvm/kvm-all.c:3520`  — exit-reason dispatch
- `accel/kvm/kvm-all.c:4309`  — kernel-irqchip property
- `accel/kvm/kvm-all.c:4321`  — dirty-ring-size property
- `include/system/kvm_int.h:104` — `KVMState` struct
- `hw/virtio/virtio-blk-pci.c:43` — ioeventfd default-on for virtio
