---
name: Produce reproducible runbooks, do not auto-execute setup
description: How the user wants to work — every phase yields a step-by-step doc the user runs by hand and others can reproduce or hand to another Claude session
type: feedback
originSessionId: f3574516-15d3-4ca6-8f45-0497cd8cd966
---
The user is **not** asking me to set up the PincherX-100 environment
autonomously. The goal is a body of reproducible documentation:
step-by-step runbooks that (a) the user runs by hand on this laptop,
(b) another human can follow on different hardware, and (c) another
Claude session can be handed verbatim with "perform these steps,
adapt for the differences in hardware / ROS 2 distro / arm model."

**Why:** The user wants to share the work and avoid lock-in to one
specific machine or one specific Claude session. They explicitly
called out that the project's value is the *guidance artifact*, not
the running VM.

**How to apply:**

1. **I guide, the user executes.** Don't run setup commands on the
   user's behalf via Bash unless they explicitly ask. Provide the
   exact commands they should type; let them run them and report
   back. Read-only inspection of repo / docs / their files is fine.
2. **Every phase produces a runbook document.** Write it as we go,
   not after. Live in `/home/hugo-bluecorn/robots/pincherx_100/notes/`
   (or a `notes/runbook/` subdir if it grows). Each phase from
   `CLAUDE.md` ("Implementation phases") gets its own file.
3. **Each step in a runbook should have:**
   - The command(s) to run, copy-pasteable.
   - A one-line *why* (what this accomplishes).
   - An *expected result* / how to verify (what output to look for,
     what file to inspect, what `ls`/`virsh list`/`dmesg` should
     show). Verification belongs at every meaningful checkpoint —
     not necessarily after every single command, but at every point
     where someone could reasonably wonder "did that work?"
   - Known failure modes if they're non-obvious — what the symptom
     looks like and how to recover.
4. **Parameterize for adaptation.** Where a value is specific to
   this user's hardware/setup, call it out as a substitution point:
   - This user's U2D2 is FTDI vendor `0x0403`, product `0x6014`. A
     reader with a different USB-serial adapter substitutes their
     own IDs.
   - Host distro is dual-boot Ubuntu 24.04 / 26.04; another reader
     might be on a single-host Ubuntu LTS. Note where that matters.
   - Bridge name `br0` is conventional but not mandatory.
   - ROS 2 distro pinned to Humble; the doc should say so explicitly
     and note where a different distro would diverge.
5. **Tone of the runbook docs:** written for a competent Linux user
   who is new to QEMU/libvirt. Explain *why* a step exists alongside
   *what* to type. The runbook is teaching as well as reproducing.
6. **Do not duplicate explanations** between this user's
   conversation and the runbook. The runbook is the canonical
   record. In conversation I can summarize ("step 3 in
   `01-host-prep.md` is the reason"), but if the user asks for
   detail and the runbook covers it, I should point them there or
   propose updating the runbook rather than re-explaining ad hoc.
7. **One-shot helpful explanations** (like the cross-host qcow2
   note) get saved to the repo's `reference/` directory on request,
   distinct from the phase runbooks.
8. **Inventory before install — first-class pattern.** The user
   asked (2026-05-09) that every host-side phase open with an
   inventory step that lists what is already installed/configured,
   so users (humans and AIs alike) know exactly what they need to
   change for *their* host versus what's already there. This is
   not optional — it's a runbook design pattern. See Phase 1's
   "Step 2a — Pre-flight inventory" for the template: list
   relevant `apt list --installed | grep -E '...'` patterns,
   binary-presence checks via `command -v`, kernel module checks
   via `lsmod`, device checks via `ls /dev/...`, group checks via
   `groups`. Then interpret the output and skip already-done items.
9. **RTFM Ubuntu virtualisation docs first; verify against
   packages.ubuntu.com.** The Ubuntu how-to pages are the
   editorially-authoritative source for "the Ubuntu way", but they
   can be stale on package names (the `qemu-kvm` trap on Noble is
   the canonical example). Always cross-check binary package names
   against packages.ubuntu.com or live `apt search` output before
   recommending an `apt install` line in a runbook.
