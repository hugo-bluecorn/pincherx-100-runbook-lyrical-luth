# vm/

Canonical libvirt domain XML for the project VM lives here, per the
"Domain XML is canonical" rule in `../CLAUDE.md`. Targets a
**Kubuntu 26.04 LTS Resolute** guest on a **Kubuntu 26.04 LTS Resolute**
host, running **ROS 2 Lyrical Luth** (per the architectural decisions
in `../CLAUDE.md`).

## Files

- `pincherx-100-dev-install.xml` — install-time variant with a CDROM
  device pointing at the Kubuntu Resolute desktop ISO. Used once for
  Phase 2 install, then replaced.
- `pincherx-100-dev.xml` — canonical post-install definition; no CDROM,
  boot order is disk-only. **Source of truth for the VM definition.**

Both XMLs use libvirt's `<os firmware='efi'/>` autoselection rather
than pinning explicit OVMF pflash paths — see the comment header in
`pincherx-100-dev.xml` for the descriptor-mapping details on Resolute.

The render-node pin (`<gl rendernode='...'/>`) uses the
`/dev/dri/by-path/pci-<addr>-render` symlink form rather than a
numeric `renderD12N` node, because numeric DRI enumeration order can
flip across kernel versions on the same hardware. The current value
(`pci-0000:00:02.0-render`) is specific to this Dell Precision 3581
host's Intel iGPU — adapt for other hosts per the inline XML comment.

## To recreate the VM on a fresh host

```sh
$ virsh define vm/pincherx-100-dev.xml
$ virsh start pincherx-100-dev
```

Each meaningful change to the VM definition (added controller, added
passthrough device, memory bump, etc.) becomes a new commit so the
history shows how the definition evolved.
