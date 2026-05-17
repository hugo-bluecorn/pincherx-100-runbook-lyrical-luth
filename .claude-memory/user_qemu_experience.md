---
name: User's QEMU/Ubuntu virtualization experience
description: User's prior exposure to QEMU/KVM/libvirt and the kind of guidance they want
type: user
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
This is the user's first **explicit** QEMU/libvirt project on Ubuntu.
They are not a complete beginner to virtualization — they've used
QEMU/KVM transparently via Android Studio's emulator on the same host
(this is what put parts of the QEMU/libvirt stack on the host before
we started). But they are new to `virsh`, libvirt domain XML, the
QEMU command line, USB pass-through, and the broader libvirt-managed
workflow.

They explicitly want:

- Step-by-step guidance as we move through the phases in `CLAUDE.md`,
  with explanations of *what each step does and why* alongside the
  commands. Don't assume familiarity with libvirt-specific concepts
  (domain, network XML, hostdev, nwfilter, qcow2 internal snapshots).
- Tool suggestions for QEMU/KVM management surfaced *as they become
  relevant* (not a dump up front). Examples that are likely to be
  relevant later: `virt-manager`, `cockpit-machines`, `virsh` itself,
  `qemu-img`, `virt-viewer`, `guestfish`/`libguestfs`, `virt-clone`,
  `virt-sparsify`.
- Interest in **higher-quality graphics if hardware supports it** —
  see `project_graphics_virtio_gpu_virgl.md`. Initial path is
  virtio-gpu + virgl3D; passthrough/mdev is on a future track.

How to apply: when introducing a new concept (a libvirt term, a QEMU
flag, a qcow2 mechanic), pair it with a one-line explanation of what
it is and why we're using it here. The user is technically capable
and learns quickly — calibrate explanations toward "competent Linux
user new to libvirt", not "absolute beginner". When a management
tool would simplify a step the user is about to do manually, mention
it.
