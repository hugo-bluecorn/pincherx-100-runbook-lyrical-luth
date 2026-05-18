# 02 — Guest provisioning

Stand up the Kubuntu 26.04 LTS Resolute guest on top of the host
KVM/libvirt stack you set up in [Phase 1](01-host-preparation.md). End
state is a freshly installed, network-attached, 3D-accelerated VM
with a clean-install backup pair you can revert to.

> **Origin:** This runbook is the Lyrical-Luth fork's adaptation of
> the [parent Humble project's Phase
> 2](https://github.com/hugo-bluecorn/pincherx-100-runbook/blob/main/runbook/02-guest-provisioning.md),
> which targeted a Kubuntu 22.04 Jammy guest with the Ubiquity
> installer. Substantive Lyrical-specific changes:
>
> - ISO is now Kubuntu 26.04 Resolute desktop (4.7 GiB; the Jammy ISO
>   was 3.9 GiB). Same `cdimage.ubuntu.com` directory layout; the
>   GPG signing key is unchanged from Jammy (still the 2012 key
>   `0xD94AA3F0EFE21092`, verified 2026-05-17 against the actual
>   `SHA256SUMS.gpg`).
> - **Installer changed from Ubiquity (KDE front-end) to Calamares.**
>   Step 4c is a full rewrite for Calamares' modular page flow.
>   Confirmed via `packages.ubuntu.com/resolute/calamares-settings-kubuntu`
>   1:26.04.12 (depends on `calamares` + `qml6-module-qtquick`).
> - The canonical VM XMLs at `vm/pincherx-100-dev*.xml` pin the host
>   DRM render node via the `/dev/dri/by-path/pci-<addr>-render`
>   symlink (the iGPU's stable identifier) rather than a numeric
>   `renderD12N` node, because numeric DRI enumeration order flipped
>   between Noble's kernel 6.x and Resolute's kernel 7.x on this same
>   hardware. The symlink form survives that reordering.
> - OVMF firmware: both XMLs use `<os firmware='efi'/>` autoselection
>   with Secure Boot explicitly disabled via
>   `<feature enabled='no' name='secure-boot'/>` — required so OVMF
>   doesn't reject Kubuntu's signed grub when libvirt regenerates
>   the NVRAM-template-derived firmware state after `undefine`. On
>   Resolute, that feature combination autoselects the **stateless**
>   OVMF variant `/usr/share/ovmf/OVMF.amdsev.fd`. No per-VM
>   `_VARS.fd` NVRAM file is created — Step 7's backup is qcow2
>   only as a result. (Noble's libvirt 10.x autoselected a stateful
>   variant for the same feature set; the XML stays portable but
>   adopters porting to Noble should expect a `_VARS.fd` to appear
>   and adjust backup scripts accordingly.)

## Goal

After this phase:

- A Kubuntu 26.04 LTS Resolute desktop VM named `pincherx-100-dev` is
  defined in libvirt, persistent (`virsh dumpxml pincherx-100-dev`
  returns the domain).
- The VM has 4 vCPU, 8 GiB RAM, a 60 GiB virtio-blk qcow2 disk, a
  virtio-net NIC on libvirt's default NAT network, a `qemu-xhci` USB
  controller, a virtio-gpu video device with virgl3D, and SPICE
  graphics.
- Kubuntu 26.04 LTS Resolute is installed inside the VM via
  Calamares' **minimal install** choice (on the package-chooser
  page), with the install ISO detached and boot order set to
  disk-only.
- spice-vdagent is installed inside the guest; clipboard sharing and
  resolution sync between host (via virt-manager) and guest work.
- 3D acceleration is verified inside the guest (`glxinfo` reports
  virgl as the renderer).
- A file-based clean-install backup of the qcow2 exists so any
  future destructive action can revert. We use file-based copies
  (not `virsh snapshot-create-as`) for cross-host portability and
  undefine resilience — see Step 7 for the rationale. No NVRAM
  file is backed up because this VM uses stateless OVMF firmware
  (see the OVMF note in the "Origin" block above).

## Why this shape

- **Kubuntu 26.04 LTS Resolute desktop, minimal install** — chosen
  in `../CLAUDE.md` to match the Bluecorn end-user environment (KDE
  Plasma) while keeping the qcow2 small and the apt update churn
  low. ROS 2 Lyrical Luth's Tier-1 platform per
  [REP-2000](https://www.ros.org/reps/rep-2000.html) is the
  Resolute *base* (with `[d]` Debian packages and `[a]` CI tested);
  KDE vs GNOME doesn't affect ROS 2 itself.
- **4 vCPU / 8 GiB / 60 GiB** — `interbotix_xsarm_control` is light;
  the guest needs headroom for `colcon build` (parallel C++ compiles
  for `interbotix_*` packages, MoveIt, ros2_control), rviz, and the
  Trossen install script's transient artifacts. 60 GiB is plenty
  for ROS 2 Lyrical + a workspace + future Zenoh bridge; under 30 GiB
  starts to feel cramped after the first few `apt upgrade` cycles.
- **virtio everywhere, q35 + UEFI** — minimum-overhead transports
  and the modern PCIe-based machine type. UEFI (OVMF) is what
  Kubuntu 26.04 expects when installed onto a modern target.
- **`qemu-xhci`** — required by Phase 4: the U2D2 (FT232H, USB 2.0)
  and RealSense D415 (USB 3.0, deferred) both physically attach via
  the host's USB 3.0 ports, so the guest needs a USB 3.0–capable
  controller. Project memory `project_host_usb_topology.md` covers
  the hardware reasoning.
- **virtio-gpu + virgl3D + SPICE** — the Phase 1 doc's graphics
  decision lands here as the actual `<video>` and `<graphics>` XML
  elements. No GPU passthrough; rviz acceleration via virgl is
  sufficient for a small URDF.
- **libvirt's default NAT network** — `../CLAUDE.md` ratifies this
  as the network architecture: all DDS multicast stays bounded to
  the guest, only Zenoh unicast (configured in Phase 7) leaves.

## Adapt

| Aspect | This runbook | If yours differs |
|---|---|---|
| Guest distro | Kubuntu 26.04 LTS Resolute desktop, **minimal install** (Calamares package-chooser page) | Stock Ubuntu/GNOME 26.04: same kernel + archive, same XML — only the installer flow differs (Ubuntu 26.04 desktop uses Subiquity Desktop, not Calamares). Ubuntu 26.04 *Server*: skip the desktop-only steps; you won't get rviz inside the guest unless you install `kubuntu-desktop` later. ROS 2 Lyrical works on all three (Resolute is its Tier-1 platform per REP-2000). |
| RAM / vCPU | 8 GiB / 4 | If the host has ≥16 GiB RAM and is otherwise idle, 12 GiB / 6 vCPU is a comfortable bump. Below 6 GiB you'll start hitting OOM during `colcon build` of MoveIt. |
| Disk size | 60 GiB qcow2 | qcow2 is sparse — virtual size 60 GiB allocates only what the guest writes. Going smaller (40 GiB) is feasible but tight; larger (80–100 GiB) is fine and only pays the disk cost as you fill it. |
| Disk path | `/var/lib/libvirt/images/pincherx-100.qcow2` (libvirt's default location; AppArmor and ownership are pre-configured) | Custom path requires updating `/etc/apparmor.d/local/abstractions/libvirt-qemu` or adding the dir to `/etc/libvirt/qemu.conf` `cgroup_device_acl`. Avoid unless you have storage layout reasons. |
| Network | libvirt default NAT (`default`, `virbr0`) | A bridged setup would need a host bridge — see the parent Humble project's commit history (we deliberately *removed* this requirement). Don't reintroduce it without revisiting `project_host_network_wifi.md`. |
| Host has Wi-Fi only | Fine | Bridged networking on Wi-Fi doesn't work (802.11 won't carry frames with the VM's source MAC). NAT is the only option — stay on this runbook's path. |
| ROS 2 distro | Lyrical Luth (set in CLAUDE.md) | Older ROS 2 distros (Humble, Iron, Jazzy) targeted older Ubuntu LTSes (22.04, 22.04, 24.04 respectively) — see the parent Humble fork for the 22.04 + Humble baseline. |
| Robot model | PincherX-100 (`px100`); guest user pinned to `trossen_px100` | Other Interbotix XSArms (WidowX 250s `wx250s`, ViperX 300s `vx300s`, etc.) work the same way at the XML/install layer — substitute the model identifier in the guest username (`trossen_<model>`) to keep the naming convention. |

## Sources

- libvirt domain XML format reference: https://libvirt.org/formatdomain.html
- libvirt firmware autoselection (`<os firmware='efi'>`): https://libvirt.org/formatdomain.html#bios-bootloader
- Ubuntu Server libvirt how-to: https://ubuntu.com/server/docs/how-to/virtualisation/libvirt/
- Ubuntu Server virt-manager how-to: https://ubuntu.com/server/docs/how-to/virtualisation/virtual-machine-manager/
- Ubuntu Server GPU virtualisation (virtio-gpu + virgl): https://ubuntu.com/server/docs/how-to/graphics/gpu-virtualization-with-qemu-kvm/
- Kubuntu 26.04 LTS Resolute download index (cdimage): https://cdimage.ubuntu.com/kubuntu/releases/26.04/release/
- Kubuntu 26.04 LTS Resolute release announcement: https://kubuntu.org/news/kubuntu-26-04-release-notes/ (release date 2026-04-23; the page does **not** describe the installer flow — the Calamares page sequence below is from the Calamares framework's own conventions and Kubuntu's `calamares-settings-kubuntu` package, verified empirically at install time)
- Calamares (the installer framework Kubuntu Resolute ships): https://calamares.io/ — the `calamares-settings-kubuntu` package at https://packages.ubuntu.com/resolute/calamares-settings-kubuntu pins Kubuntu's per-distro Calamares modules and depends on `calamares` + `qml6-module-qtquick`.
- REP-2000 (ROS 2 platform support — Resolute Tier-1 for Lyrical): https://www.ros.org/reps/rep-2000.html

The two canonical libvirt domain XMLs for this phase live in the repo:

- [`vm/pincherx-100-dev.xml`](../vm/pincherx-100-dev.xml) — post-install steady state (no install media, disk-only boot). **This is the source of truth for the VM definition.**
- [`vm/pincherx-100-dev-install.xml`](../vm/pincherx-100-dev-install.xml) — install-time variant (adds the Kubuntu Resolute ISO as a CDROM and boots from it first). Used once in Step 4, replaced by the canonical XML in Step 5a.

## Prerequisites

- [Phase 1](01-host-preparation.md) complete — `kvm-ok` green, you're
  in `libvirt` and `kvm` groups, `virsh net-list --all` shows
  `default` active and autostart.
- Internet to download the Kubuntu 26.04 LTS Resolute desktop ISO
  (4.7 GiB; ~10-20 minutes on a typical home connection).
- ~70 GiB free under `/var/lib/libvirt/images/` (4.7 GiB ISO + the
  qcow2 grows toward 60 GiB virtual; allow ~30 GiB realistic
  near-term plus headroom for the clean-install backup pair).

---

## Step 1 — Pre-flight inventory

**Why:** Same pattern as Phase 1's Step 2a — confirm the host is
ready before fetching anything large or making destructive changes.
Catches "default network not started," "image dir not writable,"
and "not enough disk" before they bite mid-install.

```sh
$ virsh net-list --all
$ ls -ld /var/lib/libvirt/images/
$ df -h /var/lib/libvirt/images/
$ id $USER | tr ',' '\n' | grep -E 'libvirt|kvm'
$ id libvirt-qemu | tr ',' '\n' | grep render
$ virsh list --all
$ sudo ls -la /var/lib/libvirt/images/   # sudo: dir is mode 0711 root:root by default
# Host DRM topology — hybrid-graphics detection:
$ ls /sys/class/drm/ | grep -E '^card[0-9]+($|-)' | sort
$ for f in /sys/class/drm/card*/device/uevent; do echo "=== $f ==="; cat "$f"; done
```

**Verify:**

- `virsh net-list --all` → `default` is `active` with `autostart yes`.
- `/var/lib/libvirt/images/` exists; ownership typically
  `root:root` (or `libvirt-qemu:kvm` depending on how libvirtd was
  started). The directory needs to be writable by `sudo` (we'll
  drop files there with `sudo` to keep ownership/AppArmor labels
  right).
- `df -h` shows ≥ 70 GiB free on the partition mounted at
  `/var/lib/libvirt/images/`.
- `id` output includes both `libvirt` and `kvm`.
- `id libvirt-qemu` output includes `render` (the system user that
  owns spawned QEMU processes needs read+write on the host's DRM
  render node for virgl3D EGL setup). If missing, see
  [Phase 1 Step 9](01-host-preparation.md#step-9--grant-libvirt-qemu-access-to-the-host-drm-render-node).
- `virsh list --all` is empty (no domain named `pincherx-100-dev`
  yet). If a stale `pincherx-100-dev` is listed from an aborted
  prior run, undefine it: `virsh destroy pincherx-100-dev 2>/dev/null
  ; virsh undefine --nvram pincherx-100-dev`.
- `/var/lib/libvirt/images/` doesn't already contain
  `pincherx-100.qcow2` or `kubuntu-26.04-desktop-amd64.iso`. If
  it does, you're either resuming this phase (skip ahead) or you
  have stale files from a prior attempt — verify with the user
  before deleting.
- **Single-GPU host** (one `cardN` entry, all `cardN-*` connectors
  on that card, one `renderD12N` render node): the canonical XML's
  by-path rendernode (`/dev/dri/by-path/pci-0000:00:02.0-render`)
  is wired to the Intel iGPU at PCI `00:02.0`. Substitute the iGPU's
  PCI address on your host (see the hybrid-graphics block below for
  how to find it); on a true single-GPU host you can also drop the
  `rendernode=` attribute entirely and libvirt's auto-pick is correct.
- **Hybrid-graphics host** (two `cardN` entries, where one card
  has display connectors and the other has none): the connector-
  less card is a render-offload-only dGPU (Optimus/PRIME-style).
  libvirt's auto-pick of which render node to use for SPICE GL
  can land on the dGPU, whose EGL/GBM userspace may not be wired
  up for virgl — at VM start QEMU errors with
  `eglInitialize failed: EGL_NOT_INITIALIZED`. The canonical XML
  pins the iGPU explicitly via the by-path symlink
  (`/dev/dri/by-path/pci-0000:00:02.0-render`). Confirm the iGPU's
  PCI address on your host with `ls -la /dev/dri/by-path/` — the
  `pci-<addr>-render` symlink that points at the card with
  connectors is the iGPU; substitute its PCI address into the XML
  if it differs from `0000:00:02.0`. Using the by-path symlink
  (not the numeric `renderD12N` node) keeps the XML correct if the
  kernel ever renumbers DRM nodes.

**Watch out:**

- If `virsh` errors with `failed to connect to the hypervisor`,
  your group changes from Phase 1's Step 3 didn't take effect.
  Log out and back in (whole desktop session), retry.
- The default storage location is libvirt's convention; the
  AppArmor policy at `/etc/apparmor.d/abstractions/libvirt-qemu`
  whitelists exactly this path. Putting images elsewhere triggers
  AppArmor denials at VM start with cryptic "permission denied"
  errors in `/var/log/libvirt/qemu/<domain>.log`. Stay on the
  default path unless you have a specific reason to deviate.

---

## Step 2 — Download the Kubuntu 26.04 LTS Resolute desktop ISO and verify it

**Why:** ISOs from cdimage.ubuntu.com are signed. Verifying the
checksum (and the GPG signature on the checksum file) is the only
trustworthy way to confirm you're installing what you think you're
installing — particularly relevant given Kubuntu won't run an
unsigned EFI bootloader, and an attacker who tampered with the ISO
in transit could swap in a backdoored kernel before you ever boot
it.

Kubuntu 26.04 LTS Resolute released 2026-04-23 with **no point
release suffix on the ISO filename yet** (`kubuntu-26.04-desktop-amd64.iso`,
not `kubuntu-26.04.0-...`). Future point releases will be
`kubuntu-26.04.1-...`, `26.04.2-...`, etc. — they will replace the
current file on the same URL when published. The SHA256SUMS
verification confirms whatever you actually downloaded.

### Step 2a — Download the ISO and the signed checksum

```sh
$ cd /tmp
$ wget https://cdimage.ubuntu.com/kubuntu/releases/26.04/release/kubuntu-26.04-desktop-amd64.iso
$ wget https://cdimage.ubuntu.com/kubuntu/releases/26.04/release/SHA256SUMS
$ wget https://cdimage.ubuntu.com/kubuntu/releases/26.04/release/SHA256SUMS.gpg
```

The ISO is ~4.7 GiB; on a typical home connection this takes 10–20
minutes. `wget`'s default progress bar is fine; if you'd prefer to
pipe it, `--progress=dot:giga` is more concise.

### Step 2b — Verify the GPG signature on SHA256SUMS

**Why:** SHA256SUMS by itself proves only that the file you have
matches a hash; SHA256SUMS.gpg + the Ubuntu CD signing key proves
*Canonical* published that hash.

The signing key is **the same key Canonical has used to sign cdimage
releases since 2012** — Kubuntu 26.04's SHA256SUMS.gpg surfaces
keyid `D94AA3F0EFE21092` (full fingerprint
`843938DF228D22F7B3742BC0D94AA3F0EFE21092`), the "Ubuntu CD Image
Automatic Signing Key (2012)". Verified directly via `gpg
--list-packets` on the actual signature file 2026-05-17.

```sh
$ gpg --keyid-format long --keyserver hkps://keyserver.ubuntu.com \
      --recv-keys 0xD94AA3F0EFE21092
$ gpg --verify SHA256SUMS.gpg SHA256SUMS
```

**Verify:** the `gpg --verify` output ends with:

```
gpg: Good signature from "Ubuntu CD Image Automatic Signing Key (2012) <cdimage@ubuntu.com>"
```

A `WARNING: This key is not certified with a trusted signature!` is
expected and *not* a verification failure — that's just gpg telling
you you haven't web-of-trust-signed Canonical's key (very few people
have). The "Good signature" line is what counts.

**Watch out:**

- If the keyserver fetch fails (`gpg: keyserver receive failed`),
  try `hkps://keys.openpgp.org` instead, or download the key from
  https://help.ubuntu.com/community/VerifyIsoHowto and import it
  manually with `gpg --import`.
- If `gpg --verify` reports `BAD signature`, **stop**. Don't use
  the ISO. Re-download from cdimage. If it fails twice, your
  network path is being tampered with — change networks and retry.

### Step 2c — Verify the ISO's SHA256

```sh
$ sha256sum -c SHA256SUMS --ignore-missing 2>&1 | grep desktop-amd64
```

**Verify:** prints exactly:

```
kubuntu-26.04-desktop-amd64.iso: OK
```

(Or, after a future point release, the corresponding
`kubuntu-26.04.N-desktop-amd64.iso` filename.) If you get `FAILED`,
delete the ISO and re-download. Don't proceed.

### Step 2d — Move the ISO into libvirt's image directory

Use `install` rather than `mv` so the file lands as `root:root` in
one shot. (`sudo mv` only grants write access to the destination
directory; it doesn't chown the moved file — it inherits its
source ownership from `/tmp`, where you ran `wget` as your normal
user.)

```sh
$ sudo install -o root -g root -m 0644 \
       /tmp/kubuntu-26.04-desktop-amd64.iso \
       /var/lib/libvirt/images/
$ rm /tmp/kubuntu-26.04-desktop-amd64.iso     # install copies; remove the source
$ ls -lh /var/lib/libvirt/images/kubuntu-26.04-desktop-amd64.iso
```

`root:root 0644` matches what `qemu-img create` produces in the
next step, so all images in this directory have consistent
ownership. libvirt's default `dynamic_ownership` setting in
`/etc/libvirt/qemu.conf` will chown the file to its qemu user
at VM start anyway, so the at-rest ownership is mostly cosmetic
— but consistent is easier to reason about.

Confirm `dynamic_ownership` is at the default if you've ever
customized that file (it's `0600 root:root`, so use `sudo`):

```sh
$ sudo grep dynamic_ownership /etc/libvirt/qemu.conf
```

A default install has either no match (the line is commented out
in the shipped config, meaning the in-binary default of `1` is
used) or `dynamic_ownership = 1` if the line is uncommented.
Either is correct.

You can clean up the SHA256SUMS files now (`rm /tmp/SHA256SUMS*`)
or keep them for re-verification later.

---

## Step 3 — Pre-create the 60 GiB qcow2 disk

**Why:** the VM's primary disk is created on the host *before* libvirt
starts the guest. Pre-creating it (rather than letting virt-manager
or virt-install allocate it) lets us pin the cluster size and
options that matter for snapshot performance and host SSD wear.

```sh
$ sudo qemu-img create -f qcow2 \
       -o cluster_size=65536,lazy_refcounts=on \
       /var/lib/libvirt/images/pincherx-100.qcow2 60G
$ sudo qemu-img info /var/lib/libvirt/images/pincherx-100.qcow2
```

**Why each option:**

- `cluster_size=65536` (64 KiB) — qcow2 default; the right balance
  of metadata overhead vs. write amplification. Larger clusters
  worsen COW write amplification on snapshot-heavy workflows; we
  use snapshots heavily, so default it is. (Per project memory
  `qemu_block_qcow2_snapshots.md`, "Default 64 KiB is what we want;
  don't change.")
- `lazy_refcounts=on` — defers refcount writes to image-close time.
  Faster snapshots and faster shutdowns. Safe with clean shutdowns;
  on unclean shutdown, qcow2 marks the image dirty and rebuilds the
  refcount table on next open.

**Verify:** `qemu-img info` reports:

```
file format: qcow2
virtual size: 60 GiB (64424509440 bytes)
disk size: 196 KiB         (or similar — sparse, almost empty)
cluster_size: 65536
Format specific information:
    compat: 1.1
    compression type: zlib
    lazy refcounts: true
    refcount bits: 16
    corrupt: false
    extended l2: false
```

**Watch out:**

- If `qemu-img create` fails with `Permission denied`, you forgot
  the `sudo` — `/var/lib/libvirt/images/` is `0711` root-owned by
  default.
- The qcow2 is **sparse**: `disk size` is small now and grows as
  the guest writes. `du -h` will show real on-disk usage; `ls -l`
  shows the *virtual* size. Don't be alarmed by either number.

---

## Step 4 — Define the VM from the install-time XML and boot the installer

**Why:** the canonical XML at `vm/pincherx-100-dev.xml` defines the
*post-install* steady state — virtio disk, no CDROM, boot from disk.
For the first boot we need the install ISO attached and CDROM-first
boot order. The repo has a sibling XML at
`vm/pincherx-100-dev-install.xml` that contains exactly that
delta; we use it once, then replace with the canonical XML in
Step 5.

**Secure Boot is disabled in both XMLs.** Each `<os firmware='efi'>`
block carries an explicit `<firmware><feature enabled='no'
name='secure-boot'/></firmware>` child. Without this, libvirt 12.x
on Resolute autoselects a Secure-Boot-enabled OVMF variant — and
after any `virsh undefine --nvram` (used in Step 5a to swap XMLs)
the regenerated firmware state has no signing keys in the db, so
OVMF rejects Kubuntu's signed grub at first boot with `BdsDxe: ...
Access Denied -- rejected probably by Secure Boot`. Disabling
Secure Boot avoids the enroll-keys workaround and is appropriate
for a dev VM that may later load unsigned DKMS modules / custom
kernels. As a downstream consequence, libvirt picks the
**stateless** OVMF variant (`/usr/share/ovmf/OVMF.amdsev.fd` on
Resolute) which has no per-VM NVRAM file — see the XML comment
and Step 7 for the full picture.

### Step 4a — Define the VM

From the repo root:

```sh
$ virsh define vm/pincherx-100-dev-install.xml
$ virsh list --all
$ virsh dumpxml pincherx-100-dev | grep -E '(<name|<memory|<vcpu|machine=|<source file|<model type)' | head -30
```

**Verify:**

- `virsh define` prints `Domain 'pincherx-100-dev' defined from
  vm/pincherx-100-dev-install.xml.`
- `virsh list --all` shows `pincherx-100-dev` in state `shut off`.
- `virsh dumpxml` reflects 8 GiB RAM, 4 vCPU, the qcow2 path,
  the ISO path, and `<model type='virtio'/>` for both disk and net.
  The machine type appears as `machine='pc-q35-X.Y'` inside the
  `<type arch='x86_64' ...>` element — libvirt writes it as an
  attribute, not its own element, which is why the grep above
  uses `machine=` rather than `<machine`.

### Step 4b — Start the VM and open the graphical console

The VM has SPICE graphics with `listen='none'` (Unix socket, local
only). Open the console with **virt-manager** — recommended:

```sh
$ virsh start pincherx-100-dev
$ virt-manager &        # GUI: double-click the running VM to open its console
```

**About virt-viewer on Resolute:** `virt-viewer` is not installed by
default per the Phase 1 Step 2c "Suggested packages" decision (the
user deferred it). If you `apt install virt-viewer` and try
`virt-viewer --attach pincherx-100-dev &` — the `--attach` flag
tells it to negotiate the SPICE socket via libvirt's API rather than
expecting a URI (which `<listen type='none'/>` doesn't produce) —
you may hit a SPICE-GL rendering glitch the parent Humble project
documented on Kubuntu 24.04 Noble X11 + virt-viewer 11.0 (guest
framebuffer renders as ghosted white). Resolute ships virt-viewer
11.0-4 (same upstream major), and Kubuntu Resolute's default Plasma
session is **Wayland** rather than X11 — whether the glitch persists
in that combination is unverified as of 2026-05-17. **virt-manager
remains the safe default**: its embedded SPICE display widget didn't
trip the bug regardless of host session type, and Phase 1 already
verified it connects cleanly without sudo.

**Verify:** the VM window opens to the GRUB menu of the Kubuntu
Resolute live ISO, then auto-selects "Try or Install Kubuntu" and
lands at the Kubuntu live desktop.

**Watch out:**

- If the console window is black with `Guest has not initialized the
  display (yet)` for more than ~30 seconds, check
  `/var/log/libvirt/qemu/pincherx-100-dev.log` for QEMU errors.
  Most common cause is a typo in one of the XML paths (ISO or
  qcow2) — the file isn't openable, QEMU exited at start.
- If virt-manager complains about not finding the spice-vdagent
  channel target, that's expected — vdagent isn't installed yet
  inside the guest. Continue.
- If `virsh start` errors with `eglInitialize failed:
  EGL_NOT_INITIALIZED`, the `<gl rendernode='...'/>` symlink in the
  XML doesn't resolve on your host. The symlink path
  `/dev/dri/by-path/pci-0000:00:02.0-render` is specific to the
  iGPU at PCI address `00:02.0` on the Dell Precision 3581 — adapt
  for your host by finding the iGPU's PCI address via
  `ls -la /dev/dri/by-path/` and editing the XML accordingly.

### Step 4c — Walk through the Calamares installer

Kubuntu 26.04 Resolute's installer is **Calamares** (3.3.x lineage
with Qt 6), confirmed via the `calamares-settings-kubuntu` 1:26.04.12
package on packages.ubuntu.com/resolute/. Kubuntu switched from
Ubiquity (the KDE front-end the parent Humble project used on Jammy)
to Calamares before Resolute; the Lyrical fork formalizes this.

On the Kubuntu live desktop, find and launch the **"Install Kubuntu"**
icon (typically a desktop shortcut or in the application menu).
Calamares opens a window with a left-side page sequence indicator
and a right-side content panel.

**Calamares page sequence and choices.** Calamares is modular: each
page below corresponds to a Calamares module configured by
`calamares-settings-kubuntu`. The page labels and behaviors below
were verified empirically against Calamares 3.3.x on Kubuntu 26.04
Resolute on 2026-05-18. **If you observe further label differences
during your install, update this runbook with the actual text
seen.**

Sidebar page order (left-side indicator): Welcome → Location →
Keyboard → Customize → Partitions → Users → Summary → Install →
Finish.

Defaults are fine for everything not called out:

1. **Welcome** — language dropdown + Kubuntu logo + Donate/Support
   links. There is **no system-requirements summary** at the top
   (older Ubiquity-style installers showed one; Calamares-on-
   Resolute does not). Pick your language. → Next.

2. **Location** — clickable world map plus Region / Zone dropdowns.
   The Calamares default in this image is **`America/New_York`** —
   not geolocation-detected, just a hardcoded fallback. Change it
   to your actual timezone. The page also shows two system-locale
   review lines ("System language" / "Numbers and dates locale")
   each with a `Change…` override button — pick deliberately, and
   remember that the Summary page later **re-derives the
   numbers/dates locale from your timezone** (UX trap, see step 7
   below). → Next.

3. **Keyboard** — visual keyboard preview at top (updates live with
   selection), two-pane layout selector (locale list on the left,
   variant on the right — *not* a single dropdown), `Type here to
   test your keyboard` field at bottom, and a `Switch Keyboard`
   dropdown for adding a second layout (skip — irrelevant for this
   project). Defaults are usually fine. → Next.

4. **Customize** (sidebar label is "Customize", *not* "Package
   chooser" as older runbook versions said). Three-mode radio (not
   binary): **Full Installation / Normal Installation / Minimal
   Installation**. Default selection is **Minimal**; leave it. The
   page also has an "Additional Options" section with a
   `Download and install updates following installation` checkbox
   (default unchecked) — **leave unchecked**, we do updates manually
   in Step 6a where they're easier to interleave with the reboot.
   No "Install third-party software for graphics and Wi-Fi"
   checkbox on Resolute (it's folded into the Full mode). → Next.

5. **Partitions** — install location and partitioning method:
   - Page **lands in a no-selection state** — both radios off, no
     `After:` visualization. Click `Erase disk` to commit a plan
     and reveal the sub-options.
   - Verify the **`EFI` indicator badge** appears top-left. That
     confirms the boot mode was detected as EFI (i.e. OVMF
     auto-selected from the XML wired up). If it says `BIOS`
     instead, the `<os firmware='efi'>` / `<loader>` configuration
     in the XML didn't take and you should bail and re-check
     `virsh dumpxml`.
   - Sub-options on `Erase disk`: swap mode `Swap to file`
     (default; resizable, better than a swap partition for a
     qcow2-backed VM), filesystem `ext4` (default). Leave both.
   - **Do not enable encryption** (LUKS / `Encrypt system`). The
     VM-level qcow2 backup in Step 7 is our recovery story;
     in-guest LUKS would add a startup-password prompt at every
     boot without security benefit (the qcow2 sits on the host
     filesystem, which the host's user can encrypt at the host
     level if needed).
   - **Do not pick ZFS or btrfs** if alternative filesystem
     dropdowns offer them — default ext4 keeps backups simple
     (`qemu-img convert` is filesystem-agnostic, but ext4 is the
     best-tested combo with cloud-style snapshotting).
   - → Next.

6. **Users** — set the guest's identity. Empirical field labels on
   this Resolute Calamares are:
   - **"What is your name?"** (display name / GECOS) — `Trossen
     PX100` is the canonical project value, or any display name
     you prefer (cosmetic only).
   - **"What name do you want to use to log in?"** (Unix
     username) — `trossen_px100` is the canonical project value,
     derived from `trossen` + snake-case separator + Trossen's
     `px100` model identifier (the same identifier Trossen uses
     across their ROS packages, e.g. `robot_model:=px100`).
     Adopters of other Interbotix arms substitute their model
     (`trossen_wx250s`, `trossen_vx300s`, etc.). Adopters may
     also pick a shorter login name if they prefer — propagate
     the substitution through Step 5b verify and the Phase 2
     exit-criteria.
   - **"What is the name of this computer?"** (hostname) —
     `pincherx100-dev`. Same parameterization caveat as above.
   - **Password** — pick one. **Capture it persistently
     immediately** (host password manager, encrypted notes file,
     whatever you normally use). With the auto-login checkbox
     below CHECKED, SDDM never re-prompts you, so a password
     forgotten right after install requires a GRUB-edit recovery
     to reset (or a full Phase 2 redo). Live validation: Next
     stays disabled until all four password-strength constraints
     pass.
   - **"Log in automatically without asking for a password"**
     checkbox — **deliberately leave UNCHECKED** for this
     project. The 2-second SDDM prompt at each boot is the cost
     of having the password muscle-memorised. If you really want
     auto-login despite the no-recovery-loop hazard, that's fine
     — but capture the password persistently FIRST.
   - Note: there is no separate "Encrypt my home folder" option
     (Ubiquity had one; Calamares-on-Resolute folded that into
     the Partitions page's encryption checkbox already covered
     above).
   - → Next.

7. **Summary** — review every choice. Empirical: the Summary page
   **omits the Customize and Users sections** — only Location,
   Keyboard, Partitions appear. Also **Calamares re-derives the
   numbers/dates locale from the timezone here**, overriding what
   you set on the Welcome / Location pages. If your locale matters
   (project standard: en_US.UTF-8 numbers/dates regardless of
   timezone), re-check this row on the Summary page and use
   Location's `Change…` button to override before continuing. The
   partition summary should show your virtio-blk device
   (typically `/dev/vda`) at ~60 GiB. → Install Now.

8. **Install confirmation dialog** — title "Continue with
   Installation?", body warns "You will not be able to undo these
   changes", buttons `Install Now` (highlighted/default) /
   `Go Back`. Click **Install Now**.

9. **Install** — Calamares shows squashfs unpack progress
   ("Unpacking image 1/1, file N/244976") plus a slideshow of
   Kubuntu/KDE features plus a progress bar. ~10–25 minutes
   depending on disk and network. Runs unattended; leave the
   window open.

10. **Finish** — heading "All done.", body "Kubuntu has been
    installed on your computer. You may now restart into your new
    system, or continue using the Kubuntu Live environment." The
    **`Restart now` checkbox is CHECKED by default** (UX trap) and
    the only enabled button is `Done`. Back / Next / Cancel are
    disabled.

    **UNCHECK `Restart now`**, then click `Done`. **Do NOT click
    Done with the checkbox checked.** A reboot at this point lands
    you back on the ISO live session because the install-time
    XML's CDROM has `<boot order='1'/>` and the VM hasn't been
    redefined yet — you'd be stuck in an installer-restart loop.

    If you accidentally let it restart, the ISO's GRUB menu has a
    `Boot from next volume` entry that chains to the next-priority
    UEFI boot entry (the installed Kubuntu's grub on the qcow2) —
    a useful escape hatch. But the cleaner path is to shut down
    from the host:

    ```sh
    $ virsh shutdown pincherx-100-dev
    $ virsh list --all                       # wait for 'shut off'
    ```

    With the VM off, Step 5 swaps the install-time XML for the
    canonical XML (no CDROM, boot from disk) before re-starting.
    This is the order that actually works end-to-end on EFI VMs;
    the older "press Enter and let it reboot" advice (from
    Ubiquity-era runbooks) assumed an `eject /dev/sr0`-only path
    that doesn't reset the libvirt boot order.

**Watch out:**

- **If the page labels differ from this runbook**, that's expected
  on first run — update the runbook with the observed text in your
  next commit. The Calamares framework is generic; Kubuntu's
  specific module configuration drives the exact UI, and the
  Calamares-settings-kubuntu source is the only fully-authoritative
  reference (which is more effort than just observing the install).
- If the installer can't reach the network for the
  download-updates / package-fetch portion, the most common cause is
  libvirt's `default` network being in an odd state. From the host:
  `virsh net-list` → ensure it's `active`; restart with
  `sudo virsh net-destroy default && sudo virsh net-start default`
  if needed. Then power-cycle the VM.
- If you accidentally enable encryption on the partitions page,
  power off the VM (`virsh shutdown pincherx-100-dev`,
  `virsh destroy` if it doesn't shut down cleanly), and start
  Step 4b over — the qcow2 is freshly allocated and there's no
  state worth saving.
- The graphical console resolution may be small (e.g. 1024×768)
  until spice-vdagent is installed inside the guest in Step 6
  below. Don't try to fix it via System Settings → Display Settings
  inside the guest at this stage.

---

## Step 5 — Adopt the canonical XML and verify the first boot from disk

**Why:** The VM is currently defined from
`vm/pincherx-100-dev-install.xml`, which has the ISO attached and
`<boot order='1'/>` on the CDROM. From here on, the canonical
`vm/pincherx-100-dev.xml` is the source of truth — it has no
CDROM and boots from the virtio disk. We swap the libvirt
definition over **before** the first post-install boot so the VM
comes up directly into installed Kubuntu, not back into the ISO
live session.

The VM should already be shut off from Step 4c step 8. Confirm:

```sh
$ virsh list --all                          # state must be 'shut off'
```

### Step 5a — Swap install-time XML for the canonical XML

Plain `virsh define vm/pincherx-100-dev.xml` fails because the
canonical XML deliberately omits `<uuid>` (libvirt auto-assigns
per host) — libvirt generates a fresh UUID, finds the name
`pincherx-100-dev` already taken by a different UUID, and refuses
with `domain already exists with uuid ...`. The correct pattern
is `undefine` then `define`:

```sh
$ virsh undefine pincherx-100-dev
$ virsh define vm/pincherx-100-dev.xml
$ virsh dumpxml pincherx-100-dev | grep -A1 -E '(<boot|<disk )'
$ virsh dumpxml pincherx-100-dev | grep cdrom
```

> **Portability footnote.** This project's stateless OVMF firmware
> means there is no per-VM `_VARS.fd` NVRAM file (see Step 7 for
> the full rationale), so plain `virsh undefine` works. On a
> Noble/libvirt 10.x port where the same XML autoselects a
> stateful OVMF variant, the domain HAS an NVRAM file and libvirt
> refuses plain undefine — there you need
> `virsh undefine pincherx-100-dev --keep-nvram` to preserve the
> per-VM `_VARS.fd` (which holds the Kubuntu boot-entry
> registration written during install) across the
> undefine/define cycle. The `--keep-nvram` flag is harmless on
> stateless firmware if you want it for portability of the
> command line itself.

**Verify:**

- `virsh undefine` prints `Domain 'pincherx-100-dev' has been undefined`.
- `virsh define` prints `Domain 'pincherx-100-dev' defined from vm/pincherx-100-dev.xml.`
- The dumpxml grep shows `<boot dev='hd'/>` once, in `<os>`. No per-disk
  `<boot order='N'/>` tags.
- The `cdrom` grep is empty — the install media is gone from the
  definition.

> **Note — the `undefine` + `define` pattern reappears.**
> This sequence is the canonical way to apply any structural change
> to the libvirt domain after the XML on disk is edited (since the
> XML is intentionally UUID-less for cross-host portability). You
> will use it again every time you edit `vm/pincherx-100-dev.xml`.
> File-based clean-install backups via `qemu-img convert` (Step 7)
> survive undefine — they live in `/var/lib/libvirt/images/`, not
> in libvirt's domain registry — so this pattern is safe.
> (Noble-port readers: substitute `virsh undefine --keep-nvram` per
> the Step 5a footnote.)

### Step 5b — Start the VM and verify it boots from disk

```sh
$ virsh start pincherx-100-dev
$ virsh list                                # state must be 'running'
```

Open the console (virt-manager recommended; virt-viewer has the
SPICE-GL rendering glitch described in Step 4b).

**Verify (inside the guest):**

```sh
$ uname -a            # Linux ... 7.0.0-...-generic ... x86_64 (or newer)
$ lsb_release -d      # Description: Ubuntu 26.04(.x) LTS
$ cat /etc/issue      # contains "Kubuntu"
$ ip -br addr         # eth0 / enp1s0 with a 192.168.122.x address
$ ping -c 3 1.1.1.1   # reachable
$ ping -c 3 ubuntu.com
```

The guest gets its IP from libvirt's dnsmasq on `virbr0`. Expect a
192.168.122.0/24 address and clean ICMP both ways.

**Watch out:**

- `lsb_release -d` says `Ubuntu`, not `Kubuntu` — that's expected.
  Kubuntu and Ubuntu share an `os-release` of `Ubuntu`; the
  desktop is the only thing that differs. `cat /etc/issue` is the
  one that explicitly says "Kubuntu".
- If the IP is `169.254.x.x` (link-local APIPA), libvirt's dnsmasq
  didn't lease one. Check on the host: `sudo virsh net-dhcp-leases
  default` should show your VM. If not, `sudo virsh net-destroy
  default && sudo virsh net-start default` and reboot the VM.
- If the guest has no DNS / no apt access during this first boot
  or in Step 6 below, check NordVPN on the host before debugging
  libvirt — its kill-switch / "internet-kill" feature can block
  libvirt's `virbr0` NAT egress to the WAN even though libvirt
  thinks the network is up. See the watch-out in
  [[../.claude-memory/project_host_install_state]].
- If `virsh start` errors with `eglInitialize failed:
  EGL_NOT_INITIALIZED`, the `<gl rendernode='...'/>` symlink in
  `vm/pincherx-100-dev.xml` doesn't resolve on your host. The
  symlink path `/dev/dri/by-path/pci-0000:00:02.0-render` pins
  the iGPU at PCI address `00:02.0` (correct for the Dell
  Precision 3581 used here). Adapt for your host:
  `ls -la /dev/dri/by-path/` → pick the `pci-<addr>-render`
  symlink whose backing card owns display connectors per
  `/sys/class/drm/cardN-*` → substitute its PCI address into the
  XML attribute, then re-run the Step 5a undefine + define pattern.

---

## Step 6 — Install + verify guest agents (display + clipboard)

**Why:** two separate guest-side agents make host↔guest integration
work on this stack, and each owns a different slice:

| Agent | Owns | Transport |
|---|---|---|
| `spice-vdagent` | Dynamic resolution resize, host↔guest cursor mode | SPICE virtio-serial channel |
| KDE Connect (`kdeconnectd`) | Bidirectional **clipboard** (text), file share, run-command, ping | TCP/UDP 1714–1764 over `virbr0` |

**Why the split:** `spice-vdagent` would *also* handle clipboard if the
guest's session were X11 — that's the historical path. But on Plasma
6 Wayland (both ends of this project), `spice-vdagent` has no
clipboard-read implementation against KWin's Wayland clipboard
protocol — upstream issue
[vd_agent#26](https://gitlab.freedesktop.org/spice/linux/vd_agent/-/issues/26)
is open with no implementation merged. Net effect:
spice-vdagent's clipboard works **host → guest only** on Wayland; the
reverse direction silently drops. KDE Connect over `virbr0` gives us
a fully bidirectional path without installing a deprecated Plasma X11
session (`plasma-session-x11` is being **removed upstream in Plasma
6.8 in Oct 2026** per [KDE's "All-In on Wayland"
announcement](https://blogs.kde.org/2025/11/26/going-all-in-on-a-wayland-future/) —
picking it would be a 5-year-LTS dead end on Day 1).

See `.claude-memory/project_clipboard_solution.md` for the full
decision record and
`.claude-memory/reference_kde_connect_operations.md` for the
operational reference (plugins, security model, gotchas, Phase 3-7
use cases).

### Step 6a — First-boot system updates + reboot (mandatory)

Inside the guest, before installing any runbook deps:

```sh
$ sudo apt update
$ sudo apt full-upgrade
$ sudo apt autoremove
$ sudo reboot
```

**Why mandatory:** fresh minimal ISOs carry a backlog of updates
accumulated since the ISO was cut. `full-upgrade` (not `upgrade`) is
the right choice on a fresh install because it can pull packages
that need to add or remove deps — kernel meta-packages most
commonly. The reboot ensures any updated kernel and libraries take
effect before we layer runbook-time work on top; otherwise running
services may stay linked against pre-upgrade library versions until
the next boot.

### Step 6b — Verify spice-vdagent (display/dynamic-resolution agent only)

Both `spice-vdagent` and `mesa-utils` ship **pre-installed** on the
Kubuntu 26.04 Resolute minimal ISO; no `apt install` needed. Confirm
with:

```sh
$ dpkg -l spice-vdagent mesa-utils | grep '^ii'
ii  mesa-utils      9.0.0-2build1       ...
ii  spice-vdagent   0.23.0-1            ...
```

`spice-vdagentd` is **socket-activated** on Resolute and its unit
file has no `[Install]` section, so `systemctl enable spice-vdagentd`
emits a (harmless) warning — don't try to enable it, just verify:

```sh
$ systemctl is-active spice-vdagentd
active
$ pgrep -la spice-vdagent
1269 /usr/bin/spice-vdagent -x
1367 /usr/sbin/spice-vdagentd -x
```

Both processes running confirms the system daemon is up *and* the
per-user agent spawned into your Plasma session. The PID values
will differ; what matters is two lines.

Verify virgl 3D rendering — this is the proof the virtio-gpu +
libvirglrenderer plumbing in the XML works end-to-end (host
virglrenderer ↔ guest virtio-gpu Mesa driver):

```sh
$ glxinfo -B | grep -E 'renderer|OpenGL version'
OpenGL renderer string: virgl (Mesa Intel(R) Iris(R) Xe Graphics (RPL-P))
OpenGL version string: 4.3 (Compatibility Profile) Mesa 26.0.3-1ubuntu1
```

The renderer string is the proof. `virgl (...)` with **the host's
iGPU model** in parentheses (here `Intel(R) Iris(R) Xe Graphics
(RPL-P)` for a Raptor Lake-P laptop) confirms Mesa in the guest is
rendering through the virtio-gpu virgl path that targets the host's
Intel iGPU via the `rendernode` pin in the XML. If it says
`llvmpipe`, the guest fell back to software rendering — see "Watch
out" below.

Verify dynamic resolution: drag a corner of the virt-manager window.
The Plasma desktop inside should resize to match within ~1 second.
If it doesn't, `spice-vdagentd` may be running but its virtio-serial
channel didn't open — check `journalctl | grep spice-vdagent` for an
"opening vdagent virtio channel" line.

### Step 6c — Install KDE Connect on host AND guest

Both ends of the pairing need the same package. On the **host**:

```sh
$ sudo apt install -y kdeconnect
```

And on the **guest** (in a Konsole):

```sh
$ sudo apt install -y kdeconnect
```

Package version on Resolute as of 2026-05: `kdeconnect 25.12.3-0ubuntu1`.
Pulls in Qt6/KF6 deps you already have from Plasma; **no Xorg or
X11-session deps**, in contrast to the legacy `plasma-session-x11`
clipboard-fix path which would have hard-depended on the full Xorg
server (~1 GiB).

### Step 6d — Pair host ↔ guest over virbr0

`kdeconnectd` autostarts as a systemd user unit wired into
`plasma-workspace.target` on Plasma 6, but a fresh install hasn't
relogged yet. Either log out + log back in to pick up the autostart,
or start it once by hand from a Konsole on each side:

```sh
$ kdeconnectd </dev/null >/dev/null 2>&1 & disown
$ pgrep -a kdeconnectd
```

The `</dev/null >/dev/null 2>&1` is non-optional — it silences the
harmless `qt.bluetooth.bluez: Cannot find Bluez 5 adapter` warnings
the daemon logs when no Bluetooth adapter is exposed (the VM never
has one; host laptops rarely pass theirs through). KDE Connect falls
back to LAN/mDNS transport, which is the path we want.

Open the standalone GUI on each side:

```sh
$ kdeconnect-app &
```

Within ~30 seconds both windows should list the other end under
"Available devices" — discovery is via UDP broadcast on port 1716 to
the local subnet plus mDNS `_kdeconnect._udp` advertisement
([protocol spec](https://invent.kde.org/network/kdeconnect-meta/-/blob/master/protocol.md)).
Since host and guest are both attached to `virbr0` (libvirt's default
NAT bridge, 192.168.122.0/24), broadcast lands on the same L2
segment without any port-forwarding.

Click **Pair** on one side; the other side prompts to confirm.
Accept. Each end stores the other's TLS certificate under
`~/.config/kdeconnect/trusted_devices`; future reconnections
re-validate against this pinned cert (TOFU model), so virbr0 DHCP
lease churn doesn't break the pairing.

In each device card, click **Plugin Settings** and confirm:

- **Clipboard** plugin is enabled with "Automatic sync" checked

(Other plugins — Share File, Browse this device, Run command, Send
Ping, Find Device — become useful in later phases. See
`.claude-memory/reference_kde_connect_operations.md` for the full
plugin reference and Phase 3-7 use cases.)

### Step 6e — Verify bidirectional clipboard

Test both directions and confirm both work before continuing.

**Host → guest** (this path flows via spice-vdagent — host SPICE
viewer writes into guest's clipboard via the virtio-serial channel,
which works on Wayland for `set` operations):

1. On the host, select any text in any window, **Ctrl+C**.
2. In the guest Konsole, click to focus, press **Ctrl+Shift+V**
   (Konsole's paste — `Ctrl+V` is a literal control character in
   Konsole, not a paste).
3. The text should paste.

**Guest → host** (this path flows via KDE Connect — guest's
`kdeconnectd` reads the Wayland clipboard via the wlr-data-control
protocol, sends it over the paired TLS connection to host's
`kdeconnectd`, which writes the host clipboard):

1. In the guest Konsole, select any text, **Ctrl+Shift+C** (Konsole's
   copy).
2. On the host, click into any window, **Ctrl+V**.
3. The text should paste.

Both directions must pass before Step 7. If only host→guest works,
KDE Connect didn't actually establish — recheck with
`kdeconnect-cli -l --refresh` on either side and re-enable the
Clipboard plugin in the device card.

**Watch out:**

- If `glxinfo` says `llvmpipe`: confirm on the host that
  `libvirglrenderer1` is installed (`apt list --installed | grep
  virgl`); confirm in `virsh dumpxml pincherx-100-dev` the
  `<video><model type='virtio'>` has `<acceleration accel3d='yes'/>`
  and `<graphics type='spice'>` has `<gl enable='yes'/>`. If both
  are right, restart the VM and recheck — virgl initialization
  happens at graphics-stack startup, which is too late if the
  guest already booted with software rendering.
- If `apt update` errors with `Could not resolve archive.ubuntu.com`,
  network came up in step 5 but DNS is misbehaving. Restart the
  VM, retry. If still broken, check `/etc/resolv.conf` inside the
  guest — should point at 127.0.0.53 (systemd-resolved) which
  forwards via libvirt's dnsmasq.
- If KDE Connect peers don't discover each other after the package
  is installed on both sides, your host or guest firewall may be
  blocking UDP 1716. Check `ufw status` on the host and `iptables
  -L` inside the guest. virbr0 should be in a trusted zone by
  libvirt's default nftables rules, but explicit `ufw` rules can
  override.
- The `qt.bluetooth.bluez: Cannot find Bluez 5 adapter` log
  spam is **expected and harmless** in this VM-on-laptop topology.
  It does not indicate a clipboard or pairing problem.
- If you ever `virt-clone` the guest (Phase 6): the clone shares
  the original's KDE Connect deviceId and private key. Before
  bringing both up simultaneously, on the clone: `rm -rf
  ~/.config/kdeconnect/`, restart `kdeconnectd`, then re-pair from
  scratch. See
  `.claude-memory/reference_kde_connect_operations.md` for the
  full clone-time procedure.

---

## Step 7 — Back up the clean install (qcow2)

**Why:** Phase 3 (Trossen install) runs a long-lived install script
inside the guest that pulls in ~27 ROS 2 packages, creates a
catkin/colcon workspace, and edits files in `~/.bashrc`. If
anything in that phase goes wrong, reverting to a clean Kubuntu
install should be one copy command, not redoing Phase 2.

**Why qcow2 only, no NVRAM file?** This VM uses libvirt 12.x
firmware autoselection with Secure Boot explicitly disabled, which
on Resolute matches the **stateless** OVMF variant
`/usr/share/ovmf/OVMF.amdsev.fd` (verify with `virsh dumpxml
pincherx-100-dev | grep loader` — the `stateless='yes'` attribute
is the relevant property; the `amdsev` in the filename is upstream
OVMF's build name and boots fine on Intel for non-SEV workloads).
Stateless means no per-VM `_VARS.fd` file is created in
`/var/lib/libvirt/qemu/nvram/`. Boot configuration is baked into
the loader image and the domain XML; nothing in the firmware layer
persists across reboots — fine for this VM, since we never change
UEFI settings at runtime. The qcow2 disk is the only thing to back
up. See the OVMF comment in `vm/pincherx-100-dev.xml` for the
full rationale.

> Adopters on Noble (libvirt 10.x) get a stateful variant from the
> same XML and DO have a `_VARS.fd` to back up — fold a `sudo cp` of
> `/var/lib/libvirt/qemu/nvram/<domain>_VARS.fd` into the procedure
> below.

**Why not `virsh snapshot-create-as`?** Two reasons specific to
this project's workflow:

1. **Undefine resilience.** Step 5a runs `virsh undefine` +
   `virsh define` to swap install-time XML for canonical XML.
   That undefine wipes libvirt's snapshot metadata at
   `/var/lib/libvirt/qemu/snapshot/<domain>/`, so
   `virsh snapshot-revert` afterward can't find the snapshot — the
   data inside the qcow2 survives, but libvirt has forgotten about
   it. File-based backups are just files on disk; they survive
   undefine indefinitely.

2. **Cross-host portability.** A single self-contained qcow2 file
   can be scp'd to any host with libvirt installed and restored
   with `cp`. Useful for the dual-boot Noble↔Resolute story and
   for distributing a clean PincherX-100 dev environment to
   anyone who clones this repo. Internal snapshots live inside
   the source qcow2 + libvirt's private snapshot metadata;
   sharing them requires reconstructing that metadata on the
   destination host.

Shut the VM down cleanly first — a backup taken while the guest
is running captures in-flight page-cache state and a partially
written disk:

```sh
$ virsh shutdown pincherx-100-dev
$ virsh list --all                          # wait until state is 'shut off'
```

Create a `backups/` subdirectory under libvirt's images directory —
keeps backups out of the live-images flat listing without leaving
the libvirt storage pool:

```sh
$ sudo mkdir -p /var/lib/libvirt/images/backups
```

Then back up the qcow2 with `convert -O qcow2 -c`:

```sh
$ sudo qemu-img convert -O qcow2 -c \
       /var/lib/libvirt/images/pincherx-100.qcow2 \
       /var/lib/libvirt/images/backups/pincherx-100-clean-install.qcow2
```

`qemu-img convert -O qcow2 -c` produces a **compacted, compressed**
copy: drops freed clusters, rewrites the refcount table, and
zlib-compresses each cluster's data. A fresh Kubuntu Resolute
minimal install (with apt update/upgrade + the Phase 2 deps) compacts
to roughly 5–6 GiB from a 60 GiB virtual size — the empirical result
on 2026-05-18 was 5.44 GiB at ~87% compressed clusters and ~17%
allocated.

**Verify** the backup landed and is well-formed:

```sh
$ sudo qemu-img info /var/lib/libvirt/images/backups/pincherx-100-clean-install.qcow2
$ sudo qemu-img check /var/lib/libvirt/images/backups/pincherx-100-clean-install.qcow2
```

`info` should print `file format: qcow2`, `virtual size: 60 GiB`,
and a `disk size` between roughly 3 GiB and 8 GiB depending on
how much you've installed on top of the minimal base. `check`
should print `No errors were found on the image.` plus
allocation/fragmentation/compression statistics.

> **Gotcha — sudo + globbing.** A natural-looking variant like
> `sudo ls -lh /var/lib/libvirt/images/pincherx-100*.qcow2` will
> fail with "No such file or directory" even when the file *is*
> there. The shell expands the glob as your normal user **before**
> sudo runs, but `/var/lib/libvirt/images/` is mode `0711` —
> doesn't let non-root read the directory contents, so the glob
> produces no matches and gets passed literally to ls. Either list
> the directory itself (no glob) or wrap the glob in a root shell:
>
> ```sh
> $ sudo bash -c 'ls -lh /var/lib/libvirt/images/backups/pincherx-100*.qcow2'
> ```

Restart the VM:

```sh
$ virsh start pincherx-100-dev
```

**Reverting later** (don't run now; reference for future phases):

```sh
$ virsh shutdown pincherx-100-dev          # or `virsh destroy` if hung
$ sudo cp /var/lib/libvirt/images/backups/pincherx-100-clean-install.qcow2 \
          /var/lib/libvirt/images/pincherx-100.qcow2
$ virsh start pincherx-100-dev
```

This is a *cold revert* — no live RAM/CPU state is preserved. You
boot back into the installed Kubuntu desktop from a clean
power-on. Acceptable for a phase boundary; for runtime hot-swap
scenarios (which we don't have) something more elaborate would be
needed.

**Watch out:**

- Don't back up while USB pass-through devices are attached. Per
  project memory `qemu_usb_passthrough.md`, the guest's in-flight
  USB state goes into the qcow2 free space; a copy taken with an
  attached U2D2 may resume in a confused state. Phase 2 has no
  `<hostdev>` entries, so we're safe now — but the same backup
  pattern in Phase 4+ runbooks must detach USB first.
- Don't back up while `colcon build` or other heavy I/O is in
  progress — same reason: in-flight page-cache state. Always
  shut the VM down cleanly first.
- The backup file stays `root:root` after the `sudo` commands
  above. libvirt's `dynamic_ownership` only relabels files
  referenced in a running domain; the backup isn't, so its
  ownership is stable.

---

## Done — Phase 2 exit criteria

Tick all of these before moving on to [Phase 3](03-trossen-install.md):

- [ ] `virsh list --all` shows `pincherx-100-dev` in state
      `running` or `shut off`.
- [ ] `virsh dumpxml pincherx-100-dev` matches `vm/pincherx-100-dev.xml`
      structurally (run `diff <(virsh dumpxml pincherx-100-dev | xmllint
      --format -) <(xmllint --format - < vm/pincherx-100-dev.xml)`
      to compare; expect only differences in auto-generated UUID,
      MAC address, PCI slot assignments, and SPICE socket path).
- [ ] Inside the guest, `lsb_release -d` reports Ubuntu 26.04 LTS
      (or `26.04.N` after a future point release). Kubuntu's
      `lsb_release` calls itself Ubuntu — confirm "Kubuntu" via
      `cat /etc/issue` instead.
- [ ] Inside the guest, `whoami` and `hostname` return the values
      you set on the Calamares Users page (Step 4c). Project
      canonical: `trossen_px100` and `pincherx100-dev`; adopters
      of other Interbotix arms substitute their model in both
      (e.g. `trossen_wx250s` / `widowx250s-dev`).
- [ ] Inside the guest, `glxinfo -B | grep "OpenGL renderer"`
      contains `virgl`.
- [ ] Inside the guest, `pgrep -la spice-vdagent` shows both
      `spice-vdagent` and `spice-vdagentd`. (Display + dynamic-
      resolution agent; clipboard is owned by KDE Connect below.)
- [ ] Inside the guest, `ping -c 3 1.1.1.1` succeeds.
- [ ] `kdeconnect 25.12.x` is installed on both host and guest
      (`dpkg -l kdeconnect | grep '^ii'` on each).
- [ ] `kdeconnect-cli -l` on the host lists the guest as paired and
      reachable; `kdeconnect-cli -l` inside the guest lists the host
      as paired and reachable.
- [ ] In both device cards (host's view of guest, and guest's view
      of host), the **Clipboard** plugin is enabled with "Automatic
      sync" checked.
- [ ] Bidirectional clipboard verified: Ctrl+C on host pastes into
      guest with Ctrl+Shift+V (spice-vdagent path); Ctrl+Shift+C in
      guest pastes on host with Ctrl+V (KDE Connect path).
- [ ] `sudo qemu-img info /var/lib/libvirt/images/backups/pincherx-100-clean-install.qcow2`
      reports `file format: qcow2`, `virtual size: 60 GiB`, and a
      `disk size` between roughly 3 GiB and 8 GiB. `sudo qemu-img
      check` on the same path reports `No errors were found on the
      image.`
- [ ] NVRAM file backup gate is **N/A**: this VM uses stateless
      OVMF firmware so no `_VARS.fd` is created. Confirm with
      `virsh dumpxml pincherx-100-dev | grep loader` — the
      `stateless='yes'` attribute is the proof. (Adopters on Noble
      with a stateful OVMF should add a per-VM `_VARS.fd` backup
      gate here.)

If you got here cleanly, this is the right time to commit and push
the runbook updates. Per project convention (`feedback_runbook_first.md`),
phase docs commit only after hardware verification. From the repo root:

```sh
$ git status                  # vm/*.xml + runbook/02-guest-provisioning.md + .claude-memory/
$ git add vm/ runbook/02-guest-provisioning.md .claude-memory/
$ git commit -m "Land Phase 2 (guest provisioning) on Kubuntu 26.04 Resolute"
$ ./scripts/bootstrap-claude-memory.sh   # mirror updated .claude-memory/ into ~/.claude/
$ git push origin main
```

## Next

[`03-trossen-install.md`](03-trossen-install.md) — the Lyrical fork's
**port** of Trossen's `xsarm_amd64_install.sh` from Humble to Lyrical
Luth. Sub-phases 3a–3f: inventory the upstream script, pin the
`jazzy` SHA, patch the installer to `installers/xsarm_amd64_install_lyrical.sh`,
run + diagnose inside the guest, verify with
`ros2 pkg list | grep '^interbotix' | wc -l`, and commit the patched
installer + `PORT-NOTES.md`. Take a post-install backup pair before
touching the U2D2 in Phase 4.
