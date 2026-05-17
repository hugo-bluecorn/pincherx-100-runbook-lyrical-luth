# Memory index — pincherx-100-runbook-lyrical-luth

## User
- [User QEMU experience](user_qemu_experience.md) — first QEMU project on Ubuntu; wants step-by-step guidance and tool suggestions surfaced as relevant.

## Feedback (working conventions)
- [Runbook-first, not auto-execute](feedback_runbook_first.md) — every phase produces a reproducible runbook doc; I draft, user runs commands.
- [Defaults unless deviation is necessary](feedback_defaults_first.md) — use the tool's default path/port/name unless there's a concrete reason to override.
- [Primary upstream sources only](feedback_primary_sources_only.md) — citations in project artifacts must come from primary upstream docs.

## Project — current state (read these first on session resume)
- [Session handover — Lyrical fork at Phase 0](project_state_session_handover.md) — Phase-0 reset just landed; Phase 1 (host prep on Resolute 26.04) is next. **Read first on resume.**
- [Host install state (Resolute 26.04 — TODO)](project_host_install_state.md) — TODO skeleton; fill on first inventory.

## Project — Lyrical port (core context for this fork)
- [PincherX-100 discontinued by Trossen](project_pincherx100_eol.md) — "THIS PRODUCT HAS BEEN DISCONTINUED" banner at trossenrobotics.com/pincherx100. Why this fork exists.
- [Trossen repos — branch landscape](project_trossen_repos_local.md) — manipulators/core/toolboxes branch landscape; jazzy is canonical source-of-truth for the port.
- [Lyrical port — scoping findings](project_lyrical_port_scoping.md) — REP-2000 platform table (Resolute Tier-1), installer-script staleness, recommended port strategy + risk shape.
- [Lyrical-Luth fork plan](project_lyrical_fork_plan.md) — Phase-0 reset shape, curated memory transfer, Phase 3 reshape into 3a-3f port work.

## Project — architecture
- [Host laptop hardware (Dell Precision 3581)](project_host_hardware.md) — Dell Precision 3581, Raptor Lake-P, Intel Iris Xe iGPU + NVIDIA RTX 2000 Ada dGPU (MUXless), IOMMU clean.
- [Host laptop USB topology](project_host_usb_topology.md) — all host ports are USB 3.0; xHCI pass-through controller required in the guest.
- [Network architecture — NAT, no host bridge](project_host_network_wifi.md) — libvirt default NAT; DDS multicast stays in guest; Flutter reaches in-guest Zenoh via host port-forward.
- [Guest graphics — virtio-gpu + virgl, iGPU EGL backend](project_graphics_virtio_gpu_virgl.md) — rviz runs in guest; virtio-gpu + virgl3D pinned to iGPU rendernode.
- [VFIO passthrough feasibility (option 2)](project_vfio_feasibility_inspection.md) — Feasible, ~half day. NOT active; trigger is inadequate rviz on iGPU.
- [Guest distro — Kubuntu 26.04 Resolute minimal](project_guest_kubuntu_minimal.md) — Decision: Kubuntu 26.04 LTS Resolute (matches Lyrical Tier-1) with "minimal installation" option.

## Reference — Ubuntu docs
- [Ubuntu virtualisation docs index](reference_ubuntu_virtualisation_docs.md) — canonical URLs for Ubuntu's QEMU/libvirt/virt-manager pages.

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
