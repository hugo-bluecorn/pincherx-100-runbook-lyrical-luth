---
name: Host install state (Kubuntu 26.04 Resolute) — Phase 1 complete 2026-05-17
description: Concrete state of host packages, kernel modules, /dev/kvm, group membership, libvirt daemons, DRI render-node assignment, and per-partition identifiers on the Lyrical fork's Kubuntu 26.04 Resolute host. Phase 1 complete 2026-05-17 — install + group adds + post-logout/login verify gate all PASS.
metadata:
  type: project
---

Captured 2026-05-17 across Phase 1 of the Lyrical fork. Inventory ran at the
start; package install (Step 2b) and group adds (Steps 3 + 9) followed; the
final read-only verify gate (Steps 4-7 + 10) ran post-logout/login and passed.
File replaces the parent Humble project's host-install-state memory (Kubuntu
24.04 Noble specifics, which do **not** apply here).

## Identification

- **Distro**: Ubuntu 26.04 LTS, codename `resolute`. Confirmed via `lsb_release -a`.
- **Kernel**: `7.0.0-15-generic` (Ubuntu build, PREEMPT_DYNAMIC, x86_64), built `Wed Apr 22 16:06:43 UTC 2026`.
- **Hostname**: `bluecorn`. (Note: the Noble partition's hostname is `westmalle` per [[project_host_hardware]] — both partitions live on the same Dell Precision 3581 laptop.)
- **Primary user**: `hugo`. (Note: the Noble partition's primary user is `hugo-bluecorn` — memories that reference `/home/hugo-bluecorn/...` paths describe the Noble layout. The Resolute layout is `/home/hugo/...`. Project working dir on Resolute: `/home/hugo/robots/trossen/PincherX-100/git/pincherx-100-runbook-lyrical-luth/`.)

## CPU virtualization (Phase 1 Step 1 — PASS)

- `egrep -c '(vmx|svm)' /proc/cpuinfo` → **40** (20 logical cores × 2 cpuinfo lines per core that mention vmx).
- `lscpu | grep Virtualization` → `Virtualization: VT-x`.
- Intel VT-x enabled in firmware. No BIOS change needed.

## KVM kernel modules (Phase 1 Step 4 — already PASS at boot)

```
kvm_intel             552960  0
kvm                  1527808  1 kvm_intel
```

Both modules **auto-loaded at boot** on Resolute, even before any QEMU userspace is installed. Modern Linux autoloads `kvm_intel` when VT-x is detected and CPU flags expose it. No `modprobe` needed.

## /dev/kvm (Phase 1 Step 4 — present)

```
crw-rw----+ 1 root kvm 10, 232 May 17 13:07 /dev/kvm
```

- Mode `0660`, owner `root:kvm`. The trailing `+` indicates a POSIX ACL is set (Resolute's default; typically grants the active console user access).
- Group `kvm` exists. Phase 1 Step 3 will add user `hugo` to it.

## QEMU/libvirt package state — installed via Step 2b (2026-05-17)

Pre-Step-2b state was zero stack present (fresh-from-ISO Resolute). Post-Step-2b, 100 packages installed (45.6 MB download, 214 MB on disk), no errors. Key versions captured from the install log:

- `qemu-system-x86` → **`1:10.2.1+ds-1ubuntu3`** (QEMU 10.2.1)
- `qemu-system-gui`, `qemu-system-modules-opengl`, `qemu-system-modules-spice`, `qemu-system-common`, `qemu-system-data`, `qemu-utils`, `qemu-block-extra` → all `1:10.2.1+ds-1ubuntu3`
- `libvirt-daemon-system` and all `libvirt-daemon-*` + `libvirt-clients`, `libvirt0`, `libvirt-common` → **`12.0.0-1ubuntu5`** (libvirt 12.0.0)
- `libvirglrenderer1` → **`1.2.0-2ubuntu2`** (SONAME unchanged from Noble — verified via `packages.ubuntu.com/resolute/libvirglrenderer1`)
- `ovmf`, `ovmf-amdsev`, `ovmf-generic`, `ovmf-inteltdx` → **`2025.11-3ubuntu7`**
- `virt-manager`, `virt-install`, `virtinst` → `1:5.1.0-1`
- `cpu-checker` → `0.7-1.4build1`
- `seabios` → `1.17.0-1ubuntu1`
- `swtpm`, `swtpm-tools` → `0.10.1+ds-1ubuntu3`

Postinst side-effects observed:
- `qemu-kvm.service` systemd unit installed (an init helper from `qemu-system-common`, not the obsolete `qemu-kvm` binary).
- `virgl-server` userspace pulled in as a transitive dependency.
- `libvirt-daemon-config-network` postinst ran "Enabling libvirt default network" — `default` NAT pre-configured at install time (unverified pending logout/login).

**`virt-viewer` and `libguestfs-tools` are deliberately NOT installed** — per the curated Suggested-packages decision in Phase 1 Step 2c (recommended for future install but not required for Phase 1 verification or Phase 2 baseline boot). User opted to defer 2026-05-17.

## Group memberships and libvirt-qemu state — Phase 1 Steps 3 + 9 complete (2026-05-17)

Post-install, post-group-adds state:

- **`libvirt` group**: GID 974. Created at install time. `hugo` was **auto-added by `libvirt-daemon-common` postinst** — a Resolute behaviour change vs Noble (Noble required explicit `adduser`). This means Phase 1 Step 3's `adduser $USER libvirt` is a no-op on Resolute; only the `kvm` half needs to be done manually.
- **`kvm` group**: GID 991. Post-Step-3 members: `libvirt-qemu, hugo`. Verified via `getent group kvm`.
- **`render` group**: GID 990. Pre-existed (created by some prior desktop component). Post-Step-9 members include `libvirt-qemu`.
- **`libvirt-qemu` user**: UID/GID **64055**. Created by `libvirt-daemon-driver-qemu` postinst. Post-Step-9 supplementary groups: `64055(libvirt-qemu),991(kvm),990(render)` — verified via `id libvirt-qemu`.
- **`hugo`'s shell groups propagated post-logout/login (2026-05-17)**: `groups` now prints `hugo adm cdrom sudo dip plugdev lpadmin libvirt nordvpn sambashare kvm` — `kvm` and `libvirt` both present in the desktop-session-derived shells. `virsh` connects to `qemu:///system` without sudo.

## libvirt daemon state — socket-activated (libvirt 12.x default)

- `libvirtd.service` → `inactive` + `enabled` (CORRECT on Resolute). Service is dormant until first connection to `/var/run/libvirt/libvirt-sock`, then systemd activates it. This is a behaviour shift from Noble (where libvirtd typically ran continuously after install). The Phase 1 Step 2b verify gate in the runbook was updated to accept this: `is-enabled` should print `enabled`; `is-active libvirtd` may print either `active` or `inactive`; `is-active libvirtd.socket` is the more useful check.
- `libvirtd.socket` enablement verified by postinst symlink: `/etc/systemd/system/sockets.target.wants/libvirtd.socket → /usr/lib/systemd/system/libvirtd.socket`.

## DRI render-node assignment

On Resolute boot `7.0.0-15-generic` with NVIDIA proprietary driver
`595.58.03` loaded, render-node enumeration **matches Noble — no
inversion**:

| Device | DRI primary | DRI render node |
|---|---|---|
| **Intel iGPU** at `00:02.0` (Iris Xe, Raptor Lake-P) | `card1` | **`renderD128`** |
| **NVIDIA dGPU** at `01:00.0` (RTX 2000 Ada) | `card2` | **`renderD129`** |

Verified by-path 2026-05-17 evening, post-NVIDIA-driver-install:
```
pci-0000:00:02.0-card   -> ../card1
pci-0000:00:02.0-render -> ../renderD128    # iGPU
pci-0000:01:00.0-card   -> ../card2
pci-0000:01:00.0-render -> ../renderD129    # dGPU
```

History: an earlier Phase-1 measurement claimed Resolute inverted the
order (iGPU → `renderD129`), and several memos + the canonical VM XML's
inline comment carried that narrative forward. The pre-NVIDIA pre-flight
(Step 1 of Phase 2) already contradicted it (`card1 = iGPU` under
`nouveau`); the post-NVIDIA re-check above confirms numbering is stable
across the `nouveau → nvidia` driver flip too. The earlier inversion
capture was almost certainly an observation error — not a kernel-version
regression.

**Implication for Phase 2**: `vm/pincherx-100-dev.xml` and
`vm/pincherx-100-dev-install.xml` both pin
`<gl rendernode='/dev/dri/by-path/pci-0000:00:02.0-render'/>`. That
symlink resolves to the iGPU's render node by PCI address and is robust
against any future renumbering. **No XML edit needed before Phase 2
Step 4a.** The XML inline comment block (which still claims an observed
inversion) gets corrected separately.

## Watch-outs surfaced by the inventory

- **`nordvpn` group present**: NordVPN client is installed. If its kill-switch / "internet-kill" feature is active, it can block libvirt's `virbr0` NAT egress to the WAN even though libvirt thinks the network is up. Phase 2 verification step (guest reaches Internet via virbr0) will catch this — if guest has no DNS / no apt access, check NordVPN settings before debugging libvirt.
- **Hostname / username discrepancy with Noble**: any cross-partition operation (qcow2 share, NFS, scp) must use `/home/hugo/...` on Resolute, NOT `/home/hugo-bluecorn/...`. The Noble cross-host hazard note in `reference/cross-host-shared-qcow2.md` applies and is reinforced.

## Final verify gate — post-logout/login, 2026-05-17 (Phase 1 Steps 4-7 + 10)

All gate commands run as `hugo` from a fresh login shell. No sudo required for any read-only check.

- **`kvm-ok`** →
  ```
  INFO: /dev/kvm exists
  KVM acceleration can be used
  ```
- **`virt-host-validate qemu`** → every hardware/KVM/cgroup/IOMMU/secure-guest check PASSed; two WARNs, both expected and benign on this host (triaged below).
- **`lsmod | grep vhost_net`** → empty. **Not a regression**: on Resolute the module is built as `vhost_net.ko.zst` (`modinfo vhost_net` confirms), the device node `/dev/vhost-net` (`crw-rw---- root:kvm 10:238`) is created on demand via the `devname:vhost-net` udev alias, and the module autoloads on first open by a libvirtd-spawned tap. `virt-host-validate` PASSed the `/dev/vhost-net` check, which is the operative thing. Phase 2 will be the first place `lsmod` shows it loaded.
- **`virsh net-list --all`** →
  ```
   Name      State    Autostart   Persistent
  --------------------------------------------
   default   active   yes         yes
  ```
- **`qemu-system-x86_64 --display help`** → backends listed: `none`, `gtk`, `sdl`, `egl-headless`, `curses`, `spice-app`, `dbus`. Both `gtk` (for virt-manager-style direct display) and `spice-app` (libvirt's default) present.
- **`id libvirt-qemu`** → `uid=64055(libvirt-qemu) gid=64055(libvirt-qemu) groups=64055(libvirt-qemu),991(kvm),990(render)`. Survived the libvirtd restart at end of Step 9.
- **`groups`** (Step 10 precondition): `hugo adm cdrom sudo dip plugdev lpadmin libvirt nordvpn sambashare kvm` — `kvm` and `libvirt` both present in the login shell, confirming logout/login propagated the Step 3 group adds.

### `virt-host-validate` WARN triage

1. **`Checking for cgroup 'devices' controller support : WARN`** — benign. Already documented in the runbook's Step 5 (cgroup v2 unified hierarchy uses eBPF for device access control; the legacy v1 `devices` controller libvirt is asking about does not exist on Resolute by design). Not actionable.
2. **`Checking for secure guest support : WARN (None of SEV, SEV-ES, SEV-SNP, TDX available)`** — benign. Intel Raptor Lake-P has neither AMD SEV (wrong vendor) nor Intel TDX (different SKU); this project does not use confidential-computing extensions. Already documented in the runbook's Step 5.

Notably **no new Resolute-libvirt-12.x WARNs surfaced** — the runbook's preemptive triage of the three legacy WARN categories (cgroup-devices, secure-guest, IOMMU-unknown) covers everything we hit. The IOMMU check PASSed outright (firmware exposes DMAR), so the third runbook entry was unneeded here.

## Phase 1 step-by-step state — all steps complete (2026-05-17)

| Step | State | Notes |
|---|---|---|
| 1. CPU virt check | ✓ PASS | VT-x active, no firmware change needed |
| 2a. Inventory | ✓ done | initial state captured in earlier revision of this file |
| 2b. Install stack | ✓ done | 100 packages, libvirt 12.0.0, qemu 10.2.1, ovmf 2025.11 |
| 2c. Suggested packages | ✓ decided | virt-viewer + libguestfs-tools deferred (not blocking Phase 1) |
| 3. User groups (hugo) | ✓ done + propagated | hugo in libvirt (auto by postinst) + kvm (manual); logout/login confirmed groups in login shell |
| 4. kvm-ok | ✓ PASS | "KVM acceleration can be used" |
| 5. virt-host-validate | ✓ PASS | all hardware checks PASS; 2 benign WARNs (cgroup-devices, secure-guest) triaged above |
| 6. vhost_net | ✓ PASS | module modular, `/dev/vhost-net` present via udev alias; will load on first guest tap (Phase 2) |
| 7. default NAT | ✓ PASS | `default` active + autostart + persistent |
| 8. GTK/GL display | ✓ PASS | `qemu-system-x86_64 --display help` shows `gtk` + `spice-app` + `egl-headless` |
| 9. libvirt-qemu in render | ✓ done | `id libvirt-qemu` → groups `64055,991(kvm),990(render)`; survived libvirtd restart |
| 10. virt-manager smoke | not run | optional check; deferred — `virsh`'s no-sudo connect to `qemu:///system` already proves the auth path |

**Phase 1 status**: complete. Ready to commit `runbook/01-host-preparation.md` + this file + handover + hardware update, then move to Phase 2.

## When this file gets updated again

This file is now Phase 1's terminal state. Future updates: only if Phase 2's first VM-start uncovers a host-side regression that traces back to a Phase-1 decision (group membership, render-node assignment, libvirt config). If Phase 2 ever hits an `eglInitialize failed` / `EGL_NOT_INITIALIZED` symptom, debug paths are (in order): (1) confirm `/dev/dri/by-path/pci-0000:00:02.0-render` still resolves to the iGPU's render node, (2) confirm `libvirt-qemu` is in the `render` group, (3) check virgl in the guest. After Phase 2 lands, [[project_state_session_handover]] is the right place to record the new state.
