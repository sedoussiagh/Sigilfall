# 12 — Progression & Healthy Engagement

> **Doc version:** 0.3.0 · **Status:** Draft · **Last updated:** 2026-12-12

## 1. Philosophy

Players come back because matches are **fun and they're getting better**, not because the game
punishes them for leaving. Fun = **mastery + moments + self-expression**.

## 2. Hard rules (the "no list")

Sigilfall will **never** have:

- ❌ Energy / stamina limiting how much you play
- ❌ Loot boxes or any paid randomness
- ❌ Daily login rewards, streaks, or "come back in X hours" timers
- ❌ Limited-time items that never return (FOMO)
- ❌ Pay-to-win: anything bought affects appearance only
- ❌ Premium currency with odd bundles hiding real prices
- ❌ Notifications other than "it's your turn" (async) and opt-in news
- ❌ Gameplay power gained through grinding (all classes and abilities available from the start)

Changing any line above requires an ADR and is expected to be rejected.

## 3. What progression exists

### Mastery (per class)
- **Class mastery level 1–10**, earned by playing matches with that class (win or lose: +XP for playing, small bonus for winning; no XP for leaving).
- Each level unlocks a **cosmetic**: trim color, idle stance, spell-VFX tint at level 10.
- XP curve: ~3 matches per early level, ~8 per late level → level 10 in ~50 matches. No acceleration items.

### Achievements ("Feats")
Skill and fun-based, never "play 7 days in a row". Examples:
- *Wall Breaker* — destroy a Frozen Wall with Inferno.
- *Into the Abyss* — push an enemy into a chasm.
- *Untouched* — win a round without taking damage.
- *Sigil Lord* — hold 3 Sigil stacks.
- *Comeback* — win a match after losing round 1.
Each feat gives a profile badge; a few give cosmetics.

### Ranked (live online, later)
- Visible rank tiers based on MMR, seasonal reset is **soft** (partial), season rewards are cosmetic badges only.

## 4. Session design

- A match is 15–25 min; after each match the game shows the results and **"Play again" or "Main menu"** — no extra hooks.
- Optional "Take a break?" reminder after 2 hours of continuous play (setting, on by default, easy to turn off).
- Async matches let people play on their schedule.

## 5. Monetization guardrails (if cosmetics are sold)

- Prices shown in real currency.
- Everything sold is visible and previewable on your own character before buying.
- Purchased items are permanent and never removed.
- Free cosmetic updates continue alongside paid ones.
- See [ADR-0007](decisions/ADR-0007-business-model.md).

## 6. Metrics we track (and those we don't optimize)

| Track | Why |
|-------|-----|
| Match completion rate | Are matches fun to finish? |
| Average match length | Pacing target 15–25 min |
| Win-rate per class/matchup/map | Balance |
| Tutorial completion | Onboarding |
| Day-7 / Day-30 return rate | Health, **not** a target to game with dark patterns |

We do **not** optimize for "time spent per day".

Analytics: anonymous, opt-in, documented in the privacy policy.
