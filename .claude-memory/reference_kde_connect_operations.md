---
name: kde-connect-operations
description: "Operational reference for KDE Connect as used in this project — plugins, file transfer, run command, pairing, NAT compatibility, gotchas. Plasma 6.6 / Kubuntu 26.04 Resolute host ↔ guest."
metadata: 
  node_type: memory
  type: reference
  originSessionId: 0d93279b-67b2-46e7-9292-71e00ee8fe32
---

## What this is

KDE Connect (`kdeconnectd` daemon + `kdeconnect-app` GUI + `kdeconnect-cli`) pairs devices on the same L2/LAN segment over **TLS-encrypted TCP** and exchanges newline-delimited JSON packets driving a plugin model — clipboard, file share, SFTP browse, command execution, etc. This project uses it as the **bidirectional clipboard solution** between the Resolute host and the Resolute KVM guest (spice-vdagent has no Wayland clipboard READ path; see [[project_clipboard_solution]]). Same pairing also unlocks file transfer and remote command triggering for Phases 3-7. Authoritative protocol spec: [kdeconnect-meta `protocol.md`](https://invent.kde.org/network/kdeconnect-meta/-/blob/master/protocol.md).

## Plugin reference (project-relevant subset)

Plugins shipped on Plasma 6 / kdeconnect 25.12 — full list at the [kdeconnect-kde `plugins/` directory](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/). Listed here in order of project relevance; **out-of-scope** plugins (multimedia control, presenter, virtual monitor, telephony, MPRIS, battery, notifications, etc.) exist but are not described.

| Plugin | UI label | What it does | How to use | Gotchas |
|---|---|---|---|---|
| `clipboard` | Clipboard | Auto-sync text clipboard each direction. **Text only — images NOT supported** ([UserBase](https://userbase.kde.org/KDEConnect)). | Plugin Settings → Clipboard → "Automatic sync". | Replaces SPICE Wayland-read gap; no config beyond pairing. |
| `share` | Share and Receive | Push files/URLs/text over a dedicated TLS sub-connection. | Dolphin right-click → "Send via KDE Connect", or `kdeconnect-cli --share <path> -d <id>`. Or "Share File" button in device card. | Default landing dir = `~/Downloads` (`QStandardPaths::DownloadLocation`); overridable via `incoming_path` config with `%1` = sender device name ([shareplugin.cpp](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/share/shareplugin.cpp)). No documented hard size limit. |
| `sftp` | Remote filesystem browser | Mounts remote device as SFTP filesystem at KIO `kdeconnect://<deviceId>/`, visible in Dolphin Places. | Plugin enabled on **the side being browsed** (it becomes the SFTP server); from the browsing side, click "Browse this device" in device card. | Both ends need plugin enabled. No `openssh-server` install needed — kdeconnect spawns the SFTP server itself ([sftpplugin.cpp](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/sftp/sftpplugin.cpp)). Desktop-side SFTP-server support historically targeted mobile filesystems first — verify both directions before relying on guest-as-server. |
| `runcommand` | Run commands | Executes pre-defined shell commands. **Receiver-side allow-list, not arbitrary exec.** | On the box that will execute: KDE Connect Settings → device → Plugin Settings → Run Commands → Add. From the other end, device card → Run command submenu. CLI: `qdbus org.kde.kdeconnect /modules/kdeconnect/devices/<id>/runcommand runCommand <cmd-uuid>`. | See "Run command" section below. |
| `findthisdevice` | Find Device / Ring | Plays alarm tone on target. | Click "Ring" / "Find Device" in device card. | Pure convenience. |
| `ping` | Send Ping | Sends a `kdeconnect.ping` packet → notification. | `kdeconnect-cli --ping -d <id>` or device card "Send ping". | Cheapest connectivity check. |
| `lockdevice` | Lock | Locks remote desktop session. | Device card → Lock. | Minor convenience, off-path. |
| `mousepad`/`remotekeyboard` | Virtual Input / Remote Input | Remote pointer + keyboard injection. | Plugin Settings → Virtual Input. | **Wayland-touchy** — uses KWin's FakeInput protocol on Wayland; most likely plugin to surface Wayland-vs-X11 differences. Off-path for this project (use virt-manager SPICE instead). |

## File transfer mechanics (Share + SFTP)

**Wire**: packets are newline-delimited JSON over the TLS-upgraded control connection. Binary payloads stream over a **separate TLS sub-connection** the sender announces in `payloadTransferInfo.port` ([protocol.md](https://invent.kde.org/network/kdeconnect-meta/-/blob/master/protocol.md)). That port also draws from 1714–1764.

**Share plugin landing**: `~/Downloads` on Resolute by default. Override per-device via config key `incoming_path` (supports `%1` for sender device name) ([shareplugin.cpp](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/share/shareplugin.cpp)).

**Browse this device (sftp)**: mounts via Dolphin Places at `kdeconnect://<deviceId>/`. Both ends need `sftp` plugin enabled. Project use case: browsing guest's ROS workspace from host's Dolphin without `scp` ceremony.

**Practical limits**: no documented hard cap. Multi-MB files (ROS launch files, yaml configs, log tarballs) are well within comfortable range over virbr0.

## Run command — definition + security model

**Definition is receiver-side.** On the box that will execute (e.g. the guest, for ROS launches): KDE Connect Settings → device → Plugin Settings → "Run commands" → Add. Each entry is `{name, command}`; persisted as a JSON blob under config key `commands` in the per-device config under `~/.config/kdeconnect/<deviceId>/` ([runcommandplugin.cpp](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/runcommand/runcommandplugin.cpp), [kdeconnectconfig.cpp](https://lxr.kde.org/source/network/kdeconnect-kde/core/kdeconnectconfig.cpp)).

**Execution**: `QProcess::startDetached("/bin/sh", {"-c", <command>})` on Linux. Three consequences:

1. **Fire-and-forget** — stdout/stderr/exit-status NOT returned to sender. If feedback is needed, the command itself must write to a file the sender then pulls via `sftp`/`share`.
2. **Runs as the kdeconnectd user** (the Plasma user, unprivileged). Anything needing root requires explicit `sudo` in the command string + configured NOPASSWD sudoers entry.
3. **Sender cannot execute arbitrary commands** — only the receiver's allow-list. Sender picks an entry by UUID from the published list; not free-form string injection.

**Project examples** (define on guest receiver, trigger from host):
- `colcon build --symlink-install` — Phase 3 patched-installer rebuilds.
- `source install/setup.bash && ros2 launch interbotix_xsarm_control xsarm_control.launch.py robot_model:=px100` — Phase 5 arm-control launch.
- `journalctl --user -u kdeconnectd -n 100 --no-pager > /tmp/kdeconnect.log` — diag dump, then `share` the file back.

## Pairing + transport

**Ports**: 1714–1764 TCP+UDP. **UDP 1716** is the discovery broadcast port specifically; the rest of the range covers TCP control + dynamic payload sub-connections ([UserBase](https://userbase.kde.org/KDEConnect), [protocol.md](https://invent.kde.org/network/kdeconnect-meta/-/blob/master/protocol.md)). Open the whole range when firewalls are involved, not just 1714.

**Discovery**: dual-path. UDP broadcast of `kdeconnect.identity` to local subnet on **UDP 1716**, plus mDNS service advertisement on `_kdeconnect._udp`. Manual peer addition via `customDevices=<ip>` in `~/.config/kdeconnect/config` when broadcast doesn't propagate.

**libvirt NAT (virbr0) compatibility**: HOST and GUEST sit on the same L2 segment of `virbr0` (192.168.122.0/24 by default). UDP broadcast works across it without port-forwarding — confirmed by this project's working pairing on 2026-05-18. If KDE Connect ever needs to traverse from virbr0 to the upstream LAN (e.g. for the Flutter Zenoh client on a phone), that crosses the NAT and **does** need explicit port-forwarding of 1714–1764.

**Pairing flow** ([protocol.md](https://invent.kde.org/network/kdeconnect-meta/-/blob/master/protocol.md)): TOFU + TLS certificate pinning. Initiator sends `kdeconnect.pair {pair: true, timestamp}` (must accept within 30 min); both sides prompt; on accept, each stores the **other's TLS cert** in `trusted_devices`. Subsequent connections re-validate against the pinned cert. TLS upgrade mandatory after identity exchange; minimum TLS 1.2 ([KDE Connect Privacy Policy](https://community.kde.org/KDEConnect/PrivacyPolicy)).

**Local cert/config storage** ([kdeconnectconfig.cpp](https://lxr.kde.org/source/network/kdeconnect-kde/core/kdeconnectconfig.cpp)):

```
~/.config/kdeconnect/
├── privateKey.pem           # local device private key (mode 0600)
├── certificate.pem          # local device TLS cert
├── config                   # INI: deviceId, deviceName, customDevices
├── trusted_devices          # INI grouped by peer deviceId, each holds peer cert
└── <deviceId>/              # per-device plugin config (incl. runcommand `commands` blob)
```

## Operational gotchas

- **`kdeconnectd` autostart on Plasma 6**: under Plasma 6 + systemd boot (Resolute default), `kdeconnectd` autostarts as a **systemd user unit** wired into `plasma-workspace.target` ([Plasma+systemd-boot wiki](https://invent.kde.org/plasma/plasma-workspace/-/wikis/Plasma-and-the-systemd-boot)). Check with `systemctl --user status kdeconnectd`. Older XDG-autostart references in user-facing docs are stale for Plasma 6.

- **Pairing survives reboots, reinstalls, IP changes** — all key off deviceId + pinned cert, NOT IP. virbr0 DHCP lease churn is fine; the next discovery cycle re-locates by deviceId. `~/.config/kdeconnect/` survives `apt purge` since it's in the user's homedir.

- **VM cloning collision**: if you `virt-clone` the guest, both clones share the same `privateKey.pem` and deviceId. **Before bringing both up simultaneously**, delete `~/.config/kdeconnect/` on the clone, restart `kdeconnectd`, and re-pair from scratch. Or remove the pairing config BEFORE cloning so both clones generate fresh identities.

- **Bluez "Cannot find Bluez 5 adapter" log spam** is harmless on hardware without a Bluetooth adapter (or VMs without BT pass-through) ([KDE Discuss thread](https://discuss.kde.org/t/kdeconnectd-spams-journal-log-about-missing-bluetooth/45995)). kdeconnect tries the Bluez backend at startup, fails, falls back to LAN. Workaround: uncheck the Bluetooth backend in KDE Connect settings — note the setting is NOT persistent across reboots per the upstream thread; track as accepted noise rather than fight it.

- **Tray icon vs `kdeconnect-app`**: on Plasma 6, the indicator appears in the System Tray plasmoid. If the tray entry is missing on a fresh install: right-click Plasma system tray → **Configure System Tray** → Entries → ensure "KDE Connect" is set to **Shown** (sometimes lands as Hidden by default). Daemon running + no tray entry ≠ daemon broken — verify with `kdeconnect-cli -l --refresh`. The `kdeconnect-indicator` binary that the UserBase wiki mentions is for **non-KDE desktops** (Budgie/Cinnamon/LXDE/Pantheon/Unity) — do not install on Plasma 6.

- **Daemon shell-output discipline**: when starting `kdeconnectd` manually from a Konsole, always redirect output to silence Bluez spam: `kdeconnectd </dev/null >/dev/null 2>&1 & disown`. Otherwise the Konsole gets flooded.

- **`virbr0` firewall posture**: libvirtd's nftables rules place `virbr0` in a trusted zone by default. If you later add host `ufw` / firewalld rules with default-deny on virbr0, open 1714–1764 TCP+UDP explicitly.

- **IPv4-only**: KDE Connect on Resolute is happy on IPv4. virbr0 is IPv4-only by default; no IPv6 setup needed.

## Where this project uses KDE Connect (anchors for the runbook)

- **Phase 2 Step 6** (current): install + pair + Clipboard plugin → primary purpose, replaces SPICE Wayland clipboard gap.
- **Phase 3** (Trossen port, 3a-3f): Share File for moving the patched installer + PORT-NOTES.md drafts between host and guest during iterative debugging. Run command entries for `colcon build`, `colcon test` triggered from host.
- **Phase 4** (U2D2 USB pass-through): not used directly.
- **Phase 5** (functional verification): Run command entries for the standard launches (`xsarm_control`, bartender demo). Browse this device to inspect ROS log files in `~/.ros/log/` without `scp`.
- **Phase 6** (golden image / virt-clone): **clone-time hazard** — strip `~/.config/kdeconnect/` from the clone before bringing both up, or both share the same deviceId.
- **Phase 7** (zenoh-bridge): not used directly — the Flutter client talks to Zenoh, not KDE Connect. But the host↔guest dev loop continues to benefit.

## Primary sources

- [KDE Connect — KDE UserBase Wiki](https://userbase.kde.org/KDEConnect)
- [KDE Connect — KDE Community Wiki](https://community.kde.org/KDEConnect)
- [KDE Connect Privacy Policy (TLS, data scope)](https://community.kde.org/KDEConnect/PrivacyPolicy)
- [kdeconnect-meta `protocol.md` (canonical protocol spec)](https://invent.kde.org/network/kdeconnect-meta/-/blob/master/protocol.md)
- [kdeconnect-kde repo (master)](https://invent.kde.org/network/kdeconnect-kde)
- [`plugins/` directory listing — authoritative plugin inventory](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/)
- [`plugins/share/shareplugin.cpp` — landing path semantics](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/share/shareplugin.cpp)
- [`plugins/sftp/sftpplugin.cpp` — KIO mount, Dolphin Places integration](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/sftp/sftpplugin.cpp)
- [`plugins/runcommand/runcommandplugin.cpp` — execution model, allow-list](https://lxr.kde.org/source/network/kdeconnect-kde/plugins/runcommand/runcommandplugin.cpp)
- [`core/kdeconnectconfig.cpp` — local config + cert storage paths](https://lxr.kde.org/source/network/kdeconnect-kde/core/kdeconnectconfig.cpp)
- [Plasma and the systemd boot wiki (autostart model)](https://invent.kde.org/plasma/plasma-workspace/-/wikis/Plasma-and-the-systemd-boot)
- [KDE Discuss — kdeconnectd Bluez 5 adapter log spam](https://discuss.kde.org/t/kdeconnectd-spams-journal-log-about-missing-bluetooth/45995)

See also [[project_clipboard_solution]] (the decision that brought KDE Connect into the project) and [[project_host_network_wifi]] (virbr0 NAT context).
