---
name: dont-relitigate-user-choices
description: "Don't treat past user choices (locale, timezone, package picks, partition plans) as defaults-to-fix unless user actually flagged dissatisfaction."
metadata: 
  node_type: memory
  type: feedback
  originSessionId: 0d93279b-67b2-46e7-9292-71e00ee8fe32
---

When a session-handover note or runbook delta frames a past user choice as a "trap" or "default accepted by inertia" (e.g., "user accepted Brussels/Vlaams — flag for correction"), do NOT surface it as a decision to reconsider unless the user actually said they were unhappy with it. Just proceed with what they chose.

**Why:** On 2026-05-18 resume, I asked the user whether they wanted to fix the guest's Brussels/Vlaams locale, treating it as a Calamares-default-accepted-by-inertia per the prior session's handover. The user pushed back: they had deliberately chosen Brussels/Vlaams; Calamares' actual default was New York which they had actively changed away from. The prior handover note was wrong about intent — it should have recorded "user selected X" without inferring whether that was active or passive.

**How to apply:**
- When recording user choices during an interactive walkthrough (Calamares, package pickers, partition tools), write what they selected, NOT inferred intent ("user accepted the default" vs "user actively chose"). If intent matters, ask before recording.
- When reading a handover that says "user accepted X by default, flag for re-check", verify with the user before opening the question. Default to: "you previously chose X — proceeding with that" rather than "do you want to change X?".
- Treat user choices as deliberate unless they explicitly say otherwise. Pushing back on settled decisions is a worse failure mode than missing an opportunity to fix something they wanted fixed.

See also [[project_state_session_handover]] for the empirical correction this came from.
