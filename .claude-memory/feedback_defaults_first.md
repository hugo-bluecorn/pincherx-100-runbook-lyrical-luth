---
name: Defaults unless deviation is necessary
description: When a tool or framework has a default path, port, name, or setting, use it unless there's a concrete reason to override. Surface alternatives but recommend the default.
type: feedback
originSessionId: 30000000-0000-0000-0000-000000000000
---
Use the default value (path, port, package name, storage pool,
network name, etc.) provided by the tool unless there's a concrete,
named reason to override it. When asking a "where should X live?"
question, recommend the default; mention alternatives only as an
"Extras" line for users with different constraints.

**Why:** Stated by the user verbatim on 2026-05-09 in the Phase 2
prep discussion: *"default path is good (we avoid deviating from
defaults unless necesary)."* Defaults are what package documentation,
distro howtos, AppArmor profiles, and SELinux policies are calibrated
against. Deviating multiplies the surface area for friction (path
typos, permission denials, broken policies, off-the-beaten-path
support). For a runbook intended to be reproducible across hosts,
defaults also minimize per-host substitution.

**How to apply:**

- **Storage paths**: libvirt's default pool `/var/lib/libvirt/images/`
  for ISOs and qcow2s. Don't propose project-local subdirs unless the
  user calls for separation (e.g., for cross-host shared partitions
  in a future phase — and even then, redirect via storage pool
  redefinition rather than ad-hoc paths).
- **Network names**: libvirt's default `default` network on `virbr0`.
  Don't introduce custom networks without a specific reason.
- **Package names**: distro defaults from `packages.ubuntu.com`. The
  one inversion to watch is when the *recommended* package in distro
  documentation is wrong — see `feedback_runbook_first.md` point 9
  (the `qemu-kvm` trap on Noble).
- **Installer options**: when the installer offers a "minimal" or
  "default" preset, take it. The user explicitly chose the Kubuntu
  22.04 minimal install for the guest in this project for the same
  reason.

This complements `feedback_runbook_first.md` point 4 ("parameterize
for adaptation"): runbooks should *flag* what's user-specific, but
the values they recommend should be the defaults.
