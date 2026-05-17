---
name: Network architecture — NAT, no host bridge needed
description: Host stays on Wi-Fi. Guest uses libvirt default NAT (virbr0). All DDS multicast stays inside the guest. Flutter client reaches the in-guest Zenoh bridge via a host port-forward, configured at integration time.
type: project
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
**Decision (2026-05-09):** Drop the "bridged libvirt network"
requirement that was originally in `CLAUDE.md`. Use libvirt's default
NAT network (`virbr0`) for the guest. The host's Wi-Fi is its only
network and stays untouched.

**Why:**
- All DDS participants live inside the guest: ROS 2 nodes plus the
  `zenoh-bridge-ros2dds` process. DDS multicast discovery happens on
  the guest's loopback. Multicast never has to traverse the host
  boundary.
- The only data flow that leaves the guest is Zenoh, which is TCP
  (or QUIC) unicast. The Flutter client is told the connection
  endpoint at app-launch time (host IP : port), so no auto-discovery
  / no multicast scouting is needed across the boundary.
- Removing the host-bridge requirement also removes the Wi-Fi
  bridging hazard entirely (802.11 won't carry frames with the VM's
  source MAC). Win-win.

**How to apply:**
- Phase 1 host preparation: install qemu-kvm, libvirt, virt-manager
  only. Drop `bridge-utils` (not needed). Do NOT create a host
  bridge. Do NOT touch netplan / NetworkManager. The default
  libvirt NAT network comes up automatically once libvirtd starts.
- Phase 2 guest provisioning: NIC attaches to libvirt's default
  network (`<source network='default'/>`) — that's the NAT network.
- Future Flutter integration: when the Flutter client needs to
  reach the in-guest Zenoh listener, add a single host→guest
  port-forward (typically TCP/7447). libvirt has a "hostfwd"-style
  mechanism via the network XML or `iptables` rules. Document
  exactly when we get there, not before.
- The `reference/wifi-bridging-problem.md` doc explaining the L2
  Wi-Fi limitation is *still useful* to keep — anyone forking the
  runbook for a multi-host ROS 2 deployment will hit it.

**Trade-off accepted:**
- If we later want a ROS 2 node *outside* the guest (rviz on the
  host, another robot on the LAN), DDS multicast won't reach it
  through NAT. We'd revisit the bridging path then. Not blocking
  for the project's stated scope.
