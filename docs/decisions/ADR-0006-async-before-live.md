# ADR-0006 — Async online before live online

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.3.0
- **Affects:** docs/09, docs/13

## Context
1v1 live matchmaking needs many concurrent players; a new indie game rarely has them. Live servers also cost more to build and run.

## Options considered
1. **Live first**.
2. **Async (correspondence) first**, live later.

## Decision
Ship async online (Nakama + validator) in M5; live online in M7 only if the player base supports it.

## Consequences
Works with few players, cheaper infra, fits a premium early access. Live players must wait for M7.

## Revisit when
If wishlists/demo numbers show a large audience before M5.
