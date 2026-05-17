---
name: lyrical-luth-fork-plan-repo-phase-0-reset-memory-transfer-phase-3-reshape
description: "The agreed plan for creating pincherx-100-runbook-lyrical-luth. Clone-fork on this host, Phase-0 reset commit, curated .claude-memory/ dir + bootstrap script, then reboot to Kubuntu 26.04 Resolute partition to continue. Phase 3 becomes a port, not an install."
metadata: 
  node_type: memory
  type: project
  originSessionId: e23a0e1b-9a5a-4287-bec7-b490569fef6d
---

Strategic plan agreed by user 2026-05-17 to fork the Humble runbook into a Lyrical-Luth variant targeting Kubuntu 26.04 Resolute. See [[project_lyrical_port_scoping]] for the technical findings that scope this, and [[project_pincherx100_eol]] for the why.

## Repo layout

- New repo name: `pincherx-100-runbook-lyrical-luth`
- Local path on this host (Humble side): `/home/hugo-bluecorn/robots/pincherx_100/git/pincherx-100-runbook-lyrical-luth/`
- Created on this host by cloning the existing `pincherx-100-runbook` locally (keeps full git history; the Humble branch is visible as `upstream-humble` remote for ancestry tracking).
- Public/private decision: **public** (confirmed by user 2026-05-17). `.claude-memory/` ships in-repo as a curated subset; user-identifying material gets redacted before commit (per curation rules below).

## Phase-0 reset commit (single commit)

Edits in the new repo, before any phase work:

1. **CLAUDE.md edits**:
   - ROS distro pin: `Humble` → `Lyrical Luth`
   - Host distro pin: `Ubuntu 24.04 Noble` → `Kubuntu 26.04 Resolute`
   - Guest distro pin: `Kubuntu 22.04 Jammy minimal` → `Kubuntu 26.04 Resolute minimal`
   - Install method: change from "Trossen's `xsarm_amd64_install.sh -d humble`, unmodified" to "our patched installer fork (see Phase 3)"
   - **Scope expansion**: porting Trossen's install machinery to Lyrical is now in-scope. The "out-of-scope" line "ROS distribution upgrades beyond Humble" gets removed; the new out-of-scope list shrinks.
   - **Citation update**: REP-2000 reference for Lyrical platform support; Trossen EOL notice once primary-source URL is found.
2. **README.md edits**: project name, scope, hardware-status banner ("end-of-life upstream; community-maintained from this point").
3. **Runbook docs**: leave `runbook/01-host-preparation.md`, `02-guest-provisioning.md`, `03-trossen-software-install.md` in place as **starting points** with a TODO banner at the top — cheaper to edit-down than to rewrite. Same for `vm/pincherx-100-dev.xml`.
4. **License**: Apache-2.0 carries over. If `installers/` ends up holding a patched Trossen script, that file keeps the BSD-3-Clause copyright header + adds a `Modifications:` line.

## .claude-memory/ directory

Curated subset of this project's memory dir. **17 portable memories transfer as-is**:
- All `feedback_*.md` (working conventions)
- `user_qemu_experience.md`
- `project_host_hardware.md`, `project_host_usb_topology.md`, `project_host_network_wifi.md`
- `project_graphics_virtio_gpu_virgl.md`, `project_vfio_feasibility_inspection.md`
- All `qemu_*.md` (QEMU reference)
- `reference_ubuntu_virtualisation_docs.md`
- The four new memories created 2026-05-17: `project_pincherx100_eol.md`, `project_trossen_repos_local.md`, `project_lyrical_port_scoping.md`, `project_lyrical_fork_plan.md` (this one)

**2 memories are dropped or replaced** (host-specific to the Humble host):
- `project_state_session_handover.md` — replace with a fresh handover that says "Lyrical fork, Phase 0, parent at <upstream-humble URL>@e2200ba"
- `project_host_install_state.md` — replace with a TODO skeleton to fill from a fresh inventory on the Kubuntu 26.04 host

**1 memory needs revision**:
- `project_guest_kubuntu_minimal.md` — keep the rationale (KDE matches end-user environment, minimal install), but bump the version pin from `22.04 Jammy` to `26.04 Resolute`.

`MEMORY.md` is regenerated to reflect the new contents.

## Bootstrap mechanism

`scripts/bootstrap-claude-memory.sh` in the new repo:

```bash
#!/usr/bin/env bash
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SLUG="$(echo "$PROJECT_DIR" | sed 's|/|-|g')"
DEST="$HOME/.claude/projects/$SLUG/memory"
mkdir -p "$DEST"
cp -r "$PROJECT_DIR/.claude-memory/." "$DEST/"
echo "Installed $(ls "$DEST" | wc -l) memory files into $DEST"
```

After `git clone` on the Kubuntu 26.04 host: `./scripts/bootstrap-claude-memory.sh`. Claude Code derives the memory dir slug from the project path; this script mirrors the bundled memories into it. Single command per host; idempotent.

## Phase reshape for the Lyrical fork

Phases 0, 1, 2 stay the same shape. **Phase 3 expands** from "run installer" to a port:

- **3a — Inventory the upstream install script.** Read all 495 lines. Output: section-by-section patch checklist.
- **3b — Trossen-branch decision.** Pin to `jazzy` SHA per [[project_lyrical_port_scoping]]. Or fork the three repos under user's GitHub and create `lyrical` branches there. Recommend SHA-pin in installer; lighter touch.
- **3c — Patch the installer.** Fork to `installers/xsarm_amd64_install_lyrical.sh`. ~15-25 line patch. Distros + Ubuntu case + branch substitution.
- **3d — Build + diagnose.** Run patched installer in the Lyrical guest. Document each colcon failure. Iterate.
- **3e — Verify.** Exit criterion same as Humble Phase 3: count `interbotix_*` packages in `ros2 pkg list`. Humble project hit 27; record whatever Lyrical produces.
- **3f — Land the deliverable.** Commit working patched installer + `PORT-NOTES.md` describing deltas, breakage, and workarounds.

Phases 4-7 (USB pass-through, functional verification, golden image, Zenoh) keep their shape — they run against Lyrical packages instead of Humble.

## Risk floor

If 3d/3e fail (Lyrical API delta too large to patch tractably), the Lyrical fork still produces a reproducible "ROS 2 Lyrical on Kubuntu 26.04 Resolute guest, no PincherX-100 control" base. Document this as the fallback floor in the fork's CLAUDE.md.

## Open items before execution

1. ~~Public/private repo decision~~ — **resolved 2026-05-17: public.**
2. ~~EOL primary-source URL~~ — **resolved 2026-05-17**: https://www.trossenrobotics.com/pincherx100 carries the banner **"THIS PRODUCT HAS BEEN DISCONTINUED"**. Cite this URL in the fork's README/CLAUDE.md. ([[project_pincherx100_eol]])
3. **Trossen GitHub fork vs SHA-pin** — **resolved 2026-05-17: SHA-pin to `jazzy` tip** (`01c557d` for manipulators, `41ca735` for core, `27f7628` for toolboxes). User confirmed; no GitHub fork of Trossen repos needed.

Related: [[project_pincherx100_eol]], [[project_lyrical_port_scoping]], [[project_trossen_repos_local]], [[feedback_runbook_first]], [[feedback_defaults_first]], [[feedback_primary_sources_only]].
