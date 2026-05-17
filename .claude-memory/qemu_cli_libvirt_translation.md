---
name: QEMU CLI ↔ libvirt domain XML translation
description: How libvirt assembles a QEMU command line; where to find the canonical CLI option syntax; where to find the actual launched command at runtime
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Tree paths valid at `v11.0.0-759-gee7eb612be`. See `qemu_version.md`.

## The canonical source for QEMU CLI flags
`qemu-options.hx` (top-level). Mixed C + reStructuredText format:

```
HXCOMM See docs/devel/docs.rst for the format of this file.
DEF(option, HAS_ARG/0, opt_enum, opt_help, arch_mask)
SRST
   ...reStructuredText for the man page...
ERST
```

- **`DEF(...)`** is the macro that registers a CLI option. The
  string in the third (help) arg is what `qemu-system-x86_64 --help`
  prints. **If a flag is in the .hx, it exists; if not, it doesn't.**
- **`SRST...ERST`** blocks are extracted by Sphinx into
  `docs/system/qemu-manpage.rst`.
- For our project, the most relevant DEFs:
  - `-machine` line ~28
  - `-cpu` (search nearby)
  - `-accel kvm,...` line ~ (search "accel")
  - `-m`, `-smp`, `-uuid`, `-name`
  - `-netdev tap` line ~2970
  - `-device` (catch-all; specifics come from the device's own
    `Property` table in `hw/...`)
  - `-blockdev` / `-drive`
  - `-monitor`, `-qmp`, `-chardev`
- This file overrides hand-written `--help` output: every option you
  ever want to validate, grep here.

## Machine type registration
- `hw/i386/pc_q35.c` — q35 (PCIe-based) registration. Function
  `pc_q35_machine_options()` line 343 sets `family = "pc_q35"`,
  `default_nic = "e1000e"`, `max_cpus = 4096`. Default machine
  alias `pc-q35-X.Y` resolves via `DEFINE_Q35_MACHINE_AS_LATEST`.
- `hw/i386/pc_piix.c` — older `pc-i440fx`. We want q35 for PCIe
  (better USB, better passthrough story).
- Per-version variants exist for binary compat across QEMU upgrades
  (`pc-q35-11.1`, `pc-q35-11.0`, ...). Libvirt picks one by name; if
  unspecified, the latest alias is used.

## Translating libvirt domain XML to QEMU args
For a likely project VM (Ubuntu 22.04 guest, q35, KVM, virtio-blk
qcow2, virtio-net on bridged net, qemu-xhci with USB hostdevs):

| libvirt XML element | QEMU CLI fragment | Defined in |
|---|---|---|
| `<domain type='kvm'>` | `-accel kvm` (via `-machine accel=kvm`) | `qemu-options.hx`, `accel/kvm/` |
| `<os><type arch='x86_64'>hvm</type></os>` | (implicit; system mode) | `system/` main |
| `<cpu mode='host-passthrough'/>` | `-cpu host` | target/i386 |
| `<memory unit='KiB'>8388608</memory>` | `-m 8192` | qemu-options |
| `<vcpu>4</vcpu>` + `<topology/>` | `-smp 4,sockets=1,cores=4,threads=1` | qemu-options |
| `<emulator>/usr/bin/qemu-system-x86_64</emulator>` | the binary itself | — |
| `<machine>pc-q35-X.Y</machine>` | `-machine pc-q35-X.Y` | `hw/i386/pc_q35.c` |
| `<disk type='file'><driver type='qcow2'/><source file=…/><target dev='vda' bus='virtio'/></disk>` | `-blockdev driver=file,node-name=disk0,filename=…` + `-blockdev driver=qcow2,node-name=disk,file=disk0` + `-device virtio-blk-pci,drive=disk,…` | block layer + `hw/block/virtio-blk*` |
| `<interface type='bridge'><source bridge='br0'/><model type='virtio'/></interface>` | `-netdev tap,id=net0,fd=N,vhost=on,vhostfd=M` + `-device virtio-net-pci,netdev=net0,mac=…` | `net/tap*`, `hw/net/virtio-net.c` |
| `<controller type='usb' model='qemu-xhci' ports='15'/>` | `-device qemu-xhci,id=usb,bus=pcie.0,addr=…,p2=4,p3=4` | `hw/usb/hcd-xhci-pci.c` |
| `<hostdev mode='subsystem' type='usb'><source><vendor id='0x0403'/><product id='0x6014'/></source></hostdev>` | `-device usb-host,vendorid=0x0403,productid=0x6014,bus=usb.0` | `hw/usb/host-libusb.c` |
| `<graphics type='spice'/>` or `<graphics type='vnc'/>` | `-spice ...` or `-vnc ...` | `ui/` |
| `<serial type='pty'/>`, `<console>` | `-chardev pty,...` + `-device isa-serial,...` | `chardev/` |
| `<features><acpi/><apic/></features>` | (implicit on q35) | `hw/acpi/`, `hw/intc/` |

## Reading the actual launched command line
**Library-side (not in this repo):**
- `/var/log/libvirt/qemu/<domain>.log` — every libvirt-launched
  QEMU has its full argv logged here at the top of the file, plus
  any stderr from the QEMU process. **First place to look** for any
  "QEMU launched but didn't behave" issue.
- `virsh domxml-to-native qemu-argv DOMAIN.xml` — converts a domain
  XML to the QEMU CLI libvirt would use (without actually running
  it). Useful for sanity-checking changes.
- `ps -ef | grep qemu-system` for running VMs.
- `virsh qemu-monitor-command DOM '{"execute":"query-status"}'` —
  raw QMP query for a running VM. Useful for advanced debugging
  (capabilities, supported devices).

## Useful `virsh` commands as we build the VM
- `virsh list --all`, `virsh dominfo DOM`, `virsh dumpxml DOM`
- `virsh edit DOM` (uses `$EDITOR`; validates on save)
- `virsh define DOM.xml` / `virsh undefine DOM`
- `virsh start DOM`, `virsh shutdown DOM`, `virsh destroy DOM`
  (forced kill)
- `virsh net-list --all`, `virsh net-dumpxml NETNAME`
- `virsh attach-device DOM device.xml --persistent` (live + saved)
- `virsh snapshot-create-as DOM SNAP --description "..." --atomic`
- `virsh snapshot-list DOM`, `virsh snapshot-revert DOM SNAP`
- `virsh dommemstat DOM`, `virsh domiflist DOM`, `virsh domblklist DOM`

## Things libvirt adds that are easy to forget
- **Random MAC addresses** (`52:54:00:xx:xx:xx`) — generated at
  define time and persisted in XML.
- **Random UUIDs** — same.
- **PCIe slot assignment** — libvirt auto-assigns `<address
  type='pci' bus='0x00' slot='0x...' .../>` if you omit it. For
  reproducibility (especially USB controllers ordering), pin them.
- **OVMF firmware** — for q35 with UEFI: `<loader readonly='yes'
  type='pflash'>/usr/share/OVMF/OVMF_CODE.fd</loader>` plus an
  `<nvram>` template path. Skip for legacy BIOS unless we need
  Secure Boot or large boot disks.

## Bookmarks
- `qemu-options.hx:1`           — header explaining the format
- `qemu-options.hx:2970`         — `-netdev tap` definition
- `hw/i386/pc_q35.c:343`         — q35 machine options
- `hw/i386/pc_q35.c:368`         — versioned q35 variants
- `qapi/` (whole tree)           — every QMP command schema
