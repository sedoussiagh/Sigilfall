# ADR-0003 — Sigil stacks as the anti-stalemate engine

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.3.0
- **Affects:** docs/01, docs/03, docs/07

## Context
Big maps + pure elimination risk endless kiting. v0.2 shards were partly defensive (Life +6 HP, Ward), which made matches longer.

## Options considered
1. **Shrinking zone / timer**: works but feels punitive and conflicts with the pillar.
2. **Objectives (capture points)**: adds a second win condition.
3. **Shards that grant permanent +1 damage per round (stacks), with escalating Greater shards**.

## Decision
Every shard gives +1 Sigil stack (max 3, +1 damage on all damaging actions for the round) on top of its effect. Shards become Greater from round-turn 9. Heal reduced to 3.

## Consequences
Ignoring shards costs 1–3 damage per hit, which shortens rounds (sim: 3–5 turns with 2 stacks). Shard control becomes the main strategic layer. Snowball risk: mitigated by the loser bonus and the max of 3.

## Revisit when
If round winners are decided by the first shard in more than ~70% of rounds (too snowbally).
