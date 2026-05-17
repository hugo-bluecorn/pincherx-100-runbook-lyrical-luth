---
name: Guest graphics — virtio-gpu + virgl, no GPU passthrough
description: Architectural decision (2026-05-09) to use virtio-gpu with virgl3D for in-guest 3D apps (rviz). No GPU passthrough, no IOMMU, no kernel parameter changes. Per Ubuntu's GPU-virtualisation-with-qemu-kvm doc.
type: project
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
**Decision (2026-05-09):** rviz (and any other 3D-accelerated GUI
ROS 2 tooling) will run **inside the guest**. Guest graphics use
**virtio-gpu with virgl3D**, not GPU passthrough. The architecture
is taken from Ubuntu's [GPU virtualisation with QEMU/KVM][gvk] page.

[gvk]: https://ubuntu.com/server/docs/how-to/graphics/gpu-virtualization-with-qemu-kvm/

**Why this approach (corrected 2026-05-10):**
- rviz's needs for the PincherX-100 are modest — a small 4-DOF URDF,
  joint-state visualization, optional MoveIt plugin scenes. Doesn't
  require native 3D performance to be usable.
- Ubuntu's doc explicitly recommends virtio-gpu + virgl for the case
  where the guest needs in-guest 3D without GPU passthrough:
  *"This will use virgil3d on the host, and guest drivers are needed
  (which are common in Linux since Kernels >= 4.4...)."*
- Ubuntu 22.04's kernel (5.15) and Ubuntu 24.04 host's kernel both
  support virgl out of the box.
- Lower setup complexity than VFIO passthrough; we can boot a
  working VM in Phase 2 and start hardware verification immediately.

**Earlier wrong premise corrected:** A previous version of this
memo said "host laptop has no dedicated GPU configured for
passthrough; it's integrated graphics" and "IOMMU / VT-d setup is
not in place". Both wrong. The host is a Dell Precision 3581 with
an NVIDIA RTX 2000 Ada Generation Laptop GPU and IOMMU is firmware-
enabled and kernel-active. See `project_host_hardware.md` for
ground truth and `project_vfio_feasibility_inspection.md` for the
characterized escalation path. iGPU+virgl was kept as the *initial*
path because it's simpler, not because passthrough was infeasible.

**What it requires (host, Phase 1):**
- `libvirglrenderer1` runtime library (typically pulled in by
  `qemu-kvm`; explicit install is safe).
- Verify QEMU has GTK display backend with GL: `qemu-system-x86_64
  --display help` should list `gtk` and the binary must support
  `gl=on`.

**What it requires (guest, Phase 2 — to be configured in domain XML):**
- `<video><model type='virtio' heads='1'><acceleration accel3d='yes'/></model></video>`
- `<graphics type='spice'><gl enable='yes'/></graphics>`
- `<listen type='none'/>` inside `<graphics>` (no remote SPICE).

QEMU command-line equivalents (libvirt assembles these):
```
-device virtio-vga-gl
-display spice-app,gl=on   # or -display gtk,gl=on for non-spice
-vga none
```

**Deferred — advanced graphics extensions:**
The user has flagged interest in better graphics performance if
the hardware supports it. The 2026-05-10 inspection characterized
the most relevant option:

- **VFIO GPU passthrough of the RTX 2000 Ada** — see
  `project_vfio_feasibility_inspection.md`. Verdict: feasible,
  ~half a day. IOMMU groups clean (dGPU alone in group 17), MUXless
  vBIOS may need a workaround, Xorg-fd-detach handled via `prime-
  select intel`. No host display surgery, no Looking Glass needed
  (host display is fully on iGPU; passing dGPU to VM has zero
  visual impact on host).
- Intel GVT-g mediated devices — Broadwell–Coffee Lake era only,
  deprecated by Intel; not applicable to Raptor Lake.
- NVIDIA vGPU — vendor-licensed; not relevant for this single-
  workstation setup.
- Looking-Glass — N/A on this host (see above).

**Trigger to revisit:** inadequate rviz performance on the actual
PX-100 URDF + D415 workload, addition of CUDA/Isaac/heavy
perception, or explicit user request. Plan when triggered: read
`project_vfio_feasibility_inspection.md` and follow the documented
escalation steps.

**How to apply:**
- Phase 1 runbook lists `libvirglrenderer1` in apt install and adds
  a verification step.
- Phase 2 runbook will produce a libvirt domain XML using the
  virtio-gpu+virgl `<video>` + `<graphics>` configuration above.
- Phase 5 functional verification adds an rviz check alongside the
  bartender demo.
- Defer revisiting passthrough until/unless rviz performance is
  inadequate, or a future phase pulls in CUDA/Isaac/heavy 3D
  workloads. None of those are in the project's stated scope.

**Trade-off accepted:**
- 3D performance is "not as fast as passthrough" per Ubuntu's doc.
  Adequate for rviz; will revisit if it isn't.
