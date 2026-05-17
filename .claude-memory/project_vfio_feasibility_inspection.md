---
name: VFIO passthrough feasibility — characterization for this host
description: Result of the 2026-05-10 inspection that characterized whether VFIO passthrough of the NVIDIA RTX 2000 Ada is feasible on this Dell Precision 3581. Verdict: feasible, with two manageable wrinkles. Use this when escalating from iGPU+virgl (current decision) to dGPU passthrough.
type: project
originSessionId: bf0ee351-2e16-4cc9-884b-cb14a1afe71e
---
Captured 2026-05-10 after rviz/CUDA-in-guest discussion surfaced VFIO
GPU passthrough as a possible escalation from the iGPU+virgl
architectural decision. **Current path remains iGPU+virgl** (see
`project_graphics_virtio_gpu_virgl.md`); this memo characterizes
what option 2 looks like *when/if* we escalate.

**Verdict: feasible. ~half a day for the happy path; +1–2 h side
quest if MUXless vBIOS bites.**

## Why it's feasible (favorable findings)

- **IOMMU groups are clean.** NVIDIA `01:00.0` alone in IOMMU group 17.
  No other devices. ACS-override patch / kernel hacks NOT needed.
- **IOMMU is already functional** without explicit cmdline. DMAR
  auto-enabled on Linux 6.17. `intel_iommu=on iommu=pt` is best-
  practice for host I/O perf but not required to enable VFIO. **No
  reboot needed to start using VFIO.**
- **Workstation-class card.** RTX 2000 Ada (AD107GLM) is the
  professional/Quadro-equivalent SKU. NVIDIA permits virtualization on
  workstation cards; no Code 43, no vendor-id spoofing, no `kvm=off`
  hack. (NVIDIA driver 465+ dropped Code 43 universally anyway; this
  host is on 590.)
- **No HDMI-audio companion** (Dell disabled `01:00.1` in firmware).
  Simpler hostdev block — pass only `01:00.0`, nothing to pair.
- **Host display fully on iGPU.** All four connectors on `card1`.
  NVIDIA `card2` has zero connectors. Passing dGPU to a VM has zero
  visual impact on host. **Looking Glass not needed** — that's for
  shared-display single-GPU desktops; doesn't apply here.

## The two wrinkles to handle when escalating

1. **MUXless = vBIOS via ACPI `_ROM`.** dGPU isn't wired to a display
   and has no PCIe ROM BAR exposing its vBIOS. Guest's NVIDIA driver
   may fail to init the card if it can't find the firmware. Workaround:
   dump host vBIOS while card is bound to `nvidia`, point libvirt at it
   via `<rom file='/path/to/vbios.rom'/>` in the hostdev block.
   Empirical — RTX 2000 Ada + driver 590 may handle it without help;
   older Pascal/Turing era guides documented this pain on those cards.
   Worst-case 1–2 h side quest, not architecture-changing.

2. **Xorg holds nvidia driver fds even when card is RTD3-suspended.**
   `lsof /dev/nvidia*` shows Xorg with 13 fds across `/dev/nvidia0`,
   `/dev/nvidiactl`, `/dev/nvidia-modeset`. The card itself is asleep
   (`runtime_status: suspended`) but the kernel module is "in use",
   which means `virsh nodedev-detach pci_0000_01_00_0` (or libvirt's
   automatic detach via `managed='yes'`) will likely fail with
   "Device is in use" until those fds release. Standard Dell-Ubuntu
   solution: `prime-select intel` (Dell's Ubuntu utility for the
   Precision line) so nvidia kmods don't auto-load; libvirt detach
   then succeeds. To use NVIDIA on host off-VM: `prime-select on-
   demand` + reboot. Reboot-heavy workflow but workable.

## What option 2 setup looks like on this hardware

1. (Optional best practice) Edit GRUB and add `intel_iommu=on iommu=pt`
   to `GRUB_CMDLINE_LINUX_DEFAULT`; `update-grub`; reboot. **Skip
   without consequence if you accept Translated default-domain mode.**
2. `prime-select intel` to release the dGPU on the host. Reboot.
3. libvirt domain XML: add
   `<hostdev mode='subsystem' type='pci' managed='yes'>` block for
   `0000:01:00.0` with `<driver name='vfio'/>`. Use `managed='yes'` so
   libvirt does the dynamic detach/reattach automatically — **no static
   `vfio-pci.ids=` cmdline binding, no `nvidia` module blacklist, no
   initramfs hacks.** libvirt's documentation (formatdomain.html →
   "Host device assignment") confirms this is the supported path.
4. Inside guest: install NVIDIA driver same as bare-metal. Guest gets
   full GPU + CUDA + NVENC.
5. First boot: if guest NVIDIA driver fails to init (vBIOS issue),
   dump the host vBIOS and add `<rom file='...'/>` to the hostdev
   block. Re-test.
6. Verify rviz / CUDA / NVENC inside the guest.

## Relationship to existing decisions

- **Does NOT replace** `project_graphics_virtio_gpu_virgl.md`.
  iGPU+virgl remains the active architecture until rviz on the actual
  PX-100 URDF + D415 point-cloud workload proves insufficient.
- **Updates** the "deferred to future track" note in the graphics
  decision memo with a now-characterized feasibility assessment.
  When the trigger fires (rviz inadequate / CUDA / Isaac), the path
  forward is documented.
- **Corrects** earlier wrong assumption that this laptop has no
  dedicated GPU. It has an RTX 2000 Ada; we just chose iGPU+virgl as
  the simpler starting point. See `project_host_hardware.md`.

## Sources
- Linux kernel — VFIO driver-api docs:
  https://docs.kernel.org/driver-api/vfio.html
- libvirt — formatdomain.html § Host device assignment:
  https://libvirt.org/formatdomain.html
- libvirt — drvnodedev.html (nodedev / detach-attach):
  https://libvirt.org/drvnodedev.html

(Community guides — Arch Wiki, Gentoo Wiki, Misairu-G gist, Lan Tian
blog, bryansteiner tutorial — were used as signposts during research
but per primary-sources rule are not cited in this artifact. Their
hybrid-laptop specifics were independently verified against this host
via direct inspection.)
