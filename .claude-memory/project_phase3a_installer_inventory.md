---
name: phase3a-installer-inventory
description: Phase 3a deliverable — section-by-section inventory of upstream `xsarm_amd64_install.sh` with the four patch targets pinpointed for the Lyrical port. Compiled 2026-05-18 before Lyrical Luth GA.
metadata:
  type: project
---

Phase 3a's deliverable per `CLAUDE.md`: inventory the upstream installer, produce a section-by-section patch checklist. This memory IS that deliverable.

## Source pin

- **File**: `interbotix_ros_xsarms/install/amd64/xsarm_amd64_install.sh`
- **Repo**: `Interbotix/interbotix_ros_manipulators` (cloned locally — see [[project_trossen_repos_local]])
- **Branch examined**: `main` HEAD as of 2026-05-18, commit `0bb2b0e` (2024-07-10, "Relocate RPi4 rosdep update (#202)")
- **Line count**: 495 lines, 19 KB
- **File sha256**: `573da9700189d85f5746db3024ded70934007a1d6d211ba28e04887736031fe5` (use to detect upstream changes since this inventory)
- **Per project memory**: the install-script logic is identical across `main`, `iron`, `jazzy`, `rolling` branches. `main` chosen here because that's what the upstream README's curl one-liner points at.

## High-level section map

| Lines | Section | Phase 3 relevance |
|---|---|---|
| 7-18 | ANSI color setup | None — cosmetic |
| 20-26 | **Distro arrays** | **PATCH TARGET #1** |
| 33-83 | `_usage` + `help()` | Update help text in patch (add `lyrical` example) |
| 85-92 | `contains_element` helper | None |
| 94-99 | `failed()` helper | None |
| 101-119 | `validate_distro()` | Auto-handled if `lyrical` is in the arrays |
| 121-154 | **`check_ubuntu_version()`** | **PATCH TARGET #2** |
| 156-171 | `install_essential_packages()` | None |
| 173-248 | `install_ros1()` | Dead code for Lyrical path; leave unchanged |
| 250-358 | **`install_ros2()`** | **PATCH TARGET #3** (git clone -b $DISTRO lines) |
| 360-369 | `setup_env_vars()` | None — writes ROS_IP fallback to .bashrc |
| 371-381 | getopts parsing | None |
| 385-403 | **Ubuntu version probe + default-distro select** | **PATCH TARGET #4** |
| 405-407 | Validate calls | None |
| 409-453 | Interactive prompts | Consider patching non-interactive defaults (see flag #5 below) |
| 455-495 | Main install loop | None |

## The four patch targets

### Target #1 — Distro arrays (lines 20-26)

Current upstream:

```bash
ALL_VALID_DISTROS=('melodic' 'noetic' 'galactic' 'humble' 'rolling')
ROS1_VALID_DISTROS=('melodic' 'noetic')
ROS2_VALID_DISTROS=('galactic' 'humble' 'rolling')

BIONIC_VALID_DISTROS=('melodic')
FOCAL_VALID_DISTROS=('noetic' 'galactic')
JAMMY_VALID_DISTROS=('humble' 'rolling')
```

Patch shape:

```bash
ALL_VALID_DISTROS=('melodic' 'noetic' 'galactic' 'humble' 'rolling' 'lyrical')
ROS2_VALID_DISTROS=('galactic' 'humble' 'rolling' 'lyrical')

# ... existing arrays unchanged ...
RESOLUTE_VALID_DISTROS=('lyrical')
```

### Target #2 — `check_ubuntu_version()` (lines 121-154)

Currently only handles `18.04`, `20.04`, `22.04`. Add a `26.04` case:

```bash
26.04 )
  if contains_element "$ROS_DISTRO_TO_INSTALL" "${RESOLUTE_VALID_DISTROS[@]}"; then
    PY_VERSION=3
  else
    failed "Chosen ROS distribution '$ROS_DISTRO_TO_INSTALL' is not supported on Ubuntu ${UBUNTU_VERSION}."
  fi
  ;;
```

Insert between the `22.04` block (currently ends at line 147) and the `*)` catch-all (line 149-151). Update the `*)` failure message to include 26.04 in its enumeration.

### Target #3 — git clone calls in `install_ros2()` (lines 322-324)

Current upstream:

```bash
git clone -b "$ROS_DISTRO_TO_INSTALL" https://github.com/Interbotix/interbotix_ros_core.git
git clone -b "$ROS_DISTRO_TO_INSTALL" https://github.com/Interbotix/interbotix_ros_manipulators.git
git clone -b "$ROS_DISTRO_TO_INSTALL" https://github.com/Interbotix/interbotix_ros_toolboxes.git
```

Trossen doesn't have a `lyrical` branch (and won't — PincherX-100 is discontinued per [[project_pincherx100_eol]]). Replace with SHA-pinned checkouts of jazzy tips:

```bash
git clone https://github.com/Interbotix/interbotix_ros_core.git
( cd interbotix_ros_core && git checkout 41ca735 )
git clone https://github.com/Interbotix/interbotix_ros_manipulators.git
( cd interbotix_ros_manipulators && git checkout 01c557d )
git clone https://github.com/Interbotix/interbotix_ros_toolboxes.git
( cd interbotix_ros_toolboxes && git checkout 27f7628 )
```

SHAs verified live against `origin/jazzy` on 2026-05-18:

| Repo | SHA pin | Date |
|---|---|---|
| interbotix_ros_core | `41ca735` | 2025-01-29 |
| interbotix_ros_manipulators | `01c557d` | 2025-01-02 |
| interbotix_ros_toolboxes | `27f7628` | 2026-01-14 |

The `-b ros2` clone of `moveit_visual_tools` (line 326) **stays unchanged** — that's an upstream MoveIt repo whose `ros2` branch is generic across ROS 2 distros.

The ROS 1 path (lines 216-218) is unreachable for the Lyrical install — leave untouched to minimize diff.

### Target #4 — Default-distro selection (lines 393-403)

Current upstream:

```bash
if [ "$UBUNTU_VERSION" == "18.04" ]; then
  ROS_DISTRO_TO_INSTALL="melodic"
elif [ "$UBUNTU_VERSION" == "20.04" ]; then
  ROS_DISTRO_TO_INSTALL="noetic"
elif [ "$UBUNTU_VERSION" == "22.04" ]; then
  ROS_DISTRO_TO_INSTALL="humble"
else
  echo -e "${BOLD}${RED}Unsupported Ubuntu version: $UBUNTU_VERSION.${NORM}${OFF}"
  failed "Interbotix Arm only works with Ubuntu 18.04 Bionic, 20.04 Focal, or 22.04 Jammy on your hardware."
fi
```

Add `26.04` branch + update the failure message:

```bash
elif [ "$UBUNTU_VERSION" == "26.04" ]; then
  ROS_DISTRO_TO_INSTALL="lyrical"
else
  echo -e "${BOLD}${RED}Unsupported Ubuntu version: $UBUNTU_VERSION.${NORM}${OFF}"
  failed "Interbotix Arm only works with Ubuntu 18.04 Bionic, 20.04 Focal, 22.04 Jammy, or 26.04 Resolute on your hardware."
fi
```

## Observations / flags (not patch targets, but worth knowing)

### Flag #5 — Non-interactive mode forces perception + MATLAB on

Lines 450-453:

```bash
else
  INSTALL_PERCEPTION=true
  INSTALL_MATLAB=true
fi
```

With `-n`, the script unconditionally enables RealSense + AprilTag + ModernRobotics submodule + MATLAB API installs. For our Phase 3 dev loop (run interactively first; `-n` only later for reproducibility checks), this is fine. But if/when we add `-n` to scripted runs, the defaults should be `false`. Either run interactively or flip these in the patch.

### Flag #6 — udev rules installed inside the guest (lines 345-347)

```bash
cd interbotix_ros_core/interbotix_ros_xseries/interbotix_xs_sdk
sudo cp 99-interbotix-udev.rules /etc/udev/rules.d/
sudo udevadm control --reload-rules && sudo udevadm trigger
```

Per [[project_host_usb_topology]] the U2D2 udev rules belong on the **host** (where the FT232H physically attaches), not the guest. The guest sees the pre-mapped device through libvirt's `<hostdev>` pass-through. The script installs the rules in the guest anyway; on Phase 4 we'll need the same rules on the host. **Net effect: rules end up in two places, which is harmless** — the guest's reload is a no-op since there's no /dev/bus/usb match for an actual FT232H VID/PID inside the guest until the pass-through is wired. Don't bother patching this out.

### Flag #7 — Pre-existing upstream log-message bug

Line 264:

```bash
echo "ros-$ROS_DISTRO_TO_INSTALL-desktop-full is already installed!"
```

The ROS 2 path installs `ros-$DISTRO-desktop` (no `-full`), so this log line is wrong. Cosmetic only. Optional bonus fix in the patch (cite the discrepancy in PORT-NOTES.md).

### Flag #8 — apt full-upgrade on line 470

```bash
sudo apt-get update && sudo apt-get -y upgrade
```

This is `apt-get upgrade`, not `apt-get full-upgrade` / `dist-upgrade`. On a fresh minimal install that's just had Phase 2 Step 6a's `apt full-upgrade` done, this run is a no-op. But on a stale system, the script's plain `upgrade` may leave kernel meta-packages held back. Not our problem — Phase 2 took care of system updates. Leave unchanged in the patch.

## Risks for Phase 3d (build + diagnose)

These are surface risks for when we actually run the patched installer in the guest:

| Risk | Surface | Mitigation |
|---|---|---|
| Jazzy→Lyrical ROS 2 API drift breaks colcon build | `colcon build` errors in Trossen packages (rclcpp / message header changes, CMake macro renames) | Iterate source fixes; document each delta in `PORT-NOTES.md` |
| `rosdep update` doesn't recognize `lyrical` immediately | `rosdep install --from-paths src` fails with "no entry for lyrical" | rosdistro repo PR usually lands within hours of release; if delayed, workaround is `--rosdistro lyrical` override or temporary `--skip-keys` for missing deps |
| `ros-lyrical-desktop` apt package not available immediately on May 22 GA | `apt-get install` fails at script line 261 | Open Robotics typically publishes apt packages on or within 24h of GA. Try once, retry next day if needed. |
| Trossen jazzy source has hard pin on packages that were renamed in Lyrical | Build errors referencing missing CMake targets | Common ones: ament_cmake_*, controller_manager, hardware_interface. Iterate. |
| `interbotix_xs_sdk` C++ uses deprecated rclcpp API removed in Lyrical | rclcpp build errors | Likely small. The driver is a thin DXL wrapper. |

Exit metric per `CLAUDE.md`: `ros2 pkg list | grep '^interbotix' | wc -l`. The Humble project hit 27; Lyrical may differ. Record whatever count we get and explain the delta.

## Patched-installer naming + structure (decided per CLAUDE.md)

- Path: `installers/xsarm_amd64_install_lyrical.sh` (project root, sibling of `runbook/` and `vm/`)
- Style: **literal fork**, not a thin wrapper — adopters diff against upstream
- Header comment: fork-from line citing the upstream git SHA + sha256 captured in this memory
- Companion: `installers/PORT-NOTES.md` documenting each delta from upstream + each colcon-build-failure-and-fix from Phase 3d

## What's locally available right now for Phase 3 work

Cloned 2026-05-18 to enable read-only inspection on the Resolute host (and to give the patched installer something to verify SHA pins against):

- `/home/hugo/robots/trossen/PincherX-100/git/interbotix_ros_manipulators/` (main HEAD `0bb2b0e`)
- `/home/hugo/robots/trossen/PincherX-100/git/interbotix_ros_core/` (main HEAD `172841f`)
- `/home/hugo/robots/trossen/PincherX-100/git/interbotix_ros_toolboxes/` (main HEAD `af96d28`)

Each `git checkout jazzy` switches to the SHA-pin commit referenced in Target #3. See [[project_trossen_repos_local]] for the wider branch landscape.
