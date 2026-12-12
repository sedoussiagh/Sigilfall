# ADR-0016 — Action points instead of one action and one Swift

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.5.0
- **Affects:** docs/01, docs/02, docs/03, docs/07, docs/08, docs/10, docs/15. Supersedes ADR-0002.

## Context
One action and one Swift per turn made turns short and predictable: pick the strongest ability off cooldown. The first kits
were plain damage, and the ultimate used its own gauge, one more thing to learn. The owner asked for spell combos in one turn,
an ultimate that follows the same rule as the other spells at a higher cost, and kits with room for outplays.

## Options considered
1. **Two actions per turn**: more combos, but every spell weighs the same.
2. **Action points, ultimate still on a charge gauge**: two resources.
3. **Action points for everything**, up to 2 kept between turns.

## Decision
Option 3. 6 AP per turn, spells cost 2 or 3, the ultimate 6. At most 2 unused AP are kept. Cooldowns stay, so a turn is never
the same spell repeated, and the basic attack is limited to once per turn. The charge gauge and the Swift type are removed.
The Charge shard becomes Energy (+AP next turn), and the round loser starts with 2 AP kept instead of 2 charges.

Moves can no longer be taken back: walking can now hurt (fire), and a step is a commitment.

## Consequences
Keeping 2 AP is a visible threat: the ultimate plus a mobility spell. Turns are longer to think about: the timer goes from
30 to 45 s. HP goes up by about half so that a full combo never kills from full HP. AI must search chains of abilities.

## Revisit when
Human matches last more than 25 minutes, or players often end turns with points they don't know how to use.
