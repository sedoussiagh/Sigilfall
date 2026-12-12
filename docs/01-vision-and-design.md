# 01 — Vision & Design

> **Doc version:** 0.6.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

## One-line vision
Create your own duelist, then fight to the death on tactical maps where every move
and spell **feels** 3D.

## What Sigilfall is
Sigilfall is a **1v1 turn-based tactical duel** that borrows the soul of Dofus (grid,
positioning, line-of-sight, push, terrain) and compresses it into a fast, learnable duel.
You play **your** character — named, dressed and styled by you — while a tiny combat kit
(6 abilities, one currency: action points) keeps the rules simple.

## Experience goals
- A new player understands the rules in the **first minute**.
- A full match lasts **15–25 minutes**.
- Every cast is a *moment*: anticipation, impact, particles, camera shake.
- The same rules engine powers **AI, local and online** play.

## Target audience
- Dofus / Wakfu / Into the Breach / LoL fans who want something quick but beautiful.
- Players who love character creators.
- Casual-to-mid strategy players (turn-based = no reflexes, phone-friendly later).

## Design pillars
1. **Simple to learn, hard to master** — 6 abilities, 6 action points; depth in positioning, terrain, cooldowns and reads.
2. **Every cast is a moment** — heavy juice on movement and spells.
3. **Yours** — full cosmetic avatar personalization.
4. **Healthy fun** — short matches, no grind, no FOMO, no pay-to-win.

## Core loop — one turn
1. **Move** up to your `Move` value (can be split between your spells). Steps can't be taken back.
2. **Spend 6 action points (AP)** on any abilities, in any order: 2 or 3 AP for a spell, 6 for the ultimate.
3. **Keep up to 2 AP** for your next turn.
4. **Timer:** 45 s per turn + 60 s reserve per round; when both run out, the turn auto-passes.

Abilities go on cooldown (in your turns). The ultimate is ready on your 3rd turn of the round.

## Win condition & match format
- Reduce the enemy's **HP to 0** → **elimination**. **First to 2 eliminations wins.**
- Round 1: random first player. Afterward the **round loser plays second** (first access to each new shard) **and starts with 2 AP kept**.
- Between rounds: HP, cooldowns, shields, Sigil stacks and kept AP reset. Each player then takes **one bonus out of three** for the rest of the match ([02](02-classes-and-combat.md)), the loser first.

## Why matches end (no shrinking zone)
**Sigil Shards** land anywhere on the map, announced one round-turn before (first one on round-turn 2). **Walk over a shard**
to take it. Every shard gives
an effect **plus a Sigil stack: +10 damage on all your hits for the rest of the round** (max 3).
A player who ignores shards falls behind on every hit and gets caught. From round-turn 9,
shards become **Greater** (double effect). From round-turn 13, **Sigil Burn** drains both heroes a little
more each turn, so no round can stall forever.
**Pure elimination stays the only win condition.** (Full rules in [`03-maps-and-shards.md`](03-maps-and-shards.md).)

## Fun & "healthy addictive" philosophy
- **Mastery** — low floor (one currency), high ceiling (combos, positioning, terrain, shard control).
- **Moments** — hooking Pyra into her own comet, a push into a chasm, snatching a shard on the way to a hit.
- **No dark patterns** — no energy, no loot boxes, no streak FOMO, no pay-to-win. See [`12-progression-and-healthy-engagement.md`](12-progression-and-healthy-engagement.md).

## Key design decisions (locked)
| Decision | Choice |
|----------|--------|
| Pace | Turn-based, Move + 6 action points |
| Players | 1v1 |
| Classes at launch | 4 (Pyra, Warden, Shade, Kael) |
| Win condition | Pure elimination (first to 2) |
| Anti-stalemate | Sigil Shards + stacks, then Sigil Burn from round-turn 13; no zone |
| Art | Real-time stylized 3D (Godot 4), fixed camera with 4 angles |
| Maps | Isometric grid, standard 17×13 |
| Personalization | Avatar creator, cosmetic-only |
| Modes | Tutorial, vs AI, friend on the same PC or network (one window each), online async → online live |
| Business | Premium early access + free demo; cosmetics only, never gameplay |
