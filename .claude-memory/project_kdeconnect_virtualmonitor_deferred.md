---
name: kdeconnect-virtualmonitor-deferred
description: "Deferred exploration — KDE Connect's \"Use device as external monitor\" (virtualmonitor plugin) for desktop extension between host and guest. Trigger is having a second physical monitor on the laptop."
metadata: 
  node_type: memory
  type: project
  originSessionId: 0d93279b-67b2-46e7-9292-71e00ee8fe32
---

**Decision (2026-05-18)**: KDE Connect's `virtualmonitor` plugin ("Use device as an external monitor" in the device card) is **not active** in this project, and Phase 2's Step 6 runbook does not mention it. Re-evaluate once the user has a second physical monitor on the Dell Precision 3581 laptop.

**Why deferred:**
- The plugin extends one device's desktop onto another as a secondary display (backend: typically `krdp` or `gnome-remote-desktop`). It is **not** a replacement for the SPICE viewer's "view the guest's existing Plasma session" use case — different feature with different directionality.
- With only one host display, there's no natural way to use a "secondary monitor on the guest" — host would have nowhere to drag windows TO without already-cramped real-estate.
- spice-vdagent + virt-manager's SPICE display covers the "see the guest" need fully; virtualmonitor would compete with screen real-estate, not augment it.

**What to test when triggered:**
- Direction A — host extends desktop onto guest screen ("guest as external monitor for host"): would let user drag host windows onto the guest's screen real-estate. Mostly novelty given the guest is its own VM.
- Direction B — guest extends desktop onto host screen ("host as external monitor for guest"): more interesting. Would let user drag rviz / dev-tool windows from the guest's primary display onto a host-side window. Could be a productivity win when both eyes are on the same screen workflow.
- Performance under both directions over `virbr0` — RDP encoding adds CPU load vs SPICE's gl=on shared-texture model. Measure for any 3D-heavy workload (rviz with PointCloud2 stream).
- Whether virtualmonitor coexists cleanly with the existing SPICE display (likely yes — different transport, separate windows).

**Status today:** Plugin shipped with `kdeconnect 25.12.x` on Resolute (per [plugins/ listing](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/)). Plugin Settings on either side of the existing pairing will expose its configuration when we choose to enable it.

See also [[reference_kde_connect_operations]] for the full plugin reference (this plugin listed as out-of-scope until triggered) and [[project_clipboard_solution]] for why KDE Connect is in the project to begin with.
