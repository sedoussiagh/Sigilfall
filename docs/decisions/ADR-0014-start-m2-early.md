# ADR-0014 — Start M2 before the M0 playtest

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.4.0
- **Affects:** docs/13, docs/17. Changes the order set by ADR-0005.

## Context
The M0 code is finished and playable, the human playtest (M0-17) isn't done. The owner wants to start the 3D view now.

## Options considered
1. **Wait for the M0 and M1 gates** (ADR-0005).
2. **Start M2 with the parts that survive a rule change**, keep class-specific art for after the playtest.

## Decision
Option 2. View, camera, lighting, map and rig first. Final hero models and ability effects wait for M0-17.

## Consequences
The game looks like its final direction earlier, which also helps testers. Risk: 3D work is wasted if the duel isn't fun.
The M0 gate still has to pass before M2-05. The graybox views stay for debugging.

## Revisit when
The M0 playtest is done.
