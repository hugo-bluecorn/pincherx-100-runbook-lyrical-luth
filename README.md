# pincherx-100-runbook-lyrical-luth

A community port of the Trossen Interbotix **PincherX-100** install
machinery to **ROS 2 Lyrical Luth** (May 2026 LTS) on **Kubuntu 26.04
LTS Resolute**. Forked from the [Humble-targeted
runbook](https://github.com/hugo-bluecorn/pincherx-100-runbook) at
commit `e2200ba`.

## Why this fork exists

The PincherX-100 has been [discontinued by
Trossen](https://www.trossenrobotics.com/pincherx100) — the product page
carries the banner *"THIS PRODUCT HAS BEEN DISCONTINUED"*. Trossen's
`xsarm_amd64_install.sh` stops at Humble; they have not ported it to
Iron, Jazzy, or Lyrical, and won't.

For existing PincherX-100 owners who want to keep using the arm on newer
ROS 2 distros, the only path forward is to patch the installer and
substitute newer Trossen source branches. This project does that work
for Lyrical Luth and documents the patch as a reproducible runbook.

**If you're a new buyer** rather than an existing owner: Trossen
recommends the **ViperX 300 S** (6 DOF, 750 g payload) or
**WidowX 250 S** (6 DOF, 250 g payload) as successors.

## Status

**Phase 0 — Phase-0 reset just landed.** No phase work has been done
on the Lyrical fork yet. The Humble runbook's Phase 1-7 docs are
preserved as starting points with TODO banners flagging where they
need updating for Resolute 26.04 + Lyrical.

The parent project at https://github.com/hugo-bluecorn/pincherx-100-runbook
is at Phase 3 done (Humble + Jammy 22.04 + Noble 24.04 host), available
as a known-working baseline if the port doesn't pan out.

## Repository layout

```
pincherx-100-runbook-lyrical-luth/
├── README.md                you are here
├── CLAUDE.md                project rationale, architecture, constraints
├── LICENSE                  Apache 2.0
├── runbook/                 phase-by-phase setup instructions
│   ├── 00-overview.md       start here — phase index + adaptation guide
│   └── NN-*.md              one file per phase; pre-existing are starting points
├── reference/               explanatory notes that aren't sequential steps
├── vm/                      canonical libvirt domain XML
├── installers/              patched Trossen installer (populated in Phase 3)
├── scripts/                 utility scripts
└── .claude-memory/          curated memory files for AI assistant continuity
```

## Conventions used in the runbook

Same as the parent Humble project:

- **Commands** in fenced code blocks; `$` for user, `#` for root.
- **Why:** boxes explain reasoning behind each step.
- **Verify:** boxes describe expected success indicators.
- **Adapt:** boxes flag values likely to differ per setup.
- **Watch out:** boxes call out known failure modes.

## For another AI assistant onboarding to this project

This repo includes a `.claude-memory/` directory with curated project
context ready to seed a Claude Code session. After cloning:

```bash
./scripts/bootstrap-claude-memory.sh
```

The script copies the memories into `~/.claude/projects/<slug>/memory/`,
where `<slug>` is derived from the project's clone path on this host.
Then start Claude Code in the project directory — memory loads
automatically.

The memories include working conventions, architecture decisions,
hardware specifics, QEMU/libvirt reference material, and the full
rationale for the Lyrical port (including the discontinuation citation
and the Trossen-source SHA pins). Anyone (human or AI) onboarding to
the project starts with that context already loaded.

## License

Licensed under the [Apache License, Version 2.0](LICENSE), inherited
from the parent Humble project. The patched Trossen installer (once
produced in Phase 3) retains its upstream BSD-3-Clause copyright with
a `Modifications:` note.

## Parent project

Forked from: https://github.com/hugo-bluecorn/pincherx-100-runbook
@ commit `e2200ba`. The parent's GitHub URL is preserved in this repo's
`upstream-humble` git remote for ancestry visibility.
