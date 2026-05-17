---
name: lyrical-port-scoping-findings-from-2026-05-17
description: "What we learned from reading Trossen's repos before forking the Humble runbook into a Lyrical-Luth variant. Porting risk shape, recommended source base, open API-compat question, and the patch surface for the install script."
metadata: 
  node_type: memory
  type: project
  originSessionId: e23a0e1b-9a5a-4287-bec7-b490569fef6d
---

Reconnaissance done 2026-05-17 (this session, on the Humble host) before any forking. Goal: scope the Trossen XSArm install-script port from Humble → Lyrical without spending VM time yet.

## ROS 2 Lyrical platform support (per REP-2000, user-provided 2026-05-17)

| Platform | Tier | Notes |
|---|---|---|
| Ubuntu 26.04 Resolute (amd64) | **Tier 1** [d][a] | Target for the Lyrical fork's guest |
| Ubuntu 26.04 Resolute (arm64) | Tier 1 [d][a] | |
| Ubuntu 24.04 Noble (amd64) | Tier 3 [a] | Tested only; no binary packages |
| Windows 11 (VS2022) | Tier 1 | |
| RHEL 10 | Tier 2 [d][a] | |
| macOS, Debian Trixie, Yocto | Tier 3 | |

Footnote interpretation TBD ([d] likely "Debian binary packages provided"; [a] likely "tested in CI"). Cite REP-2000 (https://www.ros.org/reps/rep-2000.html) when drafting the fork's CLAUDE.md.

**Implication**: Lyrical fork targets Kubuntu 26.04 Resolute as host and guest distro. The pairing is correct.

## Findings about Trossen's install machinery

- **Install script's valid-distros list is stuck at galactic/humble/rolling** (`xsarm_amd64_install.sh:20-26`). **Even `iron` and `jazzy` are not officially installable via the script** — Trossen stopped maintaining the installer past Humble, consistent with [[project_pincherx100_eol]].
- **Script is identical across `main`, `iron`, `jazzy`, `rolling`** — no branch has a more-evolved installer.
- **`iron`/`jazzy`/`rolling` source branches share commits** in cherry-pick/merge lockstep — see [[project_trossen_repos_local]].
- **px100 model files intact** in all four ROS-2 branches (32 files per branch in `interbotix_ros_manipulators`). No resurrection needed for the Lyrical port.

## Recommended port strategy

- **Source base**: pin `interbotix_ros_manipulators` / `_core` / `_toolboxes` to the latest `jazzy` SHA. Don't use `rolling` — same code, misleading name.
- **Installer patch surface (~15-25 lines)**:
  - Add `'lyrical'` to `ALL_VALID_DISTROS` and `ROS2_VALID_DISTROS` (script L20, L22).
  - Add a `RESOLUTE_VALID_DISTROS=('lyrical')` array (around L24-26).
  - Add a case branch for Ubuntu 26.04 in the `$UBUNTU_VERSION` switch (around L123+).
  - Either substitute `jazzy` for `$ROS_DISTRO_TO_INSTALL` in the `git clone -b` calls (L216-218), or create our own `lyrical` branches in mirror repos.
- **Forward-port surface**: colcon build of jazzy-era source against ROS 2 Lyrical's API. Unknown size until tried inside a Lyrical guest. Expected: deprecation warnings, occasional API rename, occasional message-structure churn. One-LTS-jump scope.

## Risk shape

| Risk | Verdict |
|---|---|
| Installer patch | Low. Mechanical, small surface. |
| px100 model resurrection | **None.** Files intact. |
| Trossen branch death | **None.** Alive, just slow. |
| Source-tree API compat (jazzy → Lyrical) | **Medium.** Tractable but unknown size until first colcon run. |
| Lyrical apt packages on Resolute | **Low.** Tier-1 with `[d]` = Debian packages provided. Should resolve via `apt install ros-lyrical-*`. |

## What we deliberately have not done yet

- Read the install script cover-to-cover. 495 lines. Becomes Phase-3a of the Lyrical fork: produce a section-by-section patch checklist.
- Audited `package.xml` files on `jazzy` for declared ROS dependencies that may have been renamed in Lyrical. Phase 3a/3b work.
- Run rosdep / colcon dry-runs against a Lyrical install. Needs a Lyrical guest first.
- Cloned `Interbotix/apriltag_ros` (`ros2-port` branch) — only needed for the perception phase, which is deferred. See [[project_trossen_repos_local]] for full list of install-script-time clones beyond the three core Trossen repos.

Related: [[project_pincherx100_eol]], [[project_trossen_repos_local]], [[project_lyrical_fork_plan]].
