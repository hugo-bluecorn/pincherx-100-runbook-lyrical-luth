---
name: Ubuntu Server's official virtualisation how-to docs
description: Canonical URLs for Ubuntu's QEMU/libvirt/virt-manager/graphics docs that should be consulted before drafting any host-side runbook step. Findings already extracted as of 2026-05-09.
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Ubuntu Server publishes a "Virtualisation" how-to section on
ubuntu.com/server/docs. Always consult these before drafting host
setup steps for the runbook — they're authoritative for what Ubuntu
expects users to do, and any divergence in the runbook should be
deliberate and explained.

## URLs (consulted 2026-05-09)

- Section index:
  https://ubuntu.com/server/docs/how-to/virtualisation/
- **QEMU**:
  https://ubuntu.com/server/docs/how-to/virtualisation/qemu/
- **libvirt**:
  https://ubuntu.com/server/docs/how-to/virtualisation/libvirt/
- **virt-manager** (and virt-* tools):
  https://ubuntu.com/server/docs/how-to/virtualisation/virtual-machine-manager/
- LXD containers/VMs:
  https://ubuntu.com/server/docs/how-to/virtualisation/lxd/
- Multipass:
  https://ubuntu.com/server/docs/how-to/virtualisation/multipass/
- UVtool (cloud-image VMs):
  https://ubuntu.com/server/docs/how-to/virtualisation/cloud-image-vms-with-uvtool/
- Nested virtualisation:
  https://ubuntu.com/server/docs/how-to/virtualisation/enable-nested-virtualisation/
- Confidential Computing (AMD SEV-SNP, Intel TDX):
  https://ubuntu.com/server/docs/how-to/virtualisation/sev-snp/ and
  https://ubuntu.com/server/docs/how-to/virtualisation/intel-tdx/
- HWE virtualisation stack:
  https://ubuntu.com/server/docs/how-to/virtualisation/virt-hwe/
- Ubuntu on Hyper-V:
  https://ubuntu.com/server/docs/how-to/virtualisation/ubuntu-on-hyper-v/
- **GPU virtualisation with QEMU/KVM** (graphics — out of scope for
  this project; URL is staging-only and auth-walled today):
  https://canonical-ubuntu-server-documentation.readthedocs-hosted.com/graphics/gpu-virtualization-with-qemu-kvm/

## Key findings (already extracted)

**QEMU page** recommends `sudo apt install qemu-system` (meta-pkg)
for broad / multi-arch QEMU work, mentions `kvm` group only ("may
sometimes require your user to be part of the `kvm` group"), and
explicitly says "Multipass and UVTool are much better ways to get
actual guests easily" rather than direct QEMU invocation.

**libvirt page** is the canonical reference for our workflow. It
specifies:
- Install: `sudo apt install qemu-kvm libvirt-daemon-system` —
  ⚠️ **the `qemu-kvm` part is broken on Ubuntu 24.04 (Noble) and
  later** — that binary package was removed; the correct package
  is `qemu-system-x86` (KVM accel is compiled in). The Ubuntu
  libvirt how-to itself is stale on this point. Confirmed by
  packages.ubuntu.com search ("Sorry, your search gave no results")
  and live `apt search qemu` on a Noble host (no qemu-kvm shown).
- Add user to **libvirt** group: `sudo adduser $USER libvirt` —
  rationale quoted: "grants the user access to advanced networking
  options. Members of the sudo group are added automatically, but
  you must manually add other users."
- Logout/login required after group change.
- Default connection URI is `qemu:///system`. Session URI
  `qemu:///session` runs as the user but with reduced privileges and
  is not what we use.

**virt-manager page** specifies:
- `sudo apt install virt-manager`
- `virtinst` package provides `virt-install` (CLI); recommends it for
  classic ISO installs.
- `virt-clone` for cloning a VM (used in Phase 6 of our runbook).
- `virt-viewer` is a lightweight console viewer; less feature-rich
  than virt-manager.
- "virt-manager requires a GUI environment; we recommend installing
  it on a workstation or test machine instead of a production server."

**Graphics/GPU page** — URL slug is `gpu-virtualization-with-qemu-kvm`
which is GPU passthrough / mediated devices (vGPU), **not** guest
display configuration. **Out of scope for this PincherX-100 project**:
the robot is USB-only, the Flutter client renders graphics on its own
device, the guest console only needs a virtio-gpu/QXL device for
installer interaction (libvirt's defaults handle this). Revisit only
if a future phase needs in-VM CUDA/3D.

## Why this project uses libvirt instead of Multipass / UVtool

The Ubuntu QEMU page editorially prefers Multipass/UVtool. We
deliberately don't use them because:

1. **USB pass-through control.** We need precise libvirt
   `<hostdev>` XML for the U2D2 (and later RealSense). Multipass
   doesn't expose this cleanly.
2. **Canonical domain XML.** CLAUDE.md mandates the libvirt domain
   XML is checked into version control, so the VM is reproducible
   on a different host. Multipass abstracts this away.
3. **Cross-host shared qcow2.** Phase 6 + the dual-boot story rely
   on libvirt's qcow2 internal snapshots and `virt-clone`, which
   Multipass doesn't support in the same form.
4. **Classic ISO install.** Trossen's `xsarm_amd64_install.sh -d
   humble` was tested against typical Ubuntu installs, not
   cloud-init images. Less risk going the conventional route.

This rationale belongs in the Phase 1 preamble of the runbook so
future readers / Claudes know why we diverge from Ubuntu's editorial
recommendation.
