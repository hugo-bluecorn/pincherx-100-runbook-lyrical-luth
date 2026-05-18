---
name: session-handover-lyrical-fork-stuck-on-ovmf-secure-boot-rejection
description: "Where the Lyrical fork is right now. Phase 1 committed + pushed 2026-05-17. Phase 2 walked end-to-end through Calamares install on 2026-05-17 evening — install completed cleanly, but on first boot of the runtime XML, OVMF rejected Kubuntu's signed grub with \"Access Denied — rejected probably by Secure Boot\". Next session: apply XML edit to disable Secure Boot, then redefine + start. Read this first on session resume."
metadata: 
  node_type: memory
  type: project
  originSessionId: 0d93279b-67b2-46e7-9292-71e00ee8fe32
---

Last updated: 2026-05-18 mid-day. **Phase 2 fully committed + pushed** (commits `42ad193` "Land Phase 2" + `2831c4f` "Add feedback memory: in-repo .claude-memory/ is the source of truth"). **Phase 3a (installer inventory) also done** — see [[project_phase3a_installer_inventory]] for the four patch targets and SHA pins verified live. **Project parked until ROS 2 Lyrical Luth GA on 2026-05-22** (4 days; Open Robotics announcement confirms May 22nd release; Distro Freeze happened 2026-05-18). Next session resumes at Phase 3c (write the patched installer at `installers/xsarm_amd64_install_lyrical.sh`) once Lyrical apt packages are live.

## Project artifacts (paths and remotes)

- Repo (canonical): https://github.com/hugo-bluecorn/pincherx-100-runbook-lyrical-luth (public, Apache 2.0)
- Parent Humble fork (preserved as known-working baseline): https://github.com/hugo-bluecorn/pincherx-100-runbook @ commit `e2200ba`
- Working dir on the **Kubuntu 26.04 Resolute** host: wherever the user clones; the bootstrap script `scripts/bootstrap-claude-memory.sh` self-discovers and installs memories into the matching `~/.claude/projects/<slug>/memory/`.
- The Humble project's clean-install qcow2 + NVRAM live on the 24.04 partition; they are NOT portable to the Resolute libvirt instance. Resolute needs its own clean-install backup pair.

## Phase progress

- [x] **Phase 0 — Phase-0 reset.** This commit pivoted the runbook to Lyrical Luth + Kubuntu 26.04 Resolute. CLAUDE.md, README.md rewritten; `runbook/00-overview.md` updated for the new architecture; `runbook/01-03` carry TODO banners (preserved as starting points); `.claude-memory/` and `scripts/bootstrap-claude-memory.sh` land.
- [x] **Phase 1 — Host preparation on Kubuntu 26.04 Resolute.** Committed `d62f03e` ("Land Phase 1 (host preparation) on Kubuntu 26.04 Resolute") + pushed to origin 2026-05-17. `runbook/01-host-preparation.md` rewritten for Resolute (Step 2c suggested-packages curation; Step 3 acknowledges libvirt postinst auto-add; Step 2b verify acknowledges libvirt-12.x socket activation). 100 packages installed: libvirt 12.0.0-1ubuntu5, qemu 10.2.1+ds-1ubuntu3, ovmf 2025.11-3ubuntu7, virglrenderer 1.2.0-2ubuntu2. Group adds complete (`hugo` ∈ libvirt+kvm; `libvirt-qemu` ∈ kvm+render). Verify gate PASSed (`kvm-ok`, `virt-host-validate` with 2 benign WARNs, `default` NAT, GTK/SPICE display, `virsh` no-sudo). **Note on DRI render-node ordering**: Phase 1 captured a "Resolute kernel 7.x inverts renderD12N vs Noble" assertion (renderD129 = iGPU, renderD128 = dGPU) and used it to drive the by-path-symlink XML decision. The Phase 2 Step 1 pre-flight (2026-05-17 evening) contradicted this — `card1 = iGPU/i915` matching Noble's enumeration. The original measurement may have been incorrect. **The by-path symlink XML decision still stands** (it's robust regardless of numeric ordering), but the inversion narrative in [[project_host_install_state]] needs correcting once the post-NVIDIA-install state is confirmed.
- [~] **Phase 2 — Guest provisioning (Kubuntu 26.04 Resolute minimal) — Steps 1-7 DONE, Step 8 (runbook deltas + commit) IN PROGRESS.** Boot path cleared via `<feature enabled='no' name='secure-boot'/>` in both XMLs. Reinstalled (user changed `trossen_px100/pincherx100-dev` → `robo/px100` with auto-login UNCHECKED + password captured persistently). Step 6 owns two guest agents: spice-vdagent (display/resolution only) + KDE Connect (clipboard — replaces SPICE clipboard which has no Wayland READ path; see [[project_clipboard_solution]] and [[reference_kde_connect_operations]]). Step 7 is qcow2-only backup at `/var/lib/libvirt/images/backups/pincherx-100-clean-install.qcow2` (5.44 GiB compacted). **Discovered 2026-05-18**: libvirt 12.x on Resolute with secure-boot=no + enrolled-keys=no autoselects the **stateless** OVMF variant `/usr/share/ovmf/OVMF.amdsev.fd` — no per-VM `_VARS.fd` NVRAM file is created. Original Phase 2 plan called for qcow2+NVRAM backup pair; the NVRAM half is now N/A. Runbook + XML comments + exit criteria all updated to reflect.
- [ ] **Phase 3 — Trossen software install PORT.** Project's research phase. Sub-phases 3a-3f per [[project_lyrical_fork_plan]]:
  - 3a: inventory upstream installer (`xsarm_amd64_install.sh`, 495 lines)
  - 3b: confirm SHA pin to `jazzy` (`01c557d` / `41ca735` / `27f7628`)
  - 3c: patch installer to `installers/xsarm_amd64_install_lyrical.sh`
  - 3d: build + diagnose inside guest
  - 3e: verify with `ros2 pkg list | grep '^interbotix' | wc -l`
  - 3f: commit patched installer + `PORT-NOTES.md`
- [ ] Phase 4 — U2D2 USB pass-through (FTDI FT232H, vendor `0x0403`, product `0x6014`). Same shape as Humble Phase 4; check if libvirt `<hostdev>` syntax differs on Resolute.
- [ ] Phase 5 — Functional verification (torque, bartender demo, rviz with PincherX-100 URDF).
- [ ] Phase 6 — Golden image via `virt-clone`.
- [ ] Phase 7 — zenoh-bridge-ros2dds + Flutter client integration.

## IMMEDIATE NEXT ACTION (read this on session resume)

**Phase 2 is mid-Step-8 — landing runbook deltas before the Phase 2 commit.** Hardware-side work is done: Kubuntu Resolute installed (second time, with `robo/px100` and password captured), boots cleanly via stateless OVMF, spice-vdagent + KDE Connect both verified, clipboard works bidirectionally, qcow2 backup at 5.44 GiB exists at `/var/lib/libvirt/images/backups/pincherx-100-clean-install.qcow2`.

What's left under Task #4 (folding deltas into `runbook/02-guest-provisioning.md`):

- Secure Boot disable + rationale prose in Step 4 (XMLs already have the fix, runbook prose hasn't caught up)
- Calamares page-by-page walkthrough deltas (Welcome → Location → Keyboard → Customize → Partitions → Users → Summary → Install → Finish) per the "Calamares walkthrough deltas" subsection later in this memory
- `Restart now` CHECKED-by-default trap + uncheck guidance in Step 4c step 8 with the `Boot from next volume` escape-hatch documented
- Reinstall lesson: capture password persistently OR uncheck auto-login on Users page
- Username/hostname parameterization — Step 5b/exit-criteria currently hard-code `trossen_px100` / `pincherx100-dev`, but the running install is `robo` / `px100`. Decide: parameterize (placeholder) or hard-code the actual values used.
- Step 5a's `undefine --keep-nvram` references still in the runbook — `--keep-nvram` is harmless on stateless firmware but the prose justifies it via "preserves the per-VM `_VARS.fd`", which is no longer accurate. Either drop `--keep-nvram` (plain `undefine` works) or add a footnote.

Done in 2026-05-18 session already:
- Step 6 wholesale rewrite (two-agent table, sub-steps 6a-6e, KDE Connect)
- Step 7 wholesale rewrite (qcow2 only, stateless OVMF rationale, new backup path)
- Exit criteria (KDE Connect gates added, NVRAM gate dropped/converted to N/A, qcow2 gate updated)
- XML comment in `vm/pincherx-100-dev.xml` (OVMF paths now describe stateless variant)
- Origin block + "Why this shape" bullet in Phase 2 runbook

Commit gate (unchanged from prior session): all the above + the still-pending deltas land before `Land Phase 2 (guest provisioning) on Kubuntu 26.04 Resolute`.

### What happened in this session (2026-05-17 evening, after NVIDIA install)

1. **Phase 2 Step 4 — Define install-time XML + Calamares install — DONE.**
   - `virsh define vm/pincherx-100-dev-install.xml` → libvirt normalized `machine='pc-q35-10.2'`, RAM/vCPU/disk paths verified via `virsh dumpxml`
   - `virsh start` → VM booted OVMF → Kubuntu live ISO GRUB → KDE live desktop → Calamares auto-launched
   - **Calamares install completed in ~25 minutes.** Settings used: language `American English (United States)`; timezone `Europe/Brussels` (**user's deliberate choice** — Calamares' actual default was `America/New_York` which user did not want, confirmed by user on 2026-05-18 resume); numbers/dates locale `Vlaams (België)` (Calamares re-derived from timezone after Welcome had said `American English` — also kept deliberately); keyboard `Generic 105-key PC` / `English (US) / Default`; installation mode `Minimal Installation`; updates-during-install UNCHECKED; partitioning `Erase disk` on `vda` with swap-to-file + ext4; `Encrypt system` UNCHECKED; first install used user `Trossen PX100` / login `trossen_px100` / hostname `pincherx100-dev` / auto-login CHECKED, but **REINSTALLED 2026-05-18 morning** because the password wasn't captured + auto-login meant SDDM never re-prompted, so it was lost. Reinstall settings: user `robo` / hostname `px100` / auto-login UNCHECKED (password challenge at SDDM each boot), password captured persistently this time. Everything else identical to first install.
2. **Educational detour after install completed** (validated runbook warnings):
   - User clicked `Done` with `Restart now` CHECKED. VM rebooted; install-time XML's CDROM-at-boot-order-1 took precedence; landed back at the live ISO's "Please remove the installation medium, then press ENTER" prompt → GRUB → live KDE.
   - Tried to eject the CDROM via Dolphin from within the live session → blocked: "One or more files on this device are open within an application." A live ISO holds its own squashfs open and cannot be ejected from inside.
   - **Conclusion confirmed**: the runbook's "uncheck Restart now + virsh shutdown from host" instruction is correct; the in-guest eject path is not viable while the live ISO is running.
3. **Phase 2 Step 5 — Adopt runtime XML — PARTIALLY DONE (BLOCKED at first boot):**
   - From host: `virsh destroy pincherx-100-dev` ✓
   - `virsh undefine --nvram pincherx-100-dev` ✓ (also removed the install-time NVRAM file)
   - `virsh define vm/pincherx-100-dev.xml` ✓ (runtime XML — CDROM removed, `<boot dev='hd'/>`)
   - `virsh start pincherx-100-dev` → **FAILED at OVMF BdsDxe**:
     ```
     BdsDxe: loading Boot0002 "UEFI Misc Device" from PciRoot(0x0)/Pci(0x2,0x3)/Pci(0x0,0x0)
     BdsDxe: failed to load Boot0002 "UEFI Misc Device" ... : Access Denied -- rejected probably by Secure Boot
     BdsDxe: No bootable option or device was found.
     ```
   - **Root cause**: `<os firmware='efi'>` without an explicit `<firmware>` feature block lets libvirt 12.x on Resolute pick a Secure-Boot-enabled OVMF VARS template. After `virsh undefine --nvram` wiped the install-time NVRAM (which had keys enrolled, or was created from a different template), the regenerated NVRAM has Secure Boot ON with no signing keys in the firmware db. OVMF auto-discovers Kubuntu's signed grub on the ESP, tries to verify the signature, has nothing to verify against, rejects with Access Denied.
   - **VM state at session end**: domain was running, parked at OVMF "Press any key to enter the Boot Manager Menu" prompt. I asked the user to run `virsh destroy pincherx-100-dev` before the XML fix; **user paused before running it**, so the VM may still be in that state. **Verify with `virsh list --all` first thing on resume.**

### What to do on session resume — exact procedure

**Step 1: Verify VM state and force-stop if needed.**

```sh
virsh list --all
```

- If `pincherx-100-dev` is `running` → `virsh destroy pincherx-100-dev` (safe, parked at firmware prompt, no I/O)
- If `shut off` → proceed to Step 2 directly.

**Step 2: Apply Secure Boot disable to both VM XMLs.**

Edit `vm/pincherx-100-dev.xml` and `vm/pincherx-100-dev-install.xml` — add the `<firmware>` feature block inside `<os firmware='efi'>`. The pattern is identical for both files:

Before (current state in working tree):
```xml
<os firmware='efi'>
  <type arch='x86_64' machine='q35'>hvm</type>
  <boot dev='hd'/>      <!-- or: per-device <boot order='N'/> for the install variant -->
</os>
```

After (fix):
```xml
<os firmware='efi'>
  <firmware>
    <feature enabled='no' name='secure-boot'/>
  </firmware>
  <type arch='x86_64' machine='q35'>hvm</type>
  <boot dev='hd'/>      <!-- keep whatever was there -->
</os>
```

The `<firmware>` block must come **immediately after** the opening `<os firmware='efi'>` tag and **before** `<type>` (libvirt schema requirement; see libvirt domain XML doc §"BIOS bootloader" / "Operating system booting").

Also update the inline XML comment block in `vm/pincherx-100-dev.xml` (around the OVMF / `<os>` area if there is one) to record the rationale: "Secure Boot disabled — Resolute libvirt 12.x picks a Secure-Boot-enabled OVMF VARS template by default; after `virsh undefine --nvram` wipes the install-time NVRAM, the regenerated VARS has no signing keys enrolled and rejects Kubuntu's signed grub. Disabling Secure Boot avoids enrolling keys and is appropriate for a dev VM that may load unsigned DKMS modules later."

**Step 3: Re-redefine the domain with the fixed XML.**

```sh
virsh undefine --nvram pincherx-100-dev
virsh define vm/pincherx-100-dev.xml
virsh dumpxml pincherx-100-dev | grep -A3 '<os firmware'
```

The `dumpxml` should show the `<firmware><feature ... secure-boot ... no/></firmware>` block libvirt persisted.

**Step 4: Start and verify boot.**

```sh
virsh start pincherx-100-dev
virt-manager &
```

Expected boot: OVMF splash → **installed Kubuntu's GRUB** (purple Kubuntu theme, `Ubuntu` / `Advanced options for Ubuntu` / `UEFI Firmware Settings` entries — NOT "Try or Install") → kernel → Plymouth → SDDM auto-login as `trossen_px100` → Plasma desktop.

If THIS boot also fails, fall-back options:
- Inside the VM at OVMF prompt: press any key → Boot Manager Menu → Device Manager → Secure Boot Configuration → confirm `Attempt Secure Boot` is off (the XML fix should already achieve this, but worth confirming).
- Re-examine `/usr/share/libvirt/qemu/firmware/*.json` ordering — `find /usr/share/libvirt/qemu/firmware/ -name '*.json' | sort` shows which OVMF descriptors libvirt picks from.

**Step 5: Once Kubuntu boots cleanly, finish Phase 2.**

In order:

a. **Locale + timezone — DONE in install.** User deliberately chose `Europe/Brussels` + `Vlaams (België)` numbers/dates during Calamares. No post-install fix needed. (Earlier handover incorrectly framed this as a default-accepted-by-inertia — corrected on 2026-05-18.)

b. **Step 6: spice-vdagent + virgl verify in guest.**
   ```sh
   sudo apt update && sudo apt install -y spice-vdagent mesa-utils
   sudo systemctl enable --now spice-vdagentd
   glxinfo -B | grep -E '(renderer|version)'   # expect: virgl
   ```
   Confirm clipboard sync + dynamic resolution work via virt-manager's window.

c. **Step 7: file-based qcow2 + NVRAM backup pair.** Per runbook — shut down guest cleanly, then on host:
   ```sh
   sudo qemu-img convert -O qcow2 -c /var/lib/libvirt/images/pincherx-100.qcow2 /path/to/backups/pincherx-100-clean-install.qcow2
   sudo cp /var/lib/libvirt/qemu/nvram/pincherx-100-dev_VARS.fd /path/to/backups/pincherx-100-dev_VARS-clean-install.fd
   ```
   Path TBD — runbook documents alongside-qcow2 location.

d. **Step 8: batch runbook deltas + Phase 2 commit.** See "Calamares walkthrough deltas to fold into runbook" section below — these are the empirical-confirmation findings from this session that need to land in `runbook/02-guest-provisioning.md` before the Phase 2 commit. Also fold in the new Secure Boot finding and the XML/comment edits.

   Commit message: `Land Phase 2 (guest provisioning) on Kubuntu 26.04 Resolute`.

### Calamares walkthrough deltas to fold into runbook (Step 8 prep)

These were observed empirically during this session's install but not yet written into `runbook/02-guest-provisioning.md`. The runbook's current Step 4c is goal-oriented; these are the actual labels + behaviors.

- **Sidebar page labels** (actual Calamares 3.3.x on Resolute): Welcome → Location → Keyboard → **Customize** → Partitions → Users → Summary → **Install** → **Finish**. (Runbook had said `Package chooser` / `Install in progress` / `Installation complete` — those are wrong.)
- **Welcome page**: just a language dropdown + Kubuntu logo + Donate/Support links. **No system-requirements summary at top** (the runbook incorrectly anticipated network/power/disk green ticks).
- **Location page**: world map (clickable) + Region + Zone dropdowns; default observed in this install was `America/New_York` (NOT Brussels — earlier handover note was wrong; user actively changed it to `Europe/Brussels`). Page also shows system-language + numbers/dates locale review lines with `Change…` override buttons.
- **Keyboard page**: visual keyboard preview at top (live updates with selection); two-pane layout selector (locale on left, variant on right — not a single dropdown as the runbook implied); `Type here to test your keyboard` field at bottom; `Switch Keyboard` dropdown for adding a second layout (skip-for-this-project).
- **Customize page** (was `Package chooser` in runbook): **three-mode radio (not binary)**: Full Installation / Normal Installation / Minimal Installation. Default selection: Minimal. Plus an `Additional Options` section with the `Download and install updates following installation` checkbox (default unchecked). No `Install third-party software for graphics and Wi-Fi` checkbox — Calamares-on-Resolute folded that into Full mode.
- **Partitions page**: **lands in a no-selection state** (both radios off, no `After:` visualization). User must explicitly click `Erase disk` (or `Manual partitioning`) to commit a plan and reveal the sub-options (Swap mode + filesystem dropdowns) and the After bar. Also: `EFI` indicator badge top-left confirms boot mode was detected as EFI — good empirical signal that OVMF wired up correctly; if this says `BIOS` instead, the `<loader>`/`<nvram>` config in the XML didn't take. Sub-option default for swap: `Swap to file` (better than swap partition — resizable). Filesystem default: `ext4`. The Storage device selector is shown even with one disk.
- **Users page**: field labels are `What is your name?` (display) / `What name do you want to use to log in?` (username) / `What is the name of this computer?` (hostname) — slightly different from runbook's older labels. Single `Log in automatically without asking for the password` checkbox (no separate "require password" toggle, no "Encrypt my home folder" option from old Ubiquity). Live validation: Next stays disabled until all four password constraints pass.
- **Summary page**: omits Customize + Users sections — only Location, Keyboard, Partitions shown. **Calamares re-derives numbers/dates locale from the timezone**, overriding what Welcome set. UX trap — the runbook should flag explicit re-check on Summary.
- **Install confirmation dialog**: title `Continue with Installation?`, body warns "You will not be able to undo these changes", buttons `Install Now` (highlighted/default) / `Go Back`. (Runbook had said `Install` button label — actual is `Install Now`.)
- **Install page**: shows squashfs unpack ("Unpacking image 1/1, file N/244976") + slideshow + progress bar.
- **Finish page**: heading `All done.`, body `Kubuntu has been installed on your computer. You may now restart into your new system, or continue using the Kubuntu Live environment.` Checkbox `Restart now` is **CHECKED by default** (UX trap — clicking Done with it checked reboots the VM, which lands back in the live ISO due to install-time XML's CDROM-at-boot-order-1). Buttons: Back/Next/Cancel disabled; only `Done` active. **Explicit runbook guidance**: uncheck `Restart now`, click `Done`, then `virsh shutdown` from host.
- **Restart-loop validated empirically**: after `Restart now` + reboot, hit live ISO's GRUB menu (showing `Try or Install Kubuntu` / `Kubuntu (safe graphics)` / `OEM install (for manufacturers)` / **`Boot from next volume`** / `UEFI Firmware Settings`). The `Boot from next volume` entry is a useful escape hatch — chains to the next-priority UEFI boot entry, which is the installed Kubuntu's grub on the qcow2. Worth documenting in the runbook as recovery.

### New finding to document — Secure Boot defaults under libvirt 12.x on Resolute

When `<os firmware='efi'>` has no explicit `<firmware>` feature block, libvirt 12.x on Resolute picks a Secure-Boot-enabled OVMF VARS template by default. The install-time NVRAM may have keys enrolled (install completed fine), but after `virsh undefine --nvram` the regenerated VARS comes back with no signing keys in the db and Kubuntu's signed grub gets rejected. **The runbook should call this out explicitly** — recommend the `<feature enabled='no' name='secure-boot'/>` block in both VM XMLs and document the rationale (no need for Secure Boot in a dev VM; future DKMS modules / custom kernels would hit it anyway).

### Commit gate for Phase 2 (unchanged)

Phase 2 commits only after:
- Guest boots cleanly into installed Kubuntu Resolute (CURRENTLY BLOCKED at this gate)
- `glxinfo -B` inside the guest reports `virgl` renderer
- Clean-install qcow2 + NVRAM backup pair exists at the documented paths
- All Calamares walkthrough deltas above are folded into `runbook/02-guest-provisioning.md`
- The Secure Boot disable + rationale is added to both XMLs and to the runbook

Commit message template (mirrors Phase 1's style): `Land Phase 2 (guest provisioning) on Kubuntu 26.04 Resolute`.

## Architectural decisions already ratified (carried from Humble fork)

- libvirt over Multipass.
- libvirt default NAT (no host bridge).
- virtio-gpu + virgl3D for in-guest 3D, iGPU EGL backend.
- `qemu-system-x86` (not `qemu-kvm` — that's the Noble trap; verify Resolute still uses `qemu-system-x86`).
- Kubuntu LTS desktop (matches Bluecorn end-user environment) with "minimal installation" option.
- File-based qcow2+NVRAM backups — single-file cross-host portable; survive `virsh undefine`. (libvirt 12.x technically supports internal snapshots on EFI VMs with qcow2-format NVRAM, but file-based wins on undefine-survival and cross-host portability; see Phase 2 Step 7.)
- Public GitHub repo, per-phase commits only after hardware verification.
- Apache 2.0 license; patched Trossen installer retains BSD-3-Clause attribution.
- Defaults unless deviation is necessary.
- Primary upstream sources only.
- Runbook is canonical for commands.

## New architectural decisions for the Lyrical fork (2026-05-17)

- **ROS 2 distro pin**: Lyrical Luth (Tier-1 on Resolute per REP-2000, with `[d]` Debian packages + `[a]` CI tested).
- **Host distro pin**: Kubuntu 26.04 LTS Resolute (previously Kubuntu 24.04 Noble).
- **Guest distro pin**: Kubuntu 26.04 LTS Resolute minimal install (previously Kubuntu 22.04 Jammy minimal).
- **Guest username pin**: `trossen_px100` (derived from `trossen` + Unix snake_case separator + Trossen's `px100` model identifier — the same identifier Trossen uses across their ROS packages, e.g. `robot_model:=px100`). Parameterized in the Phase 2 runbook so adopters of other Interbotix arms can substitute `wx250s`, `vx300s`, etc.
- **NVRAM-backup location pin**: outside the git repo, alongside the qcow2 backup pair (large binary; tracked-in-git would bloat the repo with no review benefit). Path captured in the Phase 2 runbook.
- **Trossen source pin**: SHA-pin to `jazzy` tip (`01c557d` for manipulators, `41ca735` for core, `27f7628` for toolboxes as of 2026-05-17). Verified via repo recon (see [[project_lyrical_port_scoping]]).
- **Phase 3 reshape**: port phase 3a-3f instead of single install step. Exit metric (interbotix_* package count) may differ from Humble's 27; document whatever count we hit.
- **Public repo**: Yes. The fork ships `.claude-memory/` in-repo (curated for portable content).

## Coexistence notes

- This host (Kubuntu 26.04 Resolute) does NOT yet have any other VMs in libvirt. Android Studio's QEMU emulator may be installed; mind RAM + `/dev/kvm` contention if so.
- The dual-boot 24.04 partition holds the Humble project (`pincherx-100-runbook` repo) — preserved as a reference. Bootloader returns to the 24.04 partition by default.

## Working conventions

See `feedback_*.md`:
- I draft, user runs commands. Phase docs commit only after hardware verification.
- Both copies of `CLAUDE.md` (project root + repo) stay in sync.
- RTFM primary upstream docs before drafting.
- Default tool paths/options unless there's a concrete reason to override.
- Citations in project artifacts must come from primary upstream sources.
