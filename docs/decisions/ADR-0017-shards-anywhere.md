# ADR-0017 — Shards land anywhere and are taken on the way

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.6.0
- **Affects:** docs/01, docs/03, docs/10, docs/15, game/data/rules.json. Supersedes ADR-0009.

## Context
Half of the shards landed on the center and taking one meant ending the turn on it. Rounds were fought in the same place, and
the turn spent standing on a shard felt like a chore. The owner asked for random places and for walking over one to be enough.

## Options considered
1. **More marked spots**: still learned by heart after a few matches.
2. **Any walkable tile**: a new race each time, but a shard may land next to one hero.
3. **Any walkable tile at least 3 tiles from both heroes** when the beam appears.

## Decision
Option 3. Entering the tile takes the shard, whoever enters and however: walking, landing from a dash, pushed or pulled. The walk
goes on. Dashes fly over shards, as they do over fire. A shard landing on a hero is taken at the end of that hero's own turn.
The beam one round-turn before, the first Power shard and the timing of ADR-0009 stay.

## Consequences
Grab-and-run is now part of the game; the beam is what gives the enemy time to answer. A hero can get a shield or a heal during
the enemy's turn, by being pushed on a shard. Bots: whoever plays first wins 51% of Pyra vs Kael rounds instead of 65%.

## Revisit when
Players say that shards decide rounds by luck.
