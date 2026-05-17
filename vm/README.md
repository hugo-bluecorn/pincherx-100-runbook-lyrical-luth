# vm/

Canonical libvirt domain XML for the project VM lives here, per the
"Domain XML is canonical" rule in `../CLAUDE.md`.

**Current state (Phase-0 reset, 2026-05-17)**: the two XML files
inherited from the [parent Humble project](https://github.com/hugo-bluecorn/pincherx-100-runbook)
target a Kubuntu 22.04 Jammy guest. The Lyrical fork targets a Kubuntu
26.04 Resolute guest; the XMLs need updating during Phase 2 (see the
TODO banners inside each XML's comment header).

## Files

- `pincherx-100-dev-install.xml` — install-time variant with a CDROM
  device pointing at the Kubuntu ISO. Used once for Phase 2 install.
- `pincherx-100-dev.xml` — canonical post-install definition; no CDROM,
  boot order is disk-only.

## To recreate the VM on a fresh host

```sh
$ virsh define vm/pincherx-100-dev.xml
$ virsh start pincherx-100-dev
```

Each meaningful change to the VM definition (added controller, added
passthrough device, memory bump, etc.) becomes a new commit so the
history shows how the definition evolved.
