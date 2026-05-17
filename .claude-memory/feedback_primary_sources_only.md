---
name: Cite only primary upstream sources, never third-party blogs
description: When a project artifact (memory, runbook, CLAUDE.md, commit message) needs to back up a factual claim about upstream software, the citation must be a primary upstream source. Third-party Linux news blogs, hosting-company blogs, and aggregators don't qualify and don't belong in project docs.
type: feedback
originSessionId: 30000000-0000-0000-0000-000000000000
---
When a project artifact (memory file, runbook step, CLAUDE.md
architecture line, commit message body) cites a factual claim about
upstream software — package versions, installer behaviour, kernel
defaults, distro release-cycle facts — the citation must come from
a **primary upstream source**:

- Ubuntu wiki release notes (`wiki.ubuntu.com/...`)
- Canonical's official docs (`ubuntu.com/server/docs/`, `documentation.ubuntu.com/...`)
- Project announcements on the project's own domain (`kubuntu.org`,
  `kde.org`, `ros.org`, `kernel.org`)
- Package metadata (`packages.ubuntu.com`, the upstream `debian/changelog`)
- The project's own source (READMEs, source comments, the actual code)
- Specs / RFCs (`libvirt.org/formatdomain.html`, IETF RFCs, etc.)

**Tertiary sources are not citations.** This explicitly excludes:

- Linux news aggregators / blogs (Tux Machines, OMG! Ubuntu, Phoronix
  posts that aren't a developer's own announcement, It's FOSS)
- Hosting-company blogs (ColoCrossing, DigitalOcean tutorials,
  Linode tutorials)
- Stack Overflow / AskUbuntu / Reddit threads
- Random tutorial sites

These can be useful as *signposts* during research — they often
mention the right keyword that lets you find the primary source —
but they don't get cited in the artifact. Once you've found the
primary source, drop the secondary one.

**Why:** The user explicitly called this out in conversation
(2026-05-09) after I cited Tux Machines and ColoCrossing in a
memory file alongside the official Jammy release notes. Their
correction: *"i dont understand why we have a non official
documenttin reference and context in our document?"* This is also
implied by `CLAUDE.md`'s working conventions: *"Fetch and read
actual documentation, READMEs, or source before recommending
commands. Do not guess from shallow web search snippets."*
Tertiary sources are exactly "shallow web search snippets" repackaged.

**How to apply:**

- During research, if a web search returns a third-party blog as a
  promising lead: read it for the keyword/lead, then **chase the
  primary source** (Ubuntu wiki, project announcement, source
  commit). Cite the primary source, not the blog.
- If you can't find a primary source for a claim, either (a) drop
  the claim from the artifact and just state what you know, or
  (b) flag the claim as unverified and propose to verify it
  against a primary source before committing.
- Same standard applies to my own conversational replies — the
  "Sources:" footer at the end of a chat reply must be primary
  sources, not whatever the search tool returned.
- This complements `feedback_runbook_first.md` point 9 (RTFM
  Ubuntu's own docs but cross-check `packages.ubuntu.com`): both
  are about citation discipline, but this one is the broader rule
  ("only primary, never secondary") and that one is the narrower
  case ("Ubuntu's own docs can be stale on package names —
  cross-check live metadata").
