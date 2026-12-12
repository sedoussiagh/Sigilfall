# ADR-0002 — Swift abilities (one free ability per turn)

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.3.0
- **Affects:** docs/01, docs/02, docs/07

## Context
With one action per turn, mobility abilities (Glide, Flame Dash, Shadow Step) cost the whole turn's action and were almost never worth it. Shade could not teleport then strike, so the assassin had no burst.

## Options considered
1. **Two action points**: flexible but adds a resource to learn and balance.
2. **Free mobility for everything**: removes decisions.
3. **One tagged Swift ability per class** that doesn't use the action.

## Decision
Each class has exactly one Swift ability (its mobility tool). Max one Swift per turn. It doesn't use the action.

## Consequences
Creates signature combos (Step → Backstab, Rush → Bash) with no new resource. New classes must have exactly one Swift ability. AI must generate Swift variants.

## Revisit when
If playtests show Swift turns are too long to read or too strong (e.g. Shade win-rate > 58%).
