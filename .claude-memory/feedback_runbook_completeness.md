---
name: runbook-completeness
description: "Don't skip \"redundant\" reproducible-runbook commands just because a prior run showed they're no-ops. List the full canonical sequence every time."
metadata: 
  node_type: memory
  type: feedback
  originSessionId: 0d93279b-67b2-46e7-9292-71e00ee8fe32
---

When walking the user through a project phase whose deliverable is a reproducible runbook, list ALL required commands explicitly each time the user resets and re-runs that phase — even if a prior run showed some commands are no-ops on the current image.

**Why:** On 2026-05-18, after the user reinstalled Kubuntu fresh in Phase 2, I gave them only the GL check + service check (`glxinfo` and `systemctl is-active spice-vdagentd`) to close out Step 6, omitting `sudo apt install -y spice-vdagent mesa-utils` and `sudo systemctl enable --now spice-vdagentd`. My reasoning was that the prior install had shown both packages already installed and the daemon already socket-activated on the Kubuntu 26.04 minimal ISO. User pushed back: those commands belong in the runbook for completeness, regardless of whether they're no-ops on this particular image build. The runbook is reproducible documentation — readers shouldn't have to know in advance which steps are skippable, and the user shouldn't have to remember which steps I quietly dropped.

**How to apply:**
- When re-running a phase, list the canonical full command sequence from the runbook draft, not the optimized subset.
- "Already installed / already running" is post-step verification commentary, not a reason to omit the step. The runbook should say "apt install will report 0 newly installed on the minimal ISO — that's the expected outcome".
- If a step is genuinely irrelevant for the current image (not just a no-op), say so explicitly with the reason, rather than silently dropping it.
- This applies most strongly to phases where the deliverable IS the runbook (Phases 1, 2, 4, etc. in this project). For exploratory work without a runbook deliverable, optimization is fine.

See also [[feedback_runbook_first]] for the parent convention (every phase produces a reproducible runbook doc; I draft, user runs commands).
