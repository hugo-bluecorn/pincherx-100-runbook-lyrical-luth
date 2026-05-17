---
name: Host laptop has only USB 3.0 ports
description: All physical ports on the host laptop are USB 3.0, which forces xHCI pass-through choices in the guest
type: project
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
The host laptop exposes USB 3.0 ports only — there are no USB 2.0-only
ports available to plug devices into.

Why: hardware fact about the user's laptop. The U2D2 (FTDI FT232H, USB 2.0
device) and the planned RealSense D415 (USB 3.0 device) will both be plugged
into 3.0 receptacles, so on the host side they enumerate on an xHCI
controller regardless of the device's own USB version.

How to apply:
- The guest must expose an xHCI controller (`-device qemu-xhci` or
  libvirt's `<controller type='usb' model='qemu-xhci'/>`) so passed-through
  devices can attach at their native USB version. Do not rely on the
  default ICH9 EHCI/UHCI stack; that lacks USB 3.0 support and would force
  the RealSense down to 2.0.
- For the U2D2 specifically: even though the FT232H itself is USB 2.0, it
  will appear on the host as a child of an xHCI root hub. `<hostdev>`
  pass-through still works — libusb hands the device through irrespective
  of the upstream port version — but the guest needs an xHCI controller
  for the topology to make sense.
- When debugging "device not visible in guest" issues, check both:
    (a) host sees device on xHCI (`lsusb -t`), and
    (b) guest has xHCI controller and the `<hostdev>` is bound to it.
