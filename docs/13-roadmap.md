# 13 — Roadmap

> **Doc version:** 0.4.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

Each milestone ends with something **playable** and a **gate**. Don't start the next milestone
before the gate passes; if it fails, iterate (that's the point of gates).
Durations assume **1 developer part-time (~15 h/week)**; divide by ~2 for full-time.

## Overview

| Milestone | Content | Gate | Est. |
|-----------|---------|------|------|
| **M0 — Graybox** | Rules engine + 2D view, Pyra + Kael, 1 map, shards, hot-seat | 10 playtests: tense? 15–25 min? | 6–8 wks |
| **M1 — Full rules & balance** | 4 classes in graybox, AI bot, headless sims | All matchups 40–60% in sims; humans enjoy all 4 | 6–8 wks |
| **M2 — 3D vertical slice** | 1 map in 3D, Pyra + Kael, movement feel, 2 VFX kits, vs AI | 5 external testers would replay it | 10–12 wks |
| **M3 — Full roster & maps** | Warden + Shade in 3D, 3 maps, tutorial, audio pass | Human win-rates 45–55% | 10–12 wks |
| **M4 — Character creator** | Reduced launch set (14 meshes), slots, avatar in matches | Testers spend 2+ min unprompted | 4–5 wks |
| **M5 — Async online** | Accounts, async matches, validator, notifications | Friends beta: 50 matches with no desync | 8–10 wks |
| **M6 — Early access** | Polish, settings, accessibility, store page, demo | Steam Next Fest demo reviews | 8 wks |
| **M7 — Live online** (post-launch) | Dedicated server, matchmaking, reconnect | Enough concurrent players (queue < 60 s) | 8–10 wks |
| **M8 — Mobile** (post-launch) | Touch controls, compact maps, performance | — | TBD |

## M0 — Graybox (detailed backlog)

Goal: **find out if the game is fun** with colored squares. No art, no polish.

The tasks, in order, with files and acceptance tests, are in [16 — M0 tasks](16-m0-tasks.md).

### Playtest
- [x] Playtest form: [playtests/M0.md](playtests/M0.md)
- [ ] 10 matches with at least 3 different people
- [ ] Write results in `docs/playtests/M0.md`, adjust numbers, bump docs version

**Gate M0:** at least 7/10 matches rated fun ≥ 4/5, median length 15–25 min, no rule players found confusing after one match.

## M1 — highlights
Warden + Shade effects (walls, smoke, teleport, flags), AI ([08](08-ai-design.md)), headless balance runner writing `tools/balance/results/*.csv`, 2 more graybox maps. The tutorial moves to M3: it needs stable rules.
The tasks of M1 to M4 are in [18 — Backlog](18-backlog.md).

**Open the Steam page right after the M2 gate**: wishlists need months to grow, and the slice gives the first trailer.

## M2 — highlights
The tasks are in [17 — M2 tasks](17-m2-tasks.md). Started early: [ADR-0014](decisions/ADR-0014-start-m2-early.md).

Toon shader, camera rig (4 angles, shake, ult framing), `CharacterAssembler` with placeholder mesh, walk/idle/cast/hit/death anims, Pyra + Kael VFX, Sunken Temple 3D, audio placeholders, "fast animations".

## Risk-driven ordering

The riskiest question is "is the duel fun?" → answered in M0 for the price of squares.
The second is "does it look and feel great?" → M2. Online (expensive) only after both are proven.

## Release versioning

- Game tags: `v0.1.0` = end of M0, `v0.2.0` = M1, `v0.3.0` = M2 … `v1.0.0` = full release.
- Docs tags: `docs-vX.Y.Z` (see [README](README.md)).
