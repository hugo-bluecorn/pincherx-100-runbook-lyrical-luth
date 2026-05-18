---
name: Guest is Kubuntu 26.04 LTS desktop, minimal installation
description: Phase 2 architectural decision — the ROS 2 Lyrical Luth guest is Kubuntu 26.04 LTS Resolute desktop with the installer's "minimal installation" option, not stock Ubuntu/GNOME and not Ubuntu Server. Bumped from Kubuntu 22.04 Jammy (parent Humble project) because Lyrical's Tier-1 host platform is Resolute per REP-2000.
metadata:
  type: project
---

The Phase 2 guest will be **Kubuntu 26.04 LTS Resolute** desktop ISO,
installed with the **"minimal installation"** option, not stock Ubuntu
26.04 with GNOME and not Ubuntu Server.

Decision date: 2026-05-17 (Phase-0 reset for the Lyrical fork). Bumped
from the parent Humble project's Kubuntu 22.04 Jammy pin because ROS 2
Lyrical Luth's Tier-1 host platform per
[REP-2000](https://www.ros.org/reps/rep-2000.html) is **Ubuntu 26.04
Resolute** (with `[d]` Debian packages and `[a]` CI tested).

**Why Kubuntu (vs stock Ubuntu/GNOME):** The user wants the guest
environment to most closely resemble what end users of this PincherX-100
setup will run. KDE Plasma on Kubuntu is the user's daily driver shell,
and target users of the runbook (Bluecorn product context) are expected
to be on KDE-based desktops. Stock Ubuntu/GNOME would be a divergence
from that target; Ubuntu Server would lack the desktop UX entirely
(though rviz works either way via virgl).

**Why minimal install:** The "minimal installation" choice drops
LibreOffice, Krita, games, and several multimedia apps that this VM has
no use for. We still get a full KDE Plasma desktop, the default browser,
and the network/disk/auth stack — enough for development work plus rviz
inside the guest. Saves disk + apt-update bandwidth over the VM's
lifetime.

ROS 2 Lyrical compatibility is unaffected: Kubuntu 26.04 and Ubuntu
26.04 share the same kernel, archive, and ABI; ROS 2 Lyrical's Tier-1
platform target is **Resolute** — the underlying base, not the desktop
environment. KDE vs GNOME makes no difference to ROS 2.

**How to apply:**

- Phase 2 runbook (`runbook/02-guest-provisioning.md`) targets the
  Kubuntu 26.04 Resolute desktop ISO at
  `https://cdimage.ubuntu.com/kubuntu/releases/26.04/release/kubuntu-26.04-desktop-amd64.iso`
  (4.7 GiB, released 2026-04-23). SHA256SUMS + SHA256SUMS.gpg co-located;
  GPG signing key is **unchanged** from the Humble runbook —
  `0xD94AA3F0EFE21092` "Ubuntu CD Image Automatic Signing Key (2012)"
  (full fingerprint `843938DF228D22F7B3742BC0D94AA3F0EFE21092`).
  Confirmed 2026-05-17 via `gpg --list-packets` on the actual gpg file.
- Default partition layout, default user creation, default locale,
  default keyboard. Just the minimal-install choice in Calamares'
  package-chooser page is the intentional non-default.
- Architecture docs (`CLAUDE.md`) should say "Kubuntu 26.04 LTS Resolute
  (minimal install)" rather than just "Ubuntu 26.04 LTS" so future
  readers see the intentional choice.

**Installer (resolved 2026-05-17 during Phase 2 RTFM pass):**

Kubuntu 26.04 Resolute ships **Calamares** (3.3.x lineage with Qt 6),
superseding Kubuntu Jammy's Ubiquity (KDE front-end) flow used by the
parent Humble project. Confirmed via
`packages.ubuntu.com/resolute/calamares-settings-kubuntu` — the package
`calamares-settings-kubuntu` 1:26.04.12 exists in resolute/universe and
depends on `calamares` + `qml6-module-qtquick` +
`calamares-settings-ubuntu-common`. Kubuntu had already migrated to
Calamares before Resolute; the Lyrical fork formalizes this in the
Phase 2 runbook.

**Calamares page sequence (general; Kubuntu-specific UI labels best
verified empirically on first Phase-2 install run):** welcome →
location/time → keyboard → package-chooser (minimal/normal) →
partitions → users → summary → install → finished. The
"minimal installation" choice lives in Calamares' package-chooser page;
exact screen text is not documented in primary sources (the Kubuntu
Resolute wiki release-notes page is a stub as of 2026-05-17 and
`kubuntu.org`'s release-notes page does not describe the installer
flow). Update the runbook with observed labels after the install runs.

**Sourcing rule** (project convention reminder per
[[feedback_primary_sources_only]]): when a fact about an upstream OS
lands in a project artifact, it must come from a primary upstream
source — Ubuntu wiki, kubuntu.org announcements, packages.ubuntu.com,
the package's own changelog, or the project's own docs. Third-party
Linux news blogs are NOT primary sources.
