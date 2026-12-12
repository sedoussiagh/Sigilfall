# 02 — Classes & Combat

> **Doc version:** 0.4.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

## Universal combat model

Every class has:

- **Stats:** `HP`, `Move` (tiles/turn, 4-directional), basic attack (**3 damage**, class range).
- **3 abilities** with cooldowns in *your* turns. **Exactly one is Swift** (⚡): it does **not** use your action.
- **1 ultimate:** +1 charge at the start of your turn, +1 the first time you deal damage each turn. Ready at **6**.

**A turn:** Move (can be split before/after acting) + optional Swift ability + **one action** (basic attack, ability or ultimate).

> All numbers are **placeholders for the graybox prototype**, kept on purpose until real playtests.
> They live in `game/data/classes/*.json`: change both in the same commit.
> Exact rulings (order of effects, edge cases) are in [15](15-rules-reference.md).

## The four classes

| Class | Archetype | HP | Move | Basic attack | Swift ability |
|-------|-----------|----|------|--------------|---------------|
| 🔥 Pyra | Ranged burst | 18 | 4 | 3 dmg, range 2–5, LoS | Flame Dash |
| ❄️ Warden | Control | 20 | 4 | 3 dmg, range 1–3, LoS | Glide |
| 🗡️ Shade | Assassin | 16 | 5 | 3 dmg, range 1 | Shadow Step |
| 🛡️ Kael | Bruiser (beginner) | 22 | 4 | 3 dmg, range 1 | Bull Rush |

---

### 🔥 Pyra — Ranged Burst
*Fragile, long reach, spike damage. Minimum range 2 on her basic attack and Fireball: she must make space.*

| Ability | Effect | Cooldown |
|---------|--------|----------|
| Fireball | **5 dmg**, range 2–5, LoS | 2 |
| ⚡ Flame Dash | Dash up to 3 tiles in a straight line; 1 dmg to the enemy if crossed | 3 |
| Ember Shield | **3-point shield**; when it breaks, 2 dmg to the attacker if adjacent | 4 |
| **Inferno (Ult)** | **6 dmg** in a 5-tile straight line. Ignores walls & smoke, destroys Frozen Walls | 6 charges |

---

### ❄️ Warden — Control
*Shapes the board with slows and walls.*

| Ability | Effect | Cooldown |
|---------|--------|----------|
| Ice Shard | **4 dmg**, range 1–4, LoS; target **−2 Move** next turn | 2 |
| Frozen Wall | **2-tile wall** within range 3 (3 HP per tile); blocks movement & LoS; melts after 3 turns | 3 |
| ⚡ Glide | **+2 Move** this turn and ignore slows | 3 |
| **Blizzard (Ult)** | **5 dmg** to the enemy within 3 tiles + **root** next turn | 6 charges |

---

### 🗡️ Shade — Assassin
*Lowest HP, best burst. Strike, then vanish.*

| Ability | Effect | Cooldown |
|---------|--------|----------|
| Backstab | **4 dmg**, range 1; **+2 if you used Shadow Step this turn** | 2 |
| ⚡ Shadow Step | Teleport to any free tile within 3 (no LoS needed) | 2 |
| Smoke Bomb | 3×3 smoke on Shade for 2 turns; blocks LoS; Shade takes −1 dmg inside | 4 |
| **Assassinate (Ult)** | Range 1: **6 dmg**, or **10 dmg** if target ≤ 50% HP | 6 charges |

---

### 🛡️ Kael — Bruiser
*Durable, forgiving, uses terrain to hit hard. Recommended first class.*

| Ability | Effect | Cooldown |
|---------|--------|----------|
| Shield Bash | **4 dmg**, range 1, **push 2**; +2 dmg if stopped by a wall, obstacle or edge | 2 |
| ⚡ Bull Rush | Charge up to 3 tiles in a line; if you stop adjacent to the enemy, they get −1 Move next turn | 3 |
| Iron Skin | **3-point shield**; your next basic attack deals +2 | 3 |
| **Earthbreaker (Ult)** | **6 dmg** to the enemy within 2 tiles, push 1, gain a **4-point shield** | 6 charges |

---

## Soft matchup dynamics (not hard counters)

| Class | Leans strong vs | Leans weak vs | Why |
|-------|-----------------|---------------|-----|
| Pyra | Warden | Shade | Out-ranges the controller; Inferno breaks walls. Gets dove by the assassin. |
| Warden | Shade, Kael | Pyra | Slows and walls shut down melee; out-ranged by burst. |
| Shade | Pyra | Kael | Bursts the glass cannon; out-tanked by the bruiser. |
| Kael | Shade | Warden | Survives burst, pushes into terrain; kited and slowed. |

Target: every matchup between **45% and 55%** win-rate.

## Combat rules

- **Line of sight (LoS):** needs an unblocked straight line. Obstacles, walls, smoke and tall grass block it. Chasms and water don't.
- **Cooldowns** tick down at the start of your turn.
- **Push:** stops at obstacles, walls, units and the map edge. Pushed into a chasm/water = 3 dmg, and the unit stays on the last floor tile before it.
- **Slow:** −X Move on the target's next turn only. **Root:** can't walk next turn (can still act and teleport, but not dash, charge or Glide).
- **Shields:** absorb damage before HP. One at a time (highest wins). **Expire after the opponent's next 2 turns.**
- **Sigil stacks** (from shards): +1 damage on your actions and ultimate (not on Swift, collision or chasm damage) for the rest of the round, max 3.

## Time-to-kill check (simulation)

Old estimate, ignores movement and shards. Turns in contact for the attacker (row) to kill the defender (column), with the defender refreshing its shields:

| | Pyra | Warden | Shade | Kael |
|---|---|---|---|---|
| **Pyra** | 5 | 5 | 4 | 7 |
| **Warden** | 7 | 5 | 4 | 8 |
| **Shade** | 4 | 4 | 4 | 5 |
| **Kael** | 6 | 5 | 4 | 8 |

With 2 Sigil stacks: **3–5 turns** everywhere.

## Balance principles
- **4–7 turns of fighting per round**, ~1 ult per hero per round.
- Every class gets exactly one Swift ability; new classes must respect this.
- Track per-class and per-matchup win-rates from the first graybox match. **Tune numbers, not rules.**
