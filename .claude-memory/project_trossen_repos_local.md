---
name: trossen-repos-cloned-locally-paths-and-branch-landscape
description: "The three Trossen repos (manipulators, core, toolboxes) are cloned at /home/hugo/robots/trossen/PincherX-100/git/ on the Resolute host (2026-05-18). The earlier Noble path at /home/hugo-bluecorn/robots/pincherx_100/git/ is from the Humble project and is NOT this host. Captures their layout, what each contains, and the branch landscape."
metadata: 
  node_type: memory
  type: project
  originSessionId: e23a0e1b-9a5a-4287-bec7-b490569fef6d
---

Cloned 2026-05-18 on the Kubuntu 26.04 Resolute host (`bluecorn`) to enable read-only inspection of the Lyrical port from the host (no VM needed for source inspection, and the patched installer in `installers/` can verify SHA pins against these working copies). The original clones documented in earlier memory at `/home/hugo-bluecorn/robots/pincherx_100/git/` are on the Noble dual-boot partition (Humble project) and not accessible from the Resolute boot.

## Paths and contents (Resolute host)

- `/home/hugo/robots/trossen/PincherX-100/git/interbotix_ros_manipulators/`
  - Source: https://github.com/Interbotix/interbotix_ros_manipulators
  - Contains the install script at `interbotix_ros_xsarms/install/amd64/xsarm_amd64_install.sh` (495 lines on `main`, sha256 `573da970...`).
  - Contains px100 URDF + control packages — 32 px100-tagged files per ROS-2 branch.
- `/home/hugo/robots/trossen/PincherX-100/git/interbotix_ros_core/`
  - Source: https://github.com/Interbotix/interbotix_ros_core
  - The `interbotix_xs_sdk` and `interbotix_xs_msgs` packages — generic DXL motor wrapper, not per-arm.
  - Contains `99-interbotix-udev.rules` (the file needed on the host for Phase 4 U2D2 pass-through in the Humble project, and on any future Lyrical guest).
- `/home/hugo/robots/trossen/PincherX-100/git/interbotix_ros_toolboxes/`
  - Source: https://github.com/Interbotix/interbotix_ros_toolboxes
  - Python helpers, Modern Robotics imports, common utilities. Not arm-specific.

## Branch landscape (all three repos)

| Branch | Status |
|---|---|
| `humble` | Distinct hash per repo. Phase-3 install target for the Humble project. |
| `iron` | Often shares hash with `jazzy`/`rolling` (cherry-picked in lockstep). |
| `jazzy` | Lockstep with `rolling` — same hash in manipulators and core; toolboxes differ only in iron. |
| `rolling` | **Misleading name.** Not tracking ROS rolling daily — mirror of `jazzy` in practice. |
| `main` | Holds the install script + READMEs. Install-script logic identical to `iron`/`jazzy`/`rolling`. |

Older distros (`melodic`, `noetic`, `kinetic`, `galactic`) also exist as branches; not relevant here.

## Most recent commits as of 2026-05-17

| Repo | Last commit on `humble` | Last commit on `jazzy`/`rolling` |
|---|---|---|
| `interbotix_ros_manipulators` | 2025-01-02 `b66d5b9` | 2025-01-02 `01c557d` |
| `interbotix_ros_core` | 2025-01-29 `af18d4f` | 2025-01-29 `41ca735` |
| `interbotix_ros_toolboxes` | 2026-01-14 `f522343` | 2026-01-14 `27f7628` |

Maintenance is **alive but slow** (4-16 months between commits), consistent with [[project_pincherx100_eol]].

## Additional repos the install script clones (NOT cloned locally yet)

Discovered 2026-05-17 by grepping `git clone` calls in the install script:

- **`Interbotix/apriltag_ros`** (branch `ros2-port`) — Trossen fork of the AprilTag detector wrapper. Cloned by the installer **only when the perception flag is set**. Not needed for core Phase 3 (arm control). Clone if/when adding the perception phase to the Lyrical port.
- **`ros-planning/moveit_visual_tools`** (branch `ros2`) — **NOT a Trossen repo.** Upstream MoveIt component. Generic across ROS 2 distros (`ros2` branch doesn't change per distro). Cloned when MoveIt support is enabled.

## Wider Trossen GitHub org landscape (verified 2026-05-17)

50+ repos in `github.com/Interbotix`. Most are archived (old Arbotix-era firmware). Non-archived repos with recent activity:

- The three we cloned — most-recent commit on their `humble/jazzy/rolling` branches 4-16 months old (see table above), but the repos themselves have GitHub-side activity as recent as 2026-05-05.
- `lerobot`, `trossen_slate`, `tr1200_ros`, `dynamixelsdk_xsarm_examples` — Trossen's **current development focus** (AI line + new mobile bases). Not relevant to X-series arms.
- `interbotix_xs_driver` — lower-level driver. Last commit 2024-09. Not cloned by the installer; likely vendored into `interbotix_ros_core` as a submodule or copy.
- `interbotix_ros_calibration` — hand-eye calibration. Last commit 2023-09. Not needed for px100 control.

**Nothing additional from the Trossen org is needed for Lyrical port Phase 3.**

## How to apply

- For Lyrical port work, treat `jazzy` as the canonical source-of-truth branch. Pin a SHA (e.g. `01c557d` for manipulators) in the patched installer rather than chasing branch tips.
- The `rolling` branch is NOT a faster-moving alternative; ignore the name.
- The install script lives only on `interbotix_ros_manipulators` — patching scope is one file.
- The udev rules live on `interbotix_ros_core`. Same file is already on the Humble guest at `/etc/udev/rules.d/99-interbotix-udev.rules`. Reusable for Lyrical.
- These are read-only clones for now. If the user later wants to push patches, fork on GitHub and add a second remote.

Related: [[project_pincherx100_eol]], [[project_lyrical_port_scoping]].
