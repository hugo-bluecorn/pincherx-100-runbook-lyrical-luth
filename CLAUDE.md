# PincherX-100 ROS 2 Lyrical Luth Setup (Community Port)

## Project goal

Stand up a development environment to operate a single Trossen Interbotix
PincherX-100 robotic arm from a laptop, using **ROS 2 Lyrical Luth** —
the LTS release for May 2026. The PincherX-100 has been [discontinued by
Trossen](https://www.trossenrobotics.com/pincherx100); Trossen's installer
(`xsarm_amd64_install.sh`) stops at Humble. This project is a community
port: patch the installer + Trossen source to build against Lyrical so
existing PincherX-100 hardware stays usable on the latest LTS ROS distro.

A downstream Flutter + Zenoh client (Bluecorn) consumes the arm's ROS
topics over the network without disrupting the (now community-maintained)
control path.

## Forked from

This project is a fork of the Humble-targeted runbook at
https://github.com/hugo-bluecorn/pincherx-100-runbook (parent commit
`e2200ba`, "Add Phase 3 (Trossen software install) runbook"). The Humble
fork is preserved untouched; the Lyrical fork carries the same
architecture decisions forward, edits where they diverge (Ubuntu 26.04
Resolute host + guest, ROS Lyrical), and reshapes Phase 3 into a port
workstream.

## Architecture (decided)

- **Host**: Kubuntu 26.04 LTS Resolute. (The Humble project used Kubuntu
  24.04 Noble. The user dual-boots both; the Lyrical fork lives on the
  26.04 partition because ROS 2 Lyrical's Tier-1 host platform per
  [REP-2000](https://www.ros.org/reps/rep-2000.html) is Ubuntu 26.04
  Resolute, with both `[d]` (Debian packages) and `[a]` (CI tested).)
- **Guest**: Kubuntu 26.04 LTS Resolute desktop in QEMU/KVM, installed
  with the installer's "minimal installation" option, managed via libvirt
  and virt-manager. Resolute is ROS 2 Lyrical's Tier-1 platform with
  binary Debian packages. KDE Plasma chosen over GNOME to match the
  target Bluecorn end-user environment.
- **Robot**: Trossen Interbotix PincherX-100 — **discontinued upstream**
  per https://www.trossenrobotics.com/pincherx100 (banner: *"THIS PRODUCT
  HAS BEEN DISCONTINUED"*). Trossen recommends ViperX 300 S or
  WidowX 250 S as successors for new buyers. Existing PincherX-100
  hardware continues to work; this project keeps it usable on Lyrical.
- **Robot interface**: U2D2 USB-serial adapter (FTDI FT232H, vendor
  `0x0403`, product `0x6014`) passed through to the guest via libvirt
  `<hostdev>`. Host also gets the udev rules so `/dev/ttyDXL` enumerates
  correctly before pass-through.
- **Camera**: Intel RealSense D415 via USB 3.0 pass-through. Deferred
  until the arm control path is verified end-to-end.
- **Graphics**: rviz and other 3D ROS 2 GUI tooling run **inside** the
  guest. Initial path: `virtio-gpu` with virgl3D acceleration; SPICE
  display with `<gl enable='yes'/>`. No GPU passthrough, no IOMMU, no
  kernel-parameter changes. Per [Ubuntu's GPU-virtualisation-with-QEMU/KVM
  page](https://ubuntu.com/server/docs/how-to/graphics/gpu-virtualization-with-qemu-kvm/),
  this is the right path for a laptop with integrated graphics that
  needs in-guest 3D without dedicated-GPU passthrough. Higher-performance
  options (VFIO passthrough of the dGPU, GVT-g, etc.) are deferred to a
  future exploration track and revisited if rviz performance proves
  inadequate.
- **Network**: libvirt default NAT (`virbr0`). DDS multicast stays
  inside the guest; the only flow that exits is Zenoh unicast, reachable
  via host port-forward. RMW: default FastDDS unless Lyrical has shifted
  defaults — verify at Phase 3 install time.
- **External middleware**: zenoh-bridge-ros2dds standalone binary inside
  the guest, exposing ROS topics/services/actions over Zenoh
  keyexpressions to the Flutter client. Match Zenoh versions across
  bridge, zenohd (if used), and zenoh-dart on the Flutter side.
- **Install method**: **patched fork** of Trossen's
  `xsarm_amd64_install.sh`. Trossen's upstream installer stops at Humble
  ([source](https://raw.githubusercontent.com/Interbotix/interbotix_ros_manipulators/main/interbotix_ros_xsarms/install/amd64/xsarm_amd64_install.sh)).
  Phase 3 of this project ports it to Lyrical: patches the valid-distros
  list, adds Resolute (Ubuntu 26.04) handling, substitutes Trossen source
  branches from `humble` to a pinned `jazzy` SHA (`01c557d` for
  manipulators, `41ca735` for core, `27f7628` for toolboxes as of
  2026-05-17). Patched installer lives in `installers/` once Phase 3
  completes.

## Implementation phases (in order)

1. **Host preparation** — install `qemu-system-x86`, `libvirt-daemon-system`,
   `virt-manager` on Kubuntu 26.04 Resolute. Verify KVM. Verify default
   NAT network (`virbr0`) is autostarted.
2. **Guest provisioning** — create Kubuntu 26.04 Resolute guest with
   4 vCPU, 8 GB RAM, 60 GB virtio-blk, virtio-net on default NAT,
   `qemu-xhci`, virtio-gpu + virgl. Install from the Kubuntu 26.04
   desktop ISO using "minimal installation." Take a file-based
   qcow2+NVRAM backup of the clean install.
3. **Trossen software install — PORT.** This is the project's research
   phase. Multi-step:
   - **3a**: Inventory the upstream install script
     (`xsarm_amd64_install.sh`); produce a section-by-section patch
     checklist.
   - **3b**: Confirm the Trossen source-branch substitution strategy
     (SHA-pin to `jazzy` tip per the scoping findings).
   - **3c**: Fork the installer to
     `installers/xsarm_amd64_install_lyrical.sh`. Patch valid-distros
     list, add Resolute (Ubuntu 26.04) handling, substitute pinned
     `jazzy` SHAs for the `git clone -b $DISTRO` calls.
   - **3d**: Run the patched installer in the Resolute guest. Capture
     and document every colcon build failure.
   - **3e**: Verify with `ros2 pkg list | grep '^interbotix' | wc -l`.
     The Humble project hit 27; Lyrical may differ — record whatever
     count we hit and explain any delta.
   - **3f**: Commit the working patched installer + a `PORT-NOTES.md`
     describing every delta from upstream.
4. **Hardware integration** — extract the udev rules from the guest
   install and apply them on the 26.04 host so the U2D2 enumerates as
   `/dev/ttyDXL`. Attach the U2D2 to the guest via libvirt `<hostdev>`.
5. **Functional verification** — power on the arm. Launch
   `interbotix_xsarm_control` for the px100 model. Run torque on/off
   services and the bartender demo. Confirm joint state telemetry,
   motion commands, clean shutdown. Launch rviz with the PincherX-100
   URDF and confirm 3D visualization renders via virtio-gpu/virgl.
6. **Golden image** — `virt-clone` the working VM. Preserve the original
   untouched.
7. **Zenoh bridge integration** — install zenoh-bridge-ros2dds standalone
   binary inside the guest. Verify the Flutter app subscribes to arm
   topics over Zenoh keyexpressions.

## Out of scope

- ROS 2 distros newer than Lyrical Luth (a new cycle begins when
  Lyrical's successor ships)
- Docker for the runtime control path (evaluated, rejected)
- Multi-arm or ALOHA-style configurations
- PREEMPT_RT / Ubuntu Pro real-time kernel
- Gazebo simulation parity
- Perception integration before arm control is verified

## Key constraints

- **PincherX-100 is officially discontinued.** Trossen will not be
  porting their installer or source to newer ROS distros. Citation:
  https://www.trossenrobotics.com/pincherx100 ("THIS PRODUCT HAS BEEN
  DISCONTINUED" banner). Community port is the only path forward for
  existing owners.
- **Trossen's installer stops at Humble.** The script's valid-distros
  list ends at `galactic humble rolling` across all branches; iron and
  jazzy are not officially installable via the script either. Our
  patched fork is the first Lyrical-supporting installer for the
  PincherX-100.
- **Trossen source branches `jazzy` and `rolling` are near-identical** —
  cherry-picked in lockstep. Pin to `jazzy`; the `rolling` name is
  misleading (not tracking ROS rolling daily).
- **Trossen does not officially support VM-based installs.** Hardware-side
  issues (motor calibration, U2D2 firmware) escalate to ROBOTIS, not
  Trossen, and are unaffected by the VM boundary.
- **Snapshots and USB pass-through interact badly.** Detach the U2D2
  before live snapshots; reattach after.
- **Domain XML is canonical.** All libvirt VM definitions live in
  version control as XML.

## Working conventions

- **RTFM before instructing.** Fetch and read actual documentation,
  READMEs, or source before recommending commands.
- **Be precise, not lazy.** Verify line numbers, file paths, command
  flags, package versions, URL schemes.
- **Lead with the primary action.** Optional alternatives, tangents,
  and edge cases are separated under an "Extras" subheading.
- **Snapshot before destructive operations.** File-based qcow2+NVRAM
  backups — single-file cross-host portable and they survive
  `virsh undefine`. (libvirt 12.x technically supports internal
  snapshots on EFI VMs with qcow2-format NVRAM, but file-based wins
  on undefine-survival and cross-host portability; see Phase 2 Step 7
  for the rationale.)
- **Primary upstream sources only** for citations in project artifacts.
  Third-party blogs are not citations.
- **Defaults unless deviation is necessary.** Use tool defaults
  (libvirt's `default` network, `/var/lib/libvirt/images/`, etc.).

## Risk floor

If the Phase-3 port fails (Lyrical API delta too large to patch
tractably), this project still produces a reproducible "ROS 2 Lyrical
on Kubuntu 26.04 Resolute guest, no PincherX-100 driver" base. Anyone
landing here with a PincherX-100 can refer to the Humble fork at
https://github.com/hugo-bluecorn/pincherx-100-runbook as the
known-working baseline.

## References

- Trossen X-series docs (ROS 2):
  https://docs.trossenrobotics.com/interbotix_xsarms_docs/
- Trossen ROS 2 packages page:
  https://docs.trossenrobotics.com/interbotix_xsarms_docs/ros2_packages.html
- Trossen install script (upstream):
  https://raw.githubusercontent.com/Interbotix/interbotix_ros_manipulators/main/interbotix_ros_xsarms/install/amd64/xsarm_amd64_install.sh
- PincherX-100 discontinuation notice (primary source for EOL):
  https://www.trossenrobotics.com/pincherx100
- ROS 2 Lyrical Luth installation:
  https://docs.ros.org/en/lyrical/Installation.html
- REP-2000 (ROS 2 platform support):
  https://www.ros.org/reps/rep-2000.html
- Eclipse Zenoh ROS 2 DDS bridge:
  https://github.com/eclipse-zenoh/zenoh-plugin-ros2dds
- Humble project (parent fork — known-working baseline):
  https://github.com/hugo-bluecorn/pincherx-100-runbook
