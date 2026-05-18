---
name: clipboard-solution-kdeconnect
description: "Host↔guest clipboard on this project uses KDE Connect over virbr0, NOT spice-vdagent (one-way only on Wayland) and NOT Plasma 6 X11 session (deprecated)."
metadata: 
  node_type: memory
  type: project
  originSessionId: 0d93279b-67b2-46e7-9292-71e00ee8fe32
---

**Decision (2026-05-18)**: Bidirectional clipboard between Kubuntu 26.04 Resolute host (Plasma 6.6 Wayland) and the PincherX-100 dev guest (Kubuntu 26.04 Resolute, Plasma 6.6 Wayland) is handled by **KDE Connect over libvirt's default NAT (virbr0)**. Install on both ends: `sudo apt install -y kdeconnect`. Pair via `kdeconnect-app` (standalone GUI; no tray dependency required). Enable the Clipboard plugin on the paired device.

**Why:** Two paths were considered, both rejected:

1. **spice-vdagent native clipboard** — only host→guest works on Wayland guests. spice-vdagent has no Wayland clipboard READ path; upstream issue [vd_agent#26](https://gitlab.freedesktop.org/spice/linux/vd_agent/-/issues/26) is open and unfixed. Confirmed by [KDE bug 462093](https://www.mail-archive.com/kde-bugs-dist@kde.org/msg744022.html) and [Red Hat 2016563](https://bugzilla.redhat.com/show_bug.cgi?id=2016563). spice-vdagent stays installed in the guest — it's still needed for **dynamic resolution + display events** (the channel works bidirectionally for those), just not clipboard.

2. **Switch guest to Plasma X11 session** — would fix clipboard via spice-vdagent's native X11 path, but `plasma-session-x11` hard-depends on the full `xorg` server (~1 GB of deps), AND **Plasma 6.8 (Oct 2026) removes the X11 session entirely upstream per [KDE's "All-In on Wayland" announcement](https://blogs.kde.org/2025/11/26/going-all-in-on-a-wayland-future/)**. Kubuntu already states the X11 session is "not supported by the Kubuntu team." Through Resolute's 5-year LTS (to 2031), kwin-x11 would be on a frozen branch with no upstream fixes after 6.8 ships. Picking it now would be choosing a dead-end on Day 1.

**How to apply:**
- When clipboard issues come up in any future phase, the diagnostic path is: is kdeconnect running on both ends, paired, with the Clipboard plugin enabled? Not "did spice-vdagent install correctly?"
- Don't recommend installing `plasma-session-x11` / `kwin-x11` as a clipboard fix — it's a deprecated path with a 2026-end-of-upstream-support clock.
- KDE Connect's tray applet isn't required — `kdeconnect-app` standalone GUI handles pairing + plugin config. Daemon (`kdeconnectd`) autostarts via `/etc/xdg/autostart/` on next Plasma login.
- Bluez "Cannot find Bluez 5 adapter" warnings from `kdeconnectd` are harmless noise (VM has no Bluetooth pass-through, KDE Connect falls back to network transport, which is the path we want). Redirect daemon output to /dev/null when starting from a shell.

**Side benefits of KDE Connect for later phases:**
- Ad-hoc file transfer between host and guest (will be useful in Phase 3 for ROS configs, logs)
- Remote keyboard / ping / find — convenience during long Phase 3-7 work

See also [[project_state_session_handover]] for the Phase 2 timeline, [[feedback_primary_sources_only]] for why the research was so thoroughly cited (upstream sources only).
