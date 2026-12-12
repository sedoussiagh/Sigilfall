# ADR-0011 — Odd map dimensions, 17×13 standard

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.4.0
- **Affects:** docs/03, docs/05, docs/08

## Context
Maps must be symmetric and have exactly one center shard spot. A 16×12 grid has no middle tile, so no standard
map could satisfy both rules.

## Options considered
1. **Four center tiles**: more rules for nothing.
2. **Odd dimensions**.

## Decision
Both dimensions are odd: 17×13 standard, 13×11 compact, up to 21×15 epic. C is the exact middle tile.

## Consequences
The map loader can check symmetry strictly. Mentions of 16×12 in older ADRs are historical.

## Revisit when
17×13 feels too large or too small in M0 playtests.
