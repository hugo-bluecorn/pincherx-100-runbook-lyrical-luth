---
name: pincherx-100-discontinued-by-trossen-community-lyrical-port
description: "Trossen has officially discontinued the PincherX-100. Primary-source banner verified 2026-05-17 at https://www.trossenrobotics.com/pincherx100. No upstream maintenance for new ROS distros past Humble; any Lyrical-or-later port is community-driven. Shapes scope, license, public-repo, and target-audience decisions for the Lyrical fork."
metadata: 
  node_type: memory
  type: project
  originSessionId: e23a0e1b-9a5a-4287-bec7-b490569fef6d
---

**Primary source verified 2026-05-17**: https://www.trossenrobotics.com/pincherx100 carries the banner **"THIS PRODUCT HAS BEEN DISCONTINUED"**. No "Buy Now" button for the arm itself; Trossen recommends two successors — ViperX 300 S and WidowX 250 S. A "Product Support" link remains, so basic post-discontinuation support continues, but new development is over.

This is the proximate cause for `xsarm_amd64_install.sh` stopping at Humble — Trossen discontinued the PincherX-100 line before porting the installer past Galactic/Humble.

**Why:** The user pivoted from "rerun the Humble runbook with version bumps" to "port the install script ourselves" specifically because Trossen will not be doing the work upstream. Community port is the only path to running newer ROS distros on existing PincherX-100 hardware.

## Supporting evidence (all consistent with discontinuation)

- **Product page** (primary): https://www.trossenrobotics.com/pincherx100 — "THIS PRODUCT HAS BEEN DISCONTINUED" banner. Cite this as the primary source in the fork's README/CLAUDE.md.
- **ROS 2 packages docs**: https://docs.trossenrobotics.com/interbotix_xsarms_docs/ros2_packages.html — explicitly states "Packages were tested on Ubuntu Linux 20.04 and 22.04 using ROS 2 Galactic and Humble respectively." No mention of Iron, Jazzy, or newer distros.
- **xsarms docs index**: still lists px100 alongside rx200, wx250s, vx300s as a "Supported Robotic Arm" — docs are preserved post-discontinuation but not updated.
- **Main catalog** (`trossenrobotics.com/robotic-arms`): current line is the Trossen AI series; px100 appears only in the legacy Products menu.
- **Installer-script staleness**: `xsarm_amd64_install.sh` valid-distros list ends at `galactic humble rolling` across all branches; iron and jazzy are not officially installable via the script (see [[project_lyrical_port_scoping]]).
- **GitHub repo activity**: three core repos last touched on ROS-2 branches 4-16 months ago; Trossen's active development focus is on `lerobot`, `trossen_slate`, `tr1200_ros` (AI line + new mobile bases — see [[project_trossen_repos_local]]).

## How to apply

- **Frame the Lyrical fork as preservation.** README and Phase-0 reset commit should say "community-maintained from this point; PincherX-100 is discontinued upstream." Cite https://www.trossenrobotics.com/pincherx100 as the primary source.
- **No upstream to wait for.** When weighing "patch now vs wait for Trossen": always patch now. There's no fallback to "Trossen will catch up."
- **Pin Trossen sources to a specific SHA in the patched installer.** Don't track branch tips. Trossen's repos are still alive but slow ([[project_trossen_repos_local]]); pinning is reproducibility hygiene given the discontinuation context.
- **License posture is unaffected.** Trossen source is BSD-3-Clause; discontinuation doesn't change license terms. Our patches keep the BSD-3 copyright header + add a "Modifications" line. Our Apache-2.0 wrapper is compatible.
- **Public-repo posture is strengthened.** Anyone else with this arm hits the same wall. A working Lyrical port has community value beyond the user's personal setup. **User confirmed 2026-05-17: `pincherx-100-runbook-lyrical-luth` will be public.** `.claude-memory/` ships in-repo (curated for portable content; user/host-specific files redacted before commit).
- **Mention successors in the README.** Trossen recommends ViperX 300 S and WidowX 250 S as paths-forward for new buyers. Worth noting in the new repo's README so anyone landing there knows the upstream-blessed alternatives if they don't already own a px100.
- **No vendor-warranty concern.** Custom installer / firmware modifications don't void warranty — product is discontinued. Trossen's "Product Support" link suggests some support continues for existing owners.

Related: [[project_lyrical_port_scoping]], [[project_lyrical_fork_plan]], [[project_trossen_repos_local]].
