# ADR-0010 — Sigil Burn guarantees the end of a round

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.4.0
- **Affects:** docs/01, docs/03, docs/15. Completes ADR-0003.

## Context
Stacks and Greater shards push players to fight but don't guarantee an end. In bot simulations, a small share of
rounds never finished. Endless rounds are unacceptable for async play and automated tests.

## Options considered
1. **Nothing**: rare but infinite rounds.
2. **Free stacks for both**: tested, bots became more careful and rounds got longer.
3. **Growing HP loss from round-turn 13**.

## Decision
Option 3: 1 HP on round-turn 13, 2 on 14, 3 on 15… at the start of each unit's turn, ignoring shields.

## Consequences
Every round ends by about round-turn 18. Elimination stays the only win condition. Most rounds end before the burn.

## Revisit when
More than 10% of human rounds reach round-turn 13.
