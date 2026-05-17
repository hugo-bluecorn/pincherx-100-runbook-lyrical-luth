---
name: Host laptop hardware (Dell Precision 3581, MUXless hybrid graphics)
description: Concrete hardware inventory of the development laptop — model, CPU, GPUs, display routing topology, IOMMU groups. Captured 2026-05-10 from lspci/lshw/dmidecode/sysfs. Update on hardware changes (rare).
type: project
originSessionId: bf0ee351-2e16-4cc9-884b-cb14a1afe71e
---
Captured 2026-05-10 via `lspci -nn`, `lshw -class display`, `dmidecode`,
`/sys/class/drm/`, `nvidia-smi`. The earlier graphics memory wrongly
asserted "no dedicated GPU"; this file is the corrected hardware ground
truth.

## Identification
- Manufacturer: **Dell Inc.**
- Product: **Precision 3581** (mobile workstation, 2023 generation)
- Hostname **per partition** (the laptop is dual-boot):
  - `westmalle` on Kubuntu 24.04 Noble (Humble project's partition)
  - `bluecorn` on Kubuntu 26.04 Resolute (Lyrical fork's partition — verified 2026-05-17)

## CPU + chipset
- **Intel Raptor Lake-P** (6P + 8E cores)
- Host bridge: 8086:a706
- VT-d / IOMMU: **enabled in firmware, functional in kernel without
  explicit cmdline.** DMAR auto-detected on 6.17 kernel. `dmesg` shows
  `DMAR-IR: Enabled IRQ remapping in x2apic mode` and `iommu: Default
  domain type: Translated`. `intel_iommu=on iommu=pt` is best-practice
  for host I/O perf but not required for VFIO to function.

## GPUs (hybrid, MUXLESS)
- **iGPU**: Intel Iris Xe Graphics (Raptor Lake-P, 8086:a7a0 at
  `00:02.0`). Driver: `i915`. **Drives all displays.** Owns `/dev/fb0`,
  resolution 1920x1080.
- **dGPU**: **NVIDIA RTX 2000 Ada Generation Laptop GPU** (`AD107GLM`,
  10de:28b8 at `01:00.0`). Workstation-class card. Driver: `nvidia`
  590.48.01, CUDA 13.1. Currently RTD3 (`runtime_status: suspended`)
  when idle. **No HDMI-audio companion** — Dell disabled the audio
  function in firmware; only `01:00.0` exists, no `01:00.1`.

## Display routing — MUXless
All display connectors live on the iGPU; the dGPU has zero connectors and serves purely as a render-offload device. Connectors enumerated below by **device** (iGPU vs dGPU) rather than `cardN`, because **the `cardN` / `renderDN` numbering inverts per kernel/partition** — see the next subsection.

- iGPU (Intel Iris Xe, `00:02.0`) has all four connectors: `eDP-1` (built-in panel), `HDMI-A-1`, `DP-1`, `DP-2`.
- dGPU (NVIDIA RTX 2000 Ada, `01:00.0`) has zero connectors.

Implications:
- Passing the dGPU to a VM has **zero impact on host display**.
- vBIOS for the dGPU is loaded via ACPI `_ROM` (against the iGPU), not
  via the standard PCIe ROM BAR. Relevant for VFIO — see
  `project_vfio_feasibility_inspection.md`.

### DRI node enumeration — partition-specific (verify per host before pinning XML)

The kernel enumerates `/dev/dri/cardN` and `/dev/dri/renderD12N` in boot-time discovery order, which differs between Noble and Resolute kernels on this same hardware:

| Kernel / Partition | iGPU (`00:02.0`) | dGPU (`01:00.0`) |
|---|---|---|
| Kubuntu 24.04 Noble | `card1` / `renderD128` | `card2` / `renderD129` |
| Kubuntu 26.04 Resolute (kernel 7.0.0-15-generic) | `card2` / `renderD129` | `card1` / `renderD128` |

The **canonical way to identify the iGPU's render node on any given boot** is by-path:
```sh
$ ls -la /dev/dri/by-path/pci-0000:00:02.0-render
# -> ../renderDN  (the right N for this boot)
```

Implication for the project's libvirt XML at `vm/pincherx-100-dev.xml`: the `<gl rendernode='/dev/dri/renderDN'/>` attribute is host-and-kernel specific. The XML was written with the Noble assignment (`renderD128`); on Resolute it needs `renderD129`. See conversation task #5 / [[project_host_install_state]] for the Phase-2 fix. A more portable alternative is to point `rendernode` at the by-path symlink directly.

## IOMMU groups (favorable)
NVIDIA dGPU is **alone in its IOMMU group** — the textbook ideal for
passthrough. Key entries:
- Group 0: Intel iGPU (`00:02.0`)
- Group 5: PCIe root port for dGPU (`00:06.2`)
- **Group 17: NVIDIA dGPU (`01:00.0`) — alone, no other devices.
  ACS-override NOT needed.**
- Group 18: Micron 2450 NVMe
- Group 19: Samsung NVMe

## Storage
- Two NVMe SSDs: Micron 2450 (group 18, `02:00.0`) + Samsung
  S4LV008/Pascal (group 19, `03:00.0`).
- VM qcow2 lives at `/var/lib/libvirt/images/pincherx-100.qcow2`. Which
  physical SSD that maps to is irrelevant for the project unless cross-
  boot dual-boot becomes contentious.

## Networking
- Intel I219-LM ethernet (`00:1f.6`, group 16 — shared with PCH devices)
- Intel CNVi WiFi (`00:14.3`, group 12)

## Other devices
- Realtek RTS525A SD card reader (`74:00.0`, group 20)
- Thunderbolt 4 controllers (`00:0d.0`, `00:0d.2`, group 9)
- Intel GNA Scoring Accelerator (`00:08.0`, group 8)

## Source
Inspection commands run from `/home/hugo-bluecorn/robots/pincherx_100/`
on 2026-05-10 during the option-2 (VFIO passthrough) feasibility
characterization. Outputs preserved in conversation context for that
session.
