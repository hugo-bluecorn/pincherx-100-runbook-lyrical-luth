---
name: Host install state (Kubuntu 26.04 Resolute) — TODO skeleton
description: Inventory of host packages, kernel modules, /dev/kvm, and group membership for the Lyrical fork's Resolute host. TODO skeleton — fill in after Phase 1 inventory runs on the actual 26.04 host.
metadata:
  type: project
---

**STATUS: TODO skeleton.** Fill in after running the Phase 1 inventory step on the Kubuntu 26.04 Resolute host.

This file replaces the parent Humble project's host install state memory (which captured Kubuntu 24.04 Noble specifics) — the contents of the parent file are NOT applicable here. Resolute 26.04 has different package versions, possibly different package names, and possibly different default behaviors.

## Template — replace each TBD with actual values after inventory

### QEMU stack
- `qemu-system-x86` TBD (verify package name + version on Resolute via `packages.ubuntu.com`)
- `qemu-system-common`, `qemu-system-data`, `qemu-system-gui`, `qemu-system-modules-opengl`, `qemu-system-modules-spice` TBD
- `qemu-utils`, `qemu-block-extra` TBD
- `libvirglrenderer1` TBD
- `seabios` TBD

### libvirt stack
- `libvirt-daemon-system` TBD
- `libvirt-daemon`, `libvirt-daemon-driver-qemu`, `libvirt-daemon-config-network`, `libvirt-daemon-config-nwfilter` TBD
- `libvirt-clients`, `libvirt0` TBD

### Verification + firmware
- `cpu-checker` TBD
- `ovmf` TBD
- `swtpm` TBD
- `ipxe-qemu`, `ipxe-qemu-256k-compat-efi-roms` TBD

### Management tools
- `virt-manager`, `virtinst`, `virt-viewer` TBD

### Kernel + device
- `kvm_intel` / `kvm` modules loaded? TBD
- `/dev/kvm` present + ACL? TBD

### Group membership
- User `hugo-bluecorn` in `libvirt`, `kvm`, `render` groups? TBD
- `libvirt-qemu` system user in `render` group? (Required for virgl3D EGL — see [[project_graphics_virtio_gpu_virgl]]. The Humble project found this was needed on Noble; re-verify on Resolute.)

### Phase 1 verification outputs (when run)
- `kvm-ok` output: TBD
- `virt-host-validate qemu` output: TBD (note any benign WARNs vs real FAILs)
- `virsh net-list --all` output (default NAT active + autostart?): TBD
- `qemu-system-x86_64 --display help` lists `gtk`? TBD

## Known traps to watch on Resolute

- **`qemu-kvm` package**: The Ubuntu libvirt how-to historically recommends `sudo apt install qemu-kvm libvirt-daemon-system`. On Noble that command FAILED (qemu-kvm was removed). Verify Resolute's actual package name via `packages.ubuntu.com/resolute/qemu-system-x86`. The correct package is most likely still `qemu-system-x86` on Resolute, but confirm before updating the runbook.
- **cgroup v2 + libvirt**: Resolute may have different `virt-host-validate` output than Noble. The Humble project saw two benign WARNs on Noble (cgroup 'devices' controller, Secure Guest support). Resolute may add or drop WARNs.
- **AppArmor profile defaults**: libvirt's `qemu-driver-config` may ship different default AppArmor profiles on Resolute. Verify whether the Humble project's storage path (`/var/lib/libvirt/images/`) is still in the default allow-list.

## When this file gets updated

After Phase 1's inventory step runs on the 26.04 host, replace the TBD entries with concrete values per the format used in the parent Humble project's `project_host_install_state.md` (preserved at the parent Humble fork as a reference example).

Bump the memory's `description` field once filled in to remove the "TODO skeleton" qualifier.
