# Memory index — pincherx-100-runbook-lyrical-luth

## User
- [User QEMU experience](user_qemu_experience.md) — first QEMU project on Ubuntu; wants step-by-step guidance and tool suggestions surfaced as relevant.

## Feedback (working conventions)
- [Runbook-first, not auto-execute](feedback_runbook_first.md) — every phase produces a reproducible runbook doc; I draft, user runs commands.
- [Defaults unless deviation is necessary](feedback_defaults_first.md) — use the tool's default path/port/name unless there's a concrete reason to override.
- [Primary upstream sources only](feedback_primary_sources_only.md) — citations in project artifacts must come from primary upstream docs.
- [Don't re-litigate user choices](feedback_dont_relitigate_user_choices.md) — past locale/timezone/package picks are deliberate unless user says otherwise; don't surface them as "defaults to fix".
- [Runbook completeness](feedback_runbook_completeness.md) — list the full canonical command sequence every time the user re-runs a phase; never silently drop "no-op" steps.
- [In-repo memory is the source of truth](feedback_in_repo_memory_source.md) — edit `.claude-memory/` in the repo (not system-side); the bootstrap script is one-way repo → system.

## Project — current state (read these first on session resume)
- [Session handover — Phase 2 blocked on OVMF Secure Boot](project_state_session_handover.md) — Calamares install completed 2026-05-17 evening; first boot of runtime XML failed at OVMF BdsDxe with "Access Denied — rejected probably by Secure Boot". Fix is a small XML edit + redefine. Calamares walkthrough deltas captured for Phase 2 commit. **Read first on resume.**
- [Host install state (Resolute 26.04 — Phase 1 complete)](project_host_install_state.md) — full install + verify gate state on host `bluecorn`; DRI numbering matches Noble (corrected — no inversion).

## Project — Lyrical port (core context for this fork)
- [PincherX-100 discontinued by Trossen](project_pincherx100_eol.md) — "THIS PRODUCT HAS BEEN DISCONTINUED" banner at trossenrobotics.com/pincherx100. Why this fork exists.
- [Trossen repos — branch landscape](project_trossen_repos_local.md) — manipulators/core/toolboxes branch landscape; jazzy is canonical source-of-truth for the port.
- [Lyrical port — scoping findings](project_lyrical_port_scoping.md) — REP-2000 platform table (Resolute Tier-1), installer-script staleness, recommended port strategy + risk shape.
- [Lyrical-Luth fork plan](project_lyrical_fork_plan.md) — Phase-0 reset shape, curated memory transfer, Phase 3 reshape into 3a-3f port work.
- [Phase 3a installer inventory](project_phase3a_installer_inventory.md) — section-by-section breakdown of upstream `xsarm_amd64_install.sh`, four patch targets pinpointed, SHA pins verified live 2026-05-18. Read before Phase 3c (patch).

## Project — architecture
- [Host laptop hardware (Dell Precision 3581)](project_host_hardware.md) — Dell Precision 3581, Raptor Lake-P, Intel Iris Xe iGPU + NVIDIA RTX 2000 Ada dGPU (MUXless), IOMMU clean.
- [Host laptop USB topology](project_host_usb_topology.md) — all host ports are USB 3.0; xHCI pass-through controller required in the guest.
- [Network architecture — NAT, no host bridge](project_host_network_wifi.md) — libvirt default NAT; DDS multicast stays in guest; Flutter reaches in-guest Zenoh via host port-forward.
- [Guest graphics — virtio-gpu + virgl, iGPU EGL backend](project_graphics_virtio_gpu_virgl.md) — rviz runs in guest; virtio-gpu + virgl3D pinned to iGPU rendernode.
- [VFIO passthrough feasibility (option 2)](project_vfio_feasibility_inspection.md) — Feasible, ~half day. NOT active; trigger is inadequate rviz on iGPU.
- [KDE Connect virtualmonitor — deferred](project_kdeconnect_virtualmonitor_deferred.md) — desktop extension plugin parked until user has a second physical monitor on the laptop.
- [Guest distro — Kubuntu 26.04 Resolute minimal](project_guest_kubuntu_minimal.md) — Decision: Kubuntu 26.04 LTS Resolute (matches Lyrical Tier-1) with "minimal installation" option.
- [Clipboard solution — KDE Connect over virbr0](project_clipboard_solution.md) — bidirectional clipboard via KDE Connect; spice-vdagent stays for display/resolution only; Plasma 6.8 removes X11 session upstream so X11 path rejected.

## Reference — Ubuntu docs
- [Ubuntu virtualisation docs index](reference_ubuntu_virtualisation_docs.md) — canonical URLs for Ubuntu's QEMU/libvirt/virt-manager pages.

## Reference — KDE Connect operations
- [KDE Connect operations reference](reference_kde_connect_operations.md) — plugins (clipboard/share/sftp/runcommand), file transfer mechanics, allow-list security model, NAT/discovery, gotchas. Project anchors for Phases 2-7.

## Reference — libvirt + virt-manager source (local)
- [libvirt + virt-manager local trees](reference_libvirt_repos_local.md) — local clones at `/home/hugo/ai/context/gitlab/libvirt` (master @ 49abca296b) + `/home/hugo/ai/context/github/virt-manager` (main @ 213b015b2). Grep here before WebFetching primary docs.

## Reference — QEMU source
- [QEMU version pin](qemu_version.md) — local tree pinned commit + path (Humble-host snapshot; may not match Resolute's qemu).
- [QEMU repo map](qemu_repo_map.md) — top-level dir purpose tags.
- [QEMU USB pass-through + xHCI](qemu_usb_passthrough.md) — `usb-host` + `qemu-xhci`; libvirt `<hostdev>` mapping; FT232H gotchas.
- [QEMU KVM accelerator](qemu_kvm_accel.md) — `-accel kvm` plumbing; vCPU thread model.
- [QEMU virtio-blk + virtio-net](qemu_virtio_blk_net.md) — virtio block/net implementation, vhost-net activation.
- [QEMU block / qcow2 / snapshots](qemu_block_qcow2_snapshots.md) — qcow2 format, OFD locks, cross-host shared qcow2 hazards.
- [QEMU networking — tap, bridge, ROS 2 multicast](qemu_networking_tap_bridge.md) — `-netdev tap`, qemu-bridge-helper, sysctls.
- [QEMU CLI ↔ libvirt translation](qemu_cli_libvirt_translation.md) — `qemu-options.hx` as canonical source.
- [QEMU docs/ pointer index](qemu_docs_index.md) — which page in `docs/` for which question.
