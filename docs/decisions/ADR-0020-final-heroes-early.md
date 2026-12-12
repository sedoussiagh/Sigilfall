# ADR-0020 — Final hero models before the playtest

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.4.0
- **Affects:** docs/17, docs/18. Changes one consequence of ADR-0014: "The M0 gate still has to pass before M2-05".

## Context
M2-05, M3-01 and M3-02 waited for the playtests M0-17 and M1-15. The owner wanted to continue with them, and approved the four models seen in the game.

## Options considered
1. **Wait for the playtests.**
2. **Make the final models now.**

## Decision
Option 2. The playtests M0-17 and M1-15 are still to do.

## Consequences
Testers see the final look. If a playtest changes what a hero does, its model may need a retouch: the models are scripts (`tools/blender/heroes.py`), so it is quick.

## Revisit when
A playtest changes the weapon or the role of a hero.
