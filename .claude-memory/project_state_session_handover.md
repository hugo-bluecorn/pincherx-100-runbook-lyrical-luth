---
name: Session handover — Lyrical fork at Phase 1 complete
description: Where the Lyrical fork is right now. Phase 1 (host prep on Kubuntu 26.04 Resolute) landed 2026-05-17 — install + groups + verify gate all PASS. Phase 2 (guest provisioning) is the immediate next action. Update in place at end of each meaningful session.
metadata:
  type: project
---

Last updated: 2026-05-17 (Phase 1 commit pending push — runbook rewrite + memory updates staged; commit message proposed in conversation).

## Project artifacts (paths and remotes)

- Repo (canonical): https://github.com/hugo-bluecorn/pincherx-100-runbook-lyrical-luth (public, Apache 2.0)
- Parent Humble fork (preserved as known-working baseline): https://github.com/hugo-bluecorn/pincherx-100-runbook @ commit `e2200ba`
- Working dir on the **Kubuntu 26.04 Resolute** host: wherever the user clones; the bootstrap script `scripts/bootstrap-claude-memory.sh` self-discovers and installs memories into the matching `~/.claude/projects/<slug>/memory/`.
- The Humble project's clean-install qcow2 + NVRAM live on the 24.04 partition; they are NOT portable to the Resolute libvirt instance. Resolute needs its own clean-install backup pair.

## Phase progress

- [x] **Phase 0 — Phase-0 reset.** This commit pivoted the runbook to Lyrical Luth + Kubuntu 26.04 Resolute. CLAUDE.md, README.md rewritten; `runbook/00-overview.md` updated for the new architecture; `runbook/01-03` carry TODO banners (preserved as starting points); `.claude-memory/` and `scripts/bootstrap-claude-memory.sh` land.
- [x] **Phase 1 — Host preparation on Kubuntu 26.04 Resolute.** Landed 2026-05-17. `runbook/01-host-preparation.md` rewritten for Resolute (Step 2c suggested-packages curation; Step 3 acknowledges libvirt postinst auto-add; Step 2b verify acknowledges libvirt-12.x socket activation). 100 packages installed: libvirt 12.0.0-1ubuntu5, qemu 10.2.1+ds-1ubuntu3, ovmf 2025.11-3ubuntu7, virglrenderer 1.2.0-2ubuntu2. Group adds complete (`hugo` ∈ libvirt+kvm; `libvirt-qemu` ∈ kvm+render). Post-logout/login verify gate PASSed: `kvm-ok` ✓, `virt-host-validate` PASS+2 benign WARNs (cgroup-devices, secure-guest — triaged in [[project_host_install_state]]), `default` NAT active+autostart, GTK/SPICE display backends present, `virsh` no-sudo connect ✓. Notable discovery: Resolute kernel `7.0.0-15-generic` enumerates DRI render nodes in opposite order to Noble — `renderD129` is the iGPU here, `renderD128` is the dGPU. **Phase 2 must flip `renderD128 → renderD129` in `vm/pincherx-100-dev*.xml`** (or use the by-path symlink for portability).
- [ ] **Phase 2 — Guest provisioning (Kubuntu 26.04 Resolute minimal) — NEXT.** Same shape as Humble Phase 2 but newer ISO. Need to verify Kubuntu 26.04 ISO download URL + SHA256 + GPG signing. Also: apply the renderD128→129 fix in `vm/pincherx-100-dev.xml` + `vm/pincherx-100-dev-install.xml`.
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

**Phase 2 — guest provisioning on Kubuntu 26.04 Resolute minimal.**

The Humble Phase 2 runbook (`runbook/02-guest-provisioning.md`) and the canonical libvirt XMLs (`vm/pincherx-100-dev.xml`, `vm/pincherx-100-dev-install.xml`) are preserved as starting points and need targeted Resolute-specific edits. Expected work:

1. **ISO acquisition + verification**: confirm Kubuntu 26.04 Resolute desktop ISO download URL on cdimage.ubuntu.com (or kubuntu.org), verify SHA256SUMS + GPG signing. Write the verify commands into the runbook.
2. **Runbook rewrite**: same shape as Humble Phase 2 (virt-install command, minimal-install path, guest first-boot + apt update + snapshot pair). Update text for Resolute kernel/ISO specifics. Pin the guest username to `trossen_px100` per the Phase 0 decision (parameterized so adopters of other Interbotix arms can substitute).
3. **VM XML edits**:
   - `renderD128 → renderD129` in both `vm/*.xml` to match the Resolute-kernel DRI ordering (or replace with `/dev/dri/by-path/pci-0000:00:02.0-render` for portability — pick one and commit to it).
   - Verify the `<os firmware='efi'>` + OVMF NVRAM path still resolves on Resolute's ovmf 2025.11-3ubuntu7 layout.
   - Re-confirm `qemu-xhci` + virtio-net + virtio-blk + virtio-gpu element shapes against libvirt 12.x's schema.
4. **First boot + clean-install backup**: boot the guest from ISO, run minimal install, complete first boot. Take the file-based qcow2 + NVRAM backup pair (libvirt internal snapshots don't work on UEFI/OVMF VMs — per the Humble fork's hard-earned lesson).
5. **NordVPN watch-out**: if guest first boot can't reach DNS / apt, suspect NordVPN's kill-switch interfering with `virbr0` egress before debugging libvirt — see [[project_host_install_state]] "Watch-outs."

Commit Phase 2 only after the guest boots cleanly, network out reaches the WAN, and the qcow2+NVRAM backup pair exists.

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
- **Guest username pin**: `trossen_px100` (derived from `trossen` + Unix snake_case separator + Trossen's `px100` model identifier — the same identifier Trossen uses across their ROS packages, e.g. `robot_model:=px100`). Parameterized in the Phase 2 runbook so adopters of other Interbotix arms can substitute `wx250s`, `vx300s`, etc.
- **NVRAM-backup location pin**: outside the git repo, alongside the qcow2 backup pair (large binary; tracked-in-git would bloat the repo with no review benefit). Path captured in the Phase 2 runbook.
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
