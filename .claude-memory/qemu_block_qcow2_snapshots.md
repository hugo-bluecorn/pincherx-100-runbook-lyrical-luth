---
name: QEMU block layer, qcow2 format, and snapshots — with cross-host shared qcow2 hazards
description: How qcow2 stores snapshots, the difference between internal/external/save-state forms, and the file-locking semantics that determine whether the project's cross-host shared qcow2 plan is safe
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Tree paths valid at `v11.0.0-759-gee7eb612be`. See `qemu_version.md`.
**This file is project-critical** because CLAUDE.md commits to a single
qcow2 image shared between Ubuntu 24.04 and 26.04 host boots. Get the
constraints wrong here and we corrupt the disk.

## Files (qcow2 driver)
- `block/qcow2.c` — main driver: header parse, cluster alloc top-level,
  options. ≈6366 lines.
- `block/qcow2-snapshot.c` — internal snapshots (≈1076 lines). Key
  functions:
  - `qcow2_snapshot_create()` line 637
  - `qcow2_snapshot_goto()`   line 760
  - `qcow2_snapshot_delete()`
  - `qcow2_write_snapshots()` line 271
- `block/qcow2-refcount.c` — refcount table; the magic that lets
  snapshots share clusters via reference-counting. ≈3767 lines.
  - `qcow2_update_snapshot_refcount()` line 1261
  - `alloc_clusters_noref()` line 35
- `block/qcow2-cluster.c` — L1/L2 traversal, COW logic. ≈2558 lines.
- `block/qcow2-cache.c` — L2/refcount block caching. Tuning knobs.
- `block/qcow2-bitmap.c` — persistent dirty bitmaps.
- `block/qcow2-threads.c` — parallel decompression / encryption.
- `block/qcow2.h` — limits (`QCOW_MAX_SNAPSHOTS = 65536`).

## Files (generic block / snapshots)
- `block/snapshot.c` — generic snapshot API; dispatcher to per-driver
  implementations. `bdrv_snapshot_create()` line 216,
  `bdrv_snapshot_goto()` line 236.
- `block/file-posix.c` — POSIX raw-file backend. **The file-lock code
  for qcow2-on-disk lives here.** `raw_open_common()` line 679
  (lock init), `raw_handle_perm_lock()` line 882.
- `qemu-img.c` — `qemu-img snapshot` subcommand at line 3493.
- `migration/savevm.c` — `virsh save` / VM-state serialization.
  `qemu_savevm_state_header()` line 1360.
- `qapi/block-core.json` — QMP commands: `blockdev-snapshot-sync`,
  `blockdev-snapshot`, `blockdev-snapshot-internal-sync`,
  `blockdev-snapshot-delete-internal-sync` (around line 6252).
- `docs/qcow2-cache.txt` — L2/refcount cache tuning math.
- `docs/interop/qcow2.rst` — full format spec (header, snapshot table,
  VM-state placement, feature bits).

## qcow2 format (just enough to be useful)
- File divided into **clusters** (default 64 KiB; configurable
  512 B–2 MiB).
- **Two-level address mapping**: an L1 table (one per image) holds
  pointers to L2 tables; each L2 entry maps a guest cluster offset
  to a host cluster offset + flags (incl. `QCOW_OFLAG_COPIED` bit 63
  meaning refcount==1, so writes don't need COW).
- **Refcount table** mirrors the L1/L2 hierarchy but counts how many
  L1/L2 chains reference each cluster. Snapshots increment refcounts
  on shared clusters; writes after a snapshot trigger COW because the
  refcount is now >1.
- **Cache math** (docs/qcow2-cache.txt): L2 cache covers
  `cache_size * cluster_size / 8` bytes of disk. With 64 KiB clusters
  and the 32 MiB Linux default, that's 256 GiB of fully-cached L2
  mappings — enough for a 60 GiB VM disk many times over.
- **Cluster size choice:** 64 KiB is right for our use. 1 MiB clusters
  reduce L2 cache pressure but increase COW write amplification —
  bad for snapshot-heavy workflows.

## The three "snapshot" things (don't conflate them)

### A. Internal snapshot (qcow2 snapshot table)
- **What:** A new L1 table allocated *inside the same qcow2*.
  Refcounts on shared L2/data clusters bump to 2. Optional VM state
  (CPU+device+RAM) stored in the qcow2's VM-state region.
- **CLI:** `qemu-img snapshot -c name img.qcow2`
- **QMP:** `blockdev-snapshot-internal-sync`
- **virsh:** `virsh snapshot-create-as DOM SNAPNAME` (default, no
  `--disk-only`, with VM running → includes VM state).
- **File layout:** Single qcow2. Snapshot metadata adds <1 MiB per
  snapshot (just the L1 copy + table entry).
- **Cross-host safe?** ✅ **YES.** Lives entirely inside the qcow2;
  survives boot from a different host OS as long as the host cleanly
  shut the VM down first.
- **Code:** `qcow2_snapshot_create()` `block/qcow2-snapshot.c:637`.

### B. External / disk-only snapshot (overlay file)
- **What:** A new qcow2 file is created with the original as its
  *backing file*. Active disk continues on the overlay (COW writes go
  there); reads fall through to the backing file.
- **CLI:** `qemu-img create -f qcow2 -F qcow2 -b base.qcow2
  overlay.qcow2`
- **QMP:** `blockdev-snapshot-sync` (creates overlay) /
  `blockdev-snapshot` (reconnects).
- **virsh:** `virsh snapshot-create-as DOM SNAP --disk-only`.
- **File layout:** Multi-file. `base.qcow2` (frozen) +
  `overlay-snap1.qcow2` (active).
- **Cross-host safe?** ⚠️ **Conditional.** The overlay's backing-file
  pointer is **typically an absolute path**. Both hosts must have the
  base image at the same path, or use relative paths and consistent
  mount points. Easy to break on a dual-boot setup.
- **Code:** `bdrv_snapshot_create()` `block/snapshot.c:216`.

### C. `virsh save` (saved-state file)
- **What:** Serialised VM state — CPU regs, device state, full guest
  RAM — written to a libvirt-managed file (typically
  `/var/lib/libvirt/qemu/save/<domain>.save`). **Disk state not
  included.**
- **CLI under the hood:** QEMU `migrate "exec:..."` / savevm format.
- **Cross-host safe?** 🚨 **NO.** State assumes the same host's
  device tree, IRQ routing, possibly memory layout, and exact QEMU
  build. CLAUDE.md correctly forbids this across host boundaries.
- **Code:** `migration/savevm.c:1360` and surrounding.

## File locking (file-posix.c) — critical for cross-host

QEMU acquires **OFD locks** (`F_OFD_SETLK`) via `fcntl()` on the
backing file when it opens a qcow2. Lock bytes are at well-known
offsets (libvirt also takes byte 0; QEMU uses higher bytes). Code in
`block/file-posix.c:679` (init) and `:882` (perm/lock state).

Behavior:
- **Two QEMU processes on the same host** opening the same file →
  second open fails with `EWOULDBLOCK` ("image is already in use").
- **Two QEMU processes on different host OSes booting the same
  qcow2 file on a shared partition** → OFD locks are *kernel-local
  per OS instance*. Each host's QEMU thinks the image is free. If
  both run simultaneously they will silently corrupt L1/L2 tables
  and the refcount table. Almost certainly unrecoverable.
- **`-drive ... -U` / `force-share=on`** disables locking entirely
  — never use this on the project image.

**Implication for the cross-boot shared qcow2 plan:**
Only one host can be running the VM at a time. This matches
CLAUDE.md's stated constraint. The mitigation is procedural, not
technical: clean shutdown before host reboot, and the partition
must be unmounted/dismounted cleanly so caches flush. Locks alone
will not save us if both hosts boot it concurrently.

## Live snapshots and USB pass-through
- `hcd-xhci.c:3602` defines `vmstate_xhci` covering rings, slots,
  ports — full controller state. A live snapshot freezes this. On
  load, the host USB device may have moved on (timed out, reset,
  unplugged), causing in-flight transfer mismatches.
- **Safe:** disk-only snapshot while USB attached (no VM state
  saved), or detach `<hostdev>` before any snapshot that includes
  VM state.

## qemu-img cheatsheet
- `qemu-img create -f qcow2 -o cluster_size=65536 IMG SIZE`
- `qemu-img info IMG` — shows virtual/disk size, cluster size,
  backing file, snapshot list summary.
- `qemu-img snapshot -l IMG` — list snapshots.
- `qemu-img snapshot -c NAME IMG` — create internal.
- `qemu-img snapshot -a NAME IMG` — apply (revert).
- `qemu-img snapshot -d NAME IMG` — delete.
- `qemu-img check IMG` — refcount verification + cluster leak scan.
  Run after any unclean shutdown.
- `qemu-img convert -O qcow2 -p SRC DST` — copy/repack image.
- `qemu-img rebase -b NEWBASE IMG` — move overlay's backing.
  Add `-u` to skip the consistency check (fast but trust-required).
- `qemu-img commit IMG` — fold overlay into backing.

## Lazy refcounts
- Optional qcow2v3 compatible feature. Refcount writes deferred
  until close. Faster snapshots; on unclean shutdown leaves a
  "dirty" bit that triggers a refcount rebuild on next open.
- Safe with clean shutdowns. Recommended.

## Gotchas (cross-host specific, prioritized)
1. 🚨 **Concurrent open across host OSes corrupts the image** — OFD
   locks are per-kernel. Procedurally guarantee one host at a time.
2. ⚠️ **Disk-only snapshots break on dual-boot** unless backing-file
   paths are identical on both hosts. Use internal snapshots
   instead — they survive cross-host boot.
3. 🚨 **`virsh save` files do not transfer between hosts** — VM
   state is host-specific. Use clean `virsh shutdown` before
   rebooting between hosts.
4. ⚠️ **Live snapshot with USB pass-through** — detach U2D2 first
   (or use disk-only).
5. ⚠️ **Cluster size of an existing image is fixed** — chosen at
   `qemu-img create`. Default 64 KiB is what we want; don't change.
6. ⚠️ **Backing file path is absolute by default** — if we ever do
   external snapshots, set `-F qcow2` and consider relative paths
   + `qemu-img rebase -u` to fix paths cross-host.

## Bookmarks
- `block/qcow2-snapshot.c:637`  — snapshot create
- `block/qcow2-snapshot.c:760`  — snapshot goto
- `block/qcow2-snapshot.c:271`  — snapshot table write
- `block/qcow2-refcount.c:1261` — snapshot refcount update
- `block/qcow2-refcount.c:35`   — cluster allocation
- `block/file-posix.c:679`      — OFD lock init (THIS one matters cross-host)
- `block/file-posix.c:882`      — perm/lock state machine
- `block/snapshot.c:216`        — generic snapshot dispatcher
- `migration/savevm.c:1360`     — virsh save backend
- `qemu-img.c:3493`             — `qemu-img snapshot` subcmd
- `docs/interop/qcow2.rst`      — format spec (read end-to-end once)
- `docs/qcow2-cache.txt`        — cache tuning math
