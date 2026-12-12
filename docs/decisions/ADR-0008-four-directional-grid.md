# ADR-0008 — 4-directional movement, Manhattan ranges

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.3.0
- **Affects:** docs/02, docs/03, docs/07

## Context
Movement, ranges and lines need one consistent geometry. Dofus uses 4-directional movement on an isometric grid.

## Options considered
1. **4-directional + Manhattan distance** (Dofus-like).
2. **8-directional + Chebyshev distance** (more fluid, diagonal ambiguity for LoS and pushes).

## Decision
4-directional movement, Manhattan distance for ranges, straight lines in the 4 cardinal directions.

## Consequences
Simple mental model, diamond-shaped ranges familiar to Dofus players, simpler pushes and dashes.

## Revisit when
If playtests find movement too restrictive on 16×12 maps.
