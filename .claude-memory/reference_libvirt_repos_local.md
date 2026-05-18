---
name: libvirt + virt-manager local source trees
description: Local clones of the upstream libvirt C codebase and the virt-manager toolset (virt-install, virt-clone, virt-xml). Path + commit pin so future sessions know where to grep before WebFetching primary docs. Cloned 2026-05-17 during Phase 2 RTFM pass.
metadata:
  type: reference
---

Two local clones for libvirt-family reference work on the Lyrical fork.
Both checked out on the Kubuntu 26.04 Resolute host (`bluecorn`) on
2026-05-17. Mirror the [[qemu_version]] pattern.

## libvirt (C codebase + docs)

- **Path**: `/home/hugo/ai/context/gitlab/libvirt`
- **Origin**: `https://gitlab.com/libvirt/libvirt.git`
- **Branch**: `master`
- **Commit at clone time**: `49abca296b` ("bhyve: add agent support")
- **Size on disk**: 900 MB (full history)
- **Indexed**: 2026-05-17

**Why this clone is useful for this project:**

- `docs/formatdomain.rst` — canonical reference for every element in
  `vm/pincherx-100-dev*.xml`. When in doubt about what an XML
  attribute does or its allowed values, grep here first.
- `src/qemu/qemu_firmware.c` — firmware autoselection logic that picks
  which `60-edk2-x86_64.json`-style descriptor maps to `<os firmware='efi'/>`.
  Confirmed our XML's no-edit-needed-for-OVMF conclusion in the Phase 2
  RTFM pass.
- `src/qemu/qemu_command.c` — translation from libvirt XML to the
  actual `qemu-system-x86_64` command line. The truth about how a
  `<disk>` element becomes `-device virtio-blk-pci ...` etc.
- `tools/virsh-*.c` — `virsh` subcommand implementations. When `virsh`
  behaviour surprises (e.g. `--keep-nvram`, `undefine` semantics),
  grep here.

**Important — Ubuntu may not be at master.** Resolute ships libvirt
`12.0.0-1ubuntu5` (per Phase 1 [[project_host_install_state]]); this
clone is master and ahead. For shipped behaviour:

```sh
$ apt show libvirt-daemon-system
$ dpkg -L libvirt-daemon-system | grep -E '\.so$|/bin/'
$ ls /usr/share/doc/libvirt-daemon-common/  # Debian/Ubuntu patches + changelog
```

When memory references libvirt source paths or line numbers, they
are valid as of commit `49abca296b`. Before relying on a specific
line, `git log -1 -- <path>` in the tree, or grep for the symbol —
upstream moves.

## virt-manager (Python: virt-install, virt-clone, virt-xml, virt-manager GUI)

- **Path**: `/home/hugo/ai/context/github/virt-manager`
- **Origin**: `https://github.com/virt-manager/virt-manager.git`
  (Yes — virt-manager is on **GitHub**, not gitlab.com. Confirmed
  via the upstream homepage at https://virt-manager.org/.)
- **Branch**: `main`
- **Commit at clone time**: `213b015b2` ("Translated using Weblate
  (Estonian)")
- **Size on disk**: 119 MB
- **Indexed**: 2026-05-17

**Why this clone is useful for this project:**

- `virtinst/install/installer.py` + `virtinst/install/installerinject.py`
  — how `virt-install` actually translates `--os-variant` / `--disk` /
  `--cdrom` flags into libvirt domain XML. Relevant if we ever want to
  replace the Phase 2 `virsh define` + `virsh start` dance with a
  scripted `virt-install` invocation.
- `virtinst/cloner.py` + `virtcloner.py` — `virt-clone` semantics for
  Phase 6's golden-image step. The "what does it preserve / what does
  it regenerate" answer lives here (MAC address regen, UUID regen,
  disk path remapping).
- `virtinst/xmlbuilder.py` + `virtinst/devices/*.py` — every libvirt
  domain XML element has a Python class wrapper here. Useful for
  understanding which elements are well-supported vs niche.
- `virtManager/` (the GUI app's Python source, separate from the
  `virtinst/` library) — explains virt-manager's behaviour quirks if
  the Phase 1 Step 10 smoke-test reveals oddities.

**Important — Ubuntu may not be at main.** Resolute ships
`virt-manager 1:5.1.0-1` (per Phase 1 install state); this clone is
main and ahead. For shipped behaviour:

```sh
$ apt show virt-manager virtinst
$ dpkg -L virtinst | grep '/bin/'  # locate the installed virt-install
```

When memory references virt-manager Python paths, they are valid as
of commit `213b015b2`. Grep before citing — Python file reorganization
happens between releases.
