# ADR-0018 — Damage ranges and critical hits

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.7.0
- **Affects:** docs/02, docs/07, docs/08, docs/10, docs/15, game/data/classes, game/data/rules.json

## Context
Every spell always dealt the same damage, so a fight could be computed to the last point. The owner asked for what Dofus does:
damage between two numbers and a chance of a critical hit.

## Options considered
1. **Wide ranges and strong critical hits**: exciting, but luck decides rounds.
2. **Narrow ranges (about ±13%) and ×1.5 critical hits**, with a chance written per spell.
3. **Ranges only**: no big moment.

## Decision
Option 2. The middle of each range is the old value, so the balance doesn't move by design. 15% critical chance on basic attacks,
10% on other spells, 5% on ultimates: the strongest spell should not also be the luckiest. Only the damage drawn is multiplied.
Fire, pushes, chasms, shields and heals stay fixed: what comes from position can still be computed.
The comet draws when it is cast, so the enemy knows what is coming.

## Consequences
Average damage goes up by 2.5 to 7.5%, and rounds are slightly shorter (median 5 turns with bots instead of 6). A finishing blow is no longer certain: the
preview says "KO!" only when it is. Draws come from the match RNG, so replays and matches between two windows still agree.
Someone who changes their copy of the game could read the next draws in a match with a friend: online play (M5) must keep the seed on the server.

## Revisit when
Players say they lost a round to luck, or never notice critical hits.
