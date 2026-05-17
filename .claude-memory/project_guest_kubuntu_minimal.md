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
  Kubuntu 26.04 Resolute desktop ISO from cdimage.ubuntu.com (verify
  exact URL + SHA256 + GPG signing at Phase 2 time).
- Default partition layout, default user creation, default locale,
  default keyboard. Just the minimal-install checkbox is the
  intentional non-default.
- Architecture docs (`CLAUDE.md`) should say "Kubuntu 26.04 LTS Resolute
  (minimal install)" rather than just "Ubuntu 26.04 LTS" so future
  readers see the intentional choice.

**TBD at Phase 2 time:**

- **Which installer ships with Kubuntu 26.04?** Kubuntu Jammy used
  Ubiquity (KDE front-end). Ubuntu started switching desktop installs
  to a Flutter-based installer in 24.04 (Subiquity Desktop) and the
  Kubuntu side migrated to Calamares around the same timeframe. For
  Kubuntu 26.04 Resolute, verify against the primary upstream source
  (Kubuntu Resolute release notes on `wiki.ubuntu.com` or `kubuntu.org`
  announcement) before writing the Phase 2 runbook. The "minimal
  installation" radio button may live on a differently-named screen if
  the installer has changed.

- **Sourcing rule** (project convention reminder per
  `feedback_primary_sources_only.md`): when a fact about an upstream OS
  lands in a project artifact, it must come from a primary upstream
  source — Ubuntu wiki, kubuntu.org announcements, packages.ubuntu.com,
  the package's own changelog, or the project's own docs. Third-party
  Linux news blogs are NOT primary sources.
