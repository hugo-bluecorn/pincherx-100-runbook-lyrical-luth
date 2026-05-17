---
name: QEMU USB host pass-through and xHCI
description: How `usb-host` + xHCI work in QEMU; libvirt `<hostdev>` mapping; gotchas relevant to the U2D2 (FTDI FT232H) and RealSense D415
type: reference
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
Tree paths valid at `v11.0.0-759-gee7eb612be`. See `qemu_version.md`.

## Files (host-libusb pass-through, NOT emulation)
- `hw/usb/host-libusb.c` — the `usb-host` device. Talks to host devices
  via libusb. `TYPE_USB_HOST_DEVICE = "usb-host"` (line 63).
  - `usb_host_realize()` line 1181 — property validation + autoscan
  - `usb_host_open()` line 948 — libusb open + speed detect + kernel
    driver detach + bus attach
  - `usb_host_detach_kernel()` line 1295 — calls
    `libusb_detach_kernel_driver()` per interface (this is how
    `ftdi_sio` / `cdc_acm` get evicted on the host)
  - `usb_host_speed_compat()` line 782 — adds USB-2.0 fallback to a
    USB-3.0 device's speedmask iff it has no isochronous/stream eps
  - `usb_host_dev_properties[]` lines 1761–1782 — property table
    (`vendorid`, `productid`, `hostbus`, `hostaddr`, `hostport`,
    `hostdevice`, `isobufs`, `isobsize`, `guest-reset`,
    `guest-resets-all`, `suppress-remote-wake`, `pipeline`)

## Files (xHCI controller — for USB 3.0 in guest)
- `hw/usb/hcd-xhci.c` — core xHCI state machine. `XHCIState` defined in
  the matching header. `xhci_port_update()` line 2631 is where port
  status (CSC, speed) is signaled.
- `hw/usb/hcd-xhci-pci.c` — PCI wrapper. Three TypeInfos:
  - `TYPE_QEMU_XHCI = "qemu-xhci"` (Red Hat vendor — **what libvirt's
    `model='qemu-xhci'` becomes**) lines 284–289
  - `TYPE_XHCI_PCI` abstract base
  - properties: `id`, `p2` (USB 2.0 port count, default 4), `p3`
    (USB 3.0 port count, default 4), `msi`, `msix`,
    `conditional-intr-mapping` (macOS workaround)
- `hw/usb/hcd-xhci-nec.c` — `nec-usb-xhci` (NEC/Renesas) variant; adds
  `intrs`, `slots` knobs. Almost never wanted over `qemu-xhci`.
- `hw/usb/hcd-xhci-sysbus.c` — non-PCI xHCI (ARM/RISC-V boards). Skip.
- `hw/usb/bus.c` — USB bus core. `usb_check_attach()` line 481 enforces
  speedmask: a USB-3.0-only device cannot attach to a USB-2.0 port.

## Docs and CLI
- `docs/system/devices/usb.rst` — recommends `qemu-xhci` for USB 3.0
  (lines 21–26). Pass-through syntax at lines 160–164. Real-time
  isochronous streaming explicitly noted as not guaranteed (line 269).
- `qemu-options.hx` line 2144 (`-usb`), line 2152 (recommends
  `-device qemu-xhci`), line 2155 (`-usbdevice`, legacy).

## Mental model (one paragraph)
The host kernel binds USB devices to drivers like `ftdi_sio` (U2D2) or
`uvcvideo` (RealSense color cam). When QEMU realizes a `usb-host`
device, libusb claims the host device, detaches the kernel driver from
each interface (requires read/write on `/dev/bus/usb/BUS/DEV`), then
attaches an emulated `USBDevice` to the guest's USB bus — which on a
modern x86 q35 guest is the **emulated xHCI controller** (`qemu-xhci`).
The xHCI controller signals connect/disconnect to the guest via PORTSC
status bits; the guest kernel enumerates the device through xHCI
command/transfer/event rings. Every guest URB becomes a libusb transfer
that runs on the host. xHCI handles USB 1.1, 2.0, and 3.0 in one
controller; legacy UHCI/EHCI cannot host a USB-3.0 device.

## libvirt translation
```xml
<controller type='usb' model='qemu-xhci' ports='15'>
  <address type='pci' .../>
</controller>
<hostdev mode='subsystem' type='usb'>
  <source>
    <vendor id='0x0403'/>
    <product id='0x6014'/>   <!-- FT232H; CLAUDE.md says U2D2 is 0x6014 -->
  </source>
</hostdev>
```
becomes (libvirt assembles)
```
-device qemu-xhci,id=usb,bus=pcie.0,addr=...
-device usb-host,vendorid=0x0403,productid=0x6014,bus=usb.0
```
Match by `hostbus`+`hostaddr` (or `hostport` for a topology path) when
multiple FT232Hs are plugged in — vendor/product alone won't
disambiguate.

## Hot-plug / detach behavior
- **Cold-plug:** device specified at boot; opened in `usb_host_realize()`,
  attached in `usb_device_attach()`. Guest sees PORTSC change after
  enumeration.
- **Live attach (`virsh attach-device`):** libvirt issues QMP
  `device_add usb-host,...`. Same path, just on a running VM.
- **Host unplug while running:** `usb_host_auto_check()` line 1834
  polls on VM state changes; once gone, `usb_host_close()` (line 1102)
  reattaches kernel drivers and detaches from emulated bus. Guest sees
  USB disconnect normally.
- **Guest reboot:** unrealize closes libusb, reattaches kernel driver.
  Re-realized at next boot; same cold-plug flow.

## Gotchas (read these before debugging)
1. **Permissions on `/dev/bus/usb/...`** — by default root-only. Either
   run libvirtd as root (default) *or* add a udev rule:
   `SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6014",
   MODE="0666", GROUP="plugdev"` and add the user to `plugdev`. Without
   this, `usb_host_open()` fails with EPERM.
2. **Kernel driver conflict** — if `ftdi_sio` is bound, libusb has to
   detach it. On most modern kernels libusb does this automatically; on
   stubborn cases, `echo -n '<bus>-<port>' >
   /sys/bus/usb/drivers/ftdi_sio/unbind` first. The Trossen install
   script *also* installs a udev rule that creates a `/dev/ttyDXL`
   symlink — the rule needs to exist on the **host** (per CLAUDE.md
   phase 4) so the symlink is right before pass-through.
3. **USB 3.0 SuperSpeed compat mask** — `usb_host_speed_compat()` line
   782 marks SuperSpeed devices as also high-speed-compatible *if* they
   have no iso/stream endpoints. RealSense D415 has isochronous video
   eps, so it will *not* downgrade — guest must have a USB-3.0-capable
   port (xHCI). If the topology only exposes 2.0 ports the device
   simply won't attach (speedmask mismatch in `usb_check_attach()`).
4. **`p2`/`p3` on `qemu-xhci`** — these set how many USB 2.0 vs 3.0
   ports the controller exposes. Defaults are 4+4. libvirt's `ports=N`
   attribute distributes across both. When passing through both U2D2
   (2.0) and RealSense (3.0), make sure you have headroom: e.g.,
   `<controller type='usb' model='qemu-xhci' ports='15'/>` is fine.
5. **`guest-reset` / `guest-resets-all`** — by default the guest is
   allowed *one* device reset, and reset is *not* propagated across
   interfaces. If a Linux guest re-resets the device during driver
   probe and fails, set `guest-resets-all=on`. Source:
   `host-libusb.c:1773`, `usb_host_handle_reset()` line 1651.
6. **Live snapshots + USB pass-through** — `hcd-xhci.c:3602` defines a
   full `vmstate_xhci`; live snapshot freezes it including in-flight
   transfers. On resume the host device may have moved on, so transfers
   stall. CLAUDE.md says: detach U2D2 before live snapshots.
   Disk-only snapshots are safe.
7. **No real-time iso** — docs/system/devices/usb.rst line 269 calls
   real-time streaming USB unsupported. RealSense at full frame rate
   may drop frames under VM scheduling jitter; expect to deal with it.

## Bookmarks (jump targets)
- `hw/usb/host-libusb.c:948`  — open + speed detect
- `hw/usb/host-libusb.c:1181` — realize entry
- `hw/usb/host-libusb.c:1295` — detach kernel driver
- `hw/usb/host-libusb.c:1761` — property table
- `hw/usb/host-libusb.c:1834` — host-side auto-check on VM state
- `hw/usb/hcd-xhci.c:2631`    — port status update
- `hw/usb/hcd-xhci-pci.c:284` — `qemu-xhci` TypeInfo (the alias libvirt uses)
- `hw/usb/bus.c:481`          — speedmask validation
- `docs/system/devices/usb.rst:160` — pass-through syntax
- `qemu-options.hx:2152`       — qemu-xhci recommendation in `-usb` notes
