# ADR-0009 — Shards are collected at end of turn, first one on round-turn 2

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.4.0
- **Affects:** docs/03, docs/15, game/data/rules.json

## Context
In v0.3 the first shard was on the board on turn 1 and collected on touch. Shade could take it before the
opponent had played. Touch pickup also allowed grab-and-run, and a shard could be collected during the enemy's
turn (by a push), which broke the rule "a shield is always created on its owner's turn".

## Options considered
1. **Keep touch pickup, delay the shard**: fixes turn 1 only.
2. **Collect by ending the turn on the tile**: one rule, exposes the collector, gives counterplay.
3. **Mirrored pairs of shards**: fairer, but removes the randomness we want to keep for now.

## Decision
Option 2. The first shard lands on round-turn 2. Shard events happen at the start of the second player's turn.
Spots and types stay random. Since the second player now gets first access to shards, the round loser plays
second (it was first) and keeps the +2 ult charge.

## Consequences
Pushes, walls and roots can deny a shard. Moving has no side effect, so undo is safe and the engine is simpler.
Haste now only affects the next turn.
Simulations (bots, placeholder numbers): the first player wins 47% of first rounds, against 67% when shards land
before the first player's turn.

## Revisit when
The first player wins less than 45% or more than 55% of first rounds in M1 simulations.
