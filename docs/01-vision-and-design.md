# 01 — Vision & Design

> **Doc version:** 0.4.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

## One-line vision
Create your own duelist, then fight to the death on tactical maps where every move
and spell **feels** 3D.

## What Sigilfall is
Sigilfall is a **1v1 turn-based tactical duel** that borrows the soul of Dofus (grid,
positioning, line-of-sight, push, terrain) and compresses it into a fast, learnable duel.
You play **your** character — named, dressed and styled by you — while a tiny combat kit
(3 abilities + 1 ultimate) keeps the rules simple.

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
1. **Simple to learn, hard to master** — 3 abilities; depth in positioning, terrain, cooldowns and reads.
2. **Every cast is a moment** — heavy juice on movement and spells.
3. **Yours** — full cosmetic avatar personalization.
4. **Healthy fun** — short matches, no grind, no FOMO, no pay-to-win.

## Core loop — one turn
1. **Move** up to your `Move` value (can be split before and after your action).
2. **Swift** — optionally use your class's one **Swift ability** (doesn't cost your action).
3. **Act** once: basic attack, one ability, or ultimate. Or skip.
4. **Timer:** 30 s per turn + 60 s reserve per round; when both run out, the turn auto-passes.

Abilities go on cooldown (in your turns). The ultimate charges each turn and when you deal damage (ready at 6).

## Win condition & match format
- Reduce the enemy's **HP to 0** → **elimination**. **First to 2 eliminations wins.**
- Round 1: random first player. Afterward the **round loser plays second** (first access to each new shard) **and gets +2 ult charge**.
- Between rounds: HP, cooldowns, shields, Sigil stacks and ult charge reset.

## Why matches end (no shrinking zone)
**Sigil Shards** land at the map center (first one on round-turn 2) and at marked spots. **End your turn on a shard**
to collect it. Every shard gives
an effect **plus a Sigil stack: +1 damage on all your hits for the rest of the round** (max 3).
A player who ignores shards falls behind on every hit and gets caught. From round-turn 9,
shards become **Greater** (double effect). From round-turn 13, **Sigil Burn** drains both heroes a little
more each turn, so no round can stall forever.
**Pure elimination stays the only win condition.** (Full rules in [`03-maps-and-shards.md`](03-maps-and-shards.md).)

## Fun & "healthy addictive" philosophy
- **Mastery** — low floor (3 abilities), high ceiling (positioning, terrain, shard control).
- **Moments** — a dash-into-backstab, a push into a chasm, knocking the enemy off a shard.
- **No dark patterns** — no energy, no loot boxes, no streak FOMO, no pay-to-win. See [`12-progression-and-healthy-engagement.md`](12-progression-and-healthy-engagement.md).

## Key design decisions (locked)
| Decision | Choice |
|----------|--------|
| Pace | Turn-based, Move + Swift + 1 action |
| Players | 1v1 |
| Classes at launch | 4 (Pyra, Warden, Shade, Kael) |
| Win condition | Pure elimination (first to 2) |
| Anti-stalemate | Sigil Shards + stacks, then Sigil Burn from round-turn 13; no zone |
| Art | Real-time stylized 3D (Godot 4), fixed camera with 4 angles |
| Maps | Isometric grid, standard 17×13 |
| Personalization | Avatar creator, cosmetic-only |
| Modes | Tutorial, vs AI, local hot-seat, online async → online live |
| Business | Premium early access + free demo; cosmetics only, never gameplay |
