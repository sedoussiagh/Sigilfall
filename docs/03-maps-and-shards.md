# 03 — Maps & Sigil Shards

> **Doc version:** 0.5.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

## 1. Grid basics

- **Isometric square grid**, rendered in 3D. Logical coordinates `(x, y)`, origin `(0, 0)` top-left, `x` to the right, `y` down.
- **Movement:** 4-directional (no diagonals). Movement cost 1 per tile ([ADR-0008](decisions/ADR-0008-four-directional-grid.md)).
- **Distance / range:** Manhattan distance `|dx| + |dy|`. "Range 2–5" means `2 ≤ distance ≤ 5`.
- **Straight line** (dashes, Inferno): one of the 4 cardinal directions.
- **Units block movement** (you can't walk through the enemy).

### Map sizes
| Format | Size | Use |
|--------|------|-----|
| Standard | **17×13** | All launch maps |
| Compact | 13×11 | Mobile, tutorial |
| Epic | up to 21×15 | Post-launch |

**Both dimensions must be odd**, so the grid has a true middle tile for **C**. With an even dimension,
a single center tile can't be mirror-symmetric.

Design rule: the Manhattan distance between **any** P1 spawn and **any** P2 spawn is **11–14 tiles** → contact in ~2–3 turns with Move 4–5.

## 2. Terrain

| Terrain | ID | Walkable | Blocks LoS | Special |
|---------|----|----------|------------|---------|
| Floor | `.` | ✅ | ❌ | — |
| Obstacle (rock, pillar, tree, wall) | `#` | ❌ | ✅ | Push stopped here: Kael's bonus damage |
| Chasm / deep water | `~` | ❌ | ❌ | Pushed into it: **3 dmg**, the unit stays on the last floor tile before the chasm |
| Tall grass | `"` | ✅ | ✅ through it | A unit **in** grass can be targeted only from adjacent tiles (distance 1). Units in grass can target out normally if LoS from their tile is clear. |
| Spawn tile P1 / P2 | `1` / `2` | ✅ | ❌ | 3–5 per side; player picks one before round start |
| Shard spot | `S` | ✅ | ❌ | Marked spawn location |
| Center shard spot | `C` | ✅ | ❌ | Exactly one per map |

Dynamic blockers (created in combat): **Frozen Wall** tiles (block movement + LoS, 3 HP, melt after 3 turns) and **Smoke** (blocks LoS only, 2 turns).

## 3. Line of sight (LoS)

- LoS is checked **from tile center to tile center** with a supercover line (Bresenham variant that includes every tile the line touches).
- Blocked if any **intermediate** tile is an obstacle, Frozen Wall, smoke, or tall grass. Units do **not** block LoS.
- Source and target tiles never block their own LoS (except the tall-grass rule above).
- If the line passes exactly through a corner between two tiles, it is blocked **only if both** corner tiles block (permissive, Dofus-like).
- Debug overlay in the graybox: show LoS for the hovered tile (must-have for testing).

## 4. Sigil Shards

### Spawn timeline
"Round-turn" (RT) = one full exchange (both players have played once). All shard events happen at the
start of the **second player's turn**.

| Round-turn | Event |
|------------|-------|
| 1 | Beam at **C**: everybody sees the first shard coming. |
| 2 | First shard lands at **C**. It is always **Power**. |
| 4 → 5, 7 → 8, 10 → 11… | Beam, then the shard lands one round-turn later. |

- Beams alternate: **C**, random **S**, **C**, random **S**…
- The spot and the type are drawn **when the beam appears** and shown to both players.
- If **C** still holds a shard when it should get a beam, use a random **S** without a shard instead.
- **Max 2 shards** on the board: if 2 are there when a beam is due, that spawn is skipped.
- A unit standing on the beam tile does not block the landing.
- Random choices come from the seeded match RNG ([15](15-rules-reference.md) §11).

Why: on turn 1 a fast class could take the center before the opponent had played. Giving the second player first
access to new shards also cancels the advantage of moving first (simulated: 47% round wins for the first player, against 67% when
shards land before the first player's turn).

### Picking up
- **End your turn on the tile** → you collect it. Walking, dashing or being pushed over it does nothing.
- Effect + **1 Sigil stack** (max 3, +1 damage per action for the rest of the round).
- Stacks are lost at the end of the round.

Taking a shard means standing still in a known place: the enemy can deny it with a push, a wall or a root ([ADR-0009](decisions/ADR-0009-shard-pickup-and-timing.md)).

### Shard types
| Shard | Weight | Effect | Greater (round-turn ≥ 9) |
|-------|--------|--------|--------------------------|
| ⚡ Power | 25 | Next damaging action +2 | +4 |
| 👟 Haste | 20 | +3 Move next turn | +5 |
| 🔷 Energy | 20 | +2 AP next turn | +4 |
| 🛡️ Ward | 20 | 3-point shield | 6-point shield |
| ❤️ Mend | 15 | Heal 3 (not above max HP) | Heal 6 |

A shard is Greater if it **lands** on round-turn 9 or later. Data: `game/data/shards.json`.

### Sigil Burn (end of long rounds)
From round-turn 13, the active unit loses HP at the start of its turn: 1 on RT 13, 2 on RT 14, 3 on RT 15…
It ignores shields and can eliminate. It guarantees that every round ends ([ADR-0010](decisions/ADR-0010-sigil-burn.md)).

### Damage formula (for reference, owned by 02)
```
damage = base_damage + sigil_stacks + (power_bonus if consumed) + other_bonuses
damage_to_hp = max(0, damage - shield)   # shield absorbs first
```

## 5. Map design rules

1. **Mirror symmetry** (point or axis) for fairness, with **C** on the exact middle tile. Asymmetric maps only post-launch.
2. **Center** has at least 2 approach routes; at least one route is covered by LoS blockers.
3. At least **2 choke points** and **1 chasm/water feature** (push plays).
4. At least **6 obstacles adjacent to open floor** (Kael wall-bash spots).
5. Tall grass: 2–4 patches, never adjacent to a spawn.
6. **No tile** is more than 4 tiles from an obstacle (prevents open-field kiting).
7. Validate with the AI: 100 AI-vs-AI matches per map, P1 win-rate between 45% and 55%.

## 6. Launch maps

### Sunken Temple (beginner)
Open, pillars, central chasm ring around the center spot. Teaches LoS and pushes.

### Frozen Pass
Two corridors split by a frozen lake (water), tall-grass flanks. Rewards Warden walls and Shade ambushes.

### Ashen Ruins
Tight corners, many obstacles, short sightlines. Kael and Shade shine, Pyra must play the edges.

## 7. Map file format (v1)

Maps are plain text in `game/data/maps/<id>.map.json` so they can be edited by hand and diffed in Git.

```json
{
  "id": "sunken_temple",
  "name": "Sunken Temple",
  "version": 1,
  "size": [17, 13],
  "theme": "temple",
  "symmetry": "point",
  "tiles": [
    "..#...........#..",
    "........#....S...",
    ".S..........#....",
    ".....#.~.~.....#.",
    "..#...~..#~.\"\"...",
    "..1...~...~...2..",
    "..1.....C.....2..",
    "..1...~...~...2..",
    "...\"\".~#..~...#..",
    ".#.....~.~.#.....",
    "....#..........S.",
    "...S....#........",
    "..#...........#.."
  ],
  "decor_seed": 1234
}
```

- One string per row, one character per tile (IDs from §2).
- The loader validates: size (both dimensions odd), exactly one `C` on the middle tile, 3–5 spawns per side, spawn distance (11–14), symmetry, connectivity (every walkable tile reachable).
- 3D decoration (which rock mesh, which tree) is chosen from `theme` + `decor_seed` — gameplay never depends on it.
- The example above is illustrative; real layouts are designed in the graybox.

## 8. Elevation (post-launch)

2–3 height tiers: +1 range when shooting down, high ground blocks LoS from below. Not in launch scope.
