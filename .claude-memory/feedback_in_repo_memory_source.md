---
name: in-repo-memory-source-of-truth
description: For this project, edit `.claude-memory/` in the repo (not the system-side `~/.claude/projects/<slug>/memory/`). The bootstrap script is one-way: repo → system.
metadata:
  type: feedback
---

For this project specifically, **the in-repo `.claude-memory/` directory is the source of truth for project memories**, not the system-side `~/.claude/projects/<slug>/memory/`. To write or edit a project memory, edit the file in the repo at `.claude-memory/<name>.md`, then run `./scripts/bootstrap-claude-memory.sh` to mirror the change into system memory.

**Why:** The project ships `.claude-memory/` so any teammate cloning the repo can run the bootstrap script and have the same on-resume context. The bootstrap script (`scripts/bootstrap-claude-memory.sh`) does `cp -r .claude-memory/. ~/.claude/projects/<slug>/memory/` — strictly one-way. The script's own docstring warns: "any local edits made directly in `~/.claude/projects/<slug>/memory/` will be replaced. Commit such edits back to the repo's `.claude-memory/` instead so they ship with the project." So writing system-side first means the edits don't ship until manually mirrored back, and a subsequent bootstrap run would clobber them if the mirror-back wasn't done.

**How to apply:**

- When asked to save a memory in this project, write the file at `.claude-memory/<name>.md` directly with the Write tool (not the system-side path).
- Update `.claude-memory/MEMORY.md` in the repo to add the index entry.
- Mention to the user that bootstrap will sync system-side: `./scripts/bootstrap-claude-memory.sh` after the memory edits (or include it in the commit recipe).
- For project-memory edits that happen mid-Phase before a commit, the bootstrap can wait until commit time — the user will still see the in-repo `.claude-memory/` content in git diff before the commit lands.
- This applies ONLY to project memories. User-level memories that don't relate to the project still go to system-side.

**Historical context:** I drifted from this convention through the 2026-05-18 Phase 2 session — wrote 7 memory files system-side over the course of the session, then had to do a manual `cp` mirror-back from system → repo at commit time. User flagged the drift and asked for this feedback memory. The drift didn't lose any work (the manual mirror caught it) but it's fragile — a future bootstrap run BEFORE the manual mirror would have wiped the system-side edits silently.

See also [[feedback_runbook_first]] (in-repo runbook is canonical) — same shape: repo content is the source of truth, system/host derives from it.
