---
name: Session handover — Lyrical fork at Phase 0
description: Where the Lyrical fork is right now. Phase-0 reset just landed; Phase 1 (host prep on Kubuntu 26.04 Resolute) is the immediate next action. Update in place at end of each meaningful session.
metadata:
  type: project
---

Last updated: 2026-05-17 (initial fork from Humble project at commit `e2200ba`; Phase-0 reset commit pending push to GitHub at fork creation time).

## Project artifacts (paths and remotes)

- Repo (canonical): https://github.com/hugo-bluecorn/pincherx-100-runbook-lyrical-luth (public, Apache 2.0)
- Parent Humble fork (preserved as known-working baseline): https://github.com/hugo-bluecorn/pincherx-100-runbook @ commit `e2200ba`
- Working dir on the **Kubuntu 26.04 Resolute** host: wherever the user clones; the bootstrap script `scripts/bootstrap-claude-memory.sh` self-discovers and installs memories into the matching `~/.claude/projects/<slug>/memory/`.
- The Humble project's clean-install qcow2 + NVRAM live on the 24.04 partition; they are NOT portable to the Resolute libvirt instance. Resolute needs its own clean-install backup pair.

## Phase progress

- [x] **Phase 0 — Phase-0 reset.** This commit pivoted the runbook to Lyrical Luth + Kubuntu 26.04 Resolute. CLAUDE.md, README.md rewritten; `runbook/00-overview.md` updated for the new architecture; `runbook/01-03` carry TODO banners (preserved as starting points); `.claude-memory/` and `scripts/bootstrap-claude-memory.sh` land.
- [ ] **Phase 1 — Host preparation on Kubuntu 26.04 Resolute — NEXT.** The Humble Phase 1 runbook is preserved as a starting point with a TODO banner. Expected divergences from Noble 24.04:
  - Package versions for `qemu-system-x86`, `libvirt-daemon-system`, `virt-manager` — verify against packages.ubuntu.com for Resolute.
  - Possibly different defaults (cgroup v2 handling, AppArmor profile, etc.) — verify with `virt-host-validate`.
  - Possibly different render-group setup for libvirt-qemu (the Humble fork added `libvirt-qemu` to `render` group for virgl3D EGL — re-verify on Resolute).
- [ ] **Phase 2 — Guest provisioning (Kubuntu 26.04 Resolute minimal).** Same shape as Humble Phase 2 but newer ISO. Need to verify Kubuntu 26.04 ISO download URL + SHA256 + GPG signing.
- [ ] **Phase 3 — Trossen software install PORT.** Project's research phase. Sub-phases 3a-3f per [[project_lyrical_fork_plan]]:
  - 3a: inventory upstream installer (`xsarm_amd64_install.sh`, 495 lines)
  - 3b: confirm SHA pin to `jazzy` (`01c557d` / `41ca735` / `27f7628`)
  - 3c: patch installer to `installers/xsarm_amd64_install_lyrical.sh`
  - 3d: build + diagnose inside guest
  - 3e: verify with `ros2 pkg list | grep '^interbotix' | wc -l`
  - 3f: commit patched installer + `PORT-NOTES.md`
- [ ] Phase 4 — U2D2 USB pass-through (FTDI FT232H, vendor `0x0403`, product `0x6014`). Same shape as Humble Phase 4; check if libvirt `<hostdev>` syntax differs on Resolute.
- [ ] Phase 5 — Functional verification (torque, bartender demo, rviz with PincherX-100 URDF).
- [ ] Phase 6 — Golden image via `virt-clone`.
- [ ] Phase 7 — zenoh-bridge-ros2dds + Flutter client integration.

## IMMEDIATE NEXT ACTION

**Phase 1 on Kubuntu 26.04 Resolute.**

Before any package install: run the **inventory step** per `feedback_runbook_first.md` ("inventory before install" pattern). The Phase-1 runbook (preserved from the Humble project) describes the inventory commands; on Resolute, expect a different baseline. The runbook needs updates to reflect Resolute's reality — write those updates as you go, per the "I draft, user runs" convention.

Also: fill in `project_host_install_state.md` with actual Resolute state after Phase 1's inventory step — that file is a TODO skeleton right now.

## Architectural decisions already ratified (carried from Humble fork)

- libvirt over Multipass.
- libvirt default NAT (no host bridge).
- virtio-gpu + virgl3D for in-guest 3D, iGPU EGL backend.
- `qemu-system-x86` (not `qemu-kvm` — that's the Noble trap; verify Resolute still uses `qemu-system-x86`).
- Kubuntu LTS desktop (matches Bluecorn end-user environment) with "minimal installation" option.
- File-based qcow2+NVRAM backups (libvirt internal snapshots don't work on UEFI/OVMF VMs).
- Public GitHub repo, per-phase commits only after hardware verification.
- Apache 2.0 license; patched Trossen installer retains BSD-3-Clause attribution.
- Defaults unless deviation is necessary.
- Primary upstream sources only.
- Runbook is canonical for commands.

## New architectural decisions for the Lyrical fork (2026-05-17)

- **ROS 2 distro pin**: Lyrical Luth (Tier-1 on Resolute per REP-2000, with `[d]` Debian packages + `[a]` CI tested).
- **Host distro pin**: Kubuntu 26.04 LTS Resolute (previously Kubuntu 24.04 Noble).
- **Guest distro pin**: Kubuntu 26.04 LTS Resolute minimal install (previously Kubuntu 22.04 Jammy minimal).
- **Trossen source pin**: SHA-pin to `jazzy` tip (`01c557d` for manipulators, `41ca735` for core, `27f7628` for toolboxes as of 2026-05-17). Verified via repo recon (see [[project_lyrical_port_scoping]]).
- **Phase 3 reshape**: port phase 3a-3f instead of single install step. Exit metric (interbotix_* package count) may differ from Humble's 27; document whatever count we hit.
- **Public repo**: Yes. The fork ships `.claude-memory/` in-repo (curated for portable content).

## Coexistence notes

- This host (Kubuntu 26.04 Resolute) does NOT yet have any other VMs in libvirt. Android Studio's QEMU emulator may be installed; mind RAM + `/dev/kvm` contention if so.
- The dual-boot 24.04 partition holds the Humble project (`pincherx-100-runbook` repo) — preserved as a reference. Bootloader returns to the 24.04 partition by default.

## Working conventions

See `feedback_*.md`:
- I draft, user runs commands. Phase docs commit only after hardware verification.
- Both copies of `CLAUDE.md` (project root + repo) stay in sync.
- RTFM primary upstream docs before drafting.
- Default tool paths/options unless there's a concrete reason to override.
- Citations in project artifacts must come from primary upstream sources.
