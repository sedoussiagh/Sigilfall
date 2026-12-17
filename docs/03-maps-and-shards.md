# 03 — Maps & Sigil Shards

> **Doc version:** 0.9.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

## 1. Grid basics

- **Isometric square grid**, rendered in 3D. Logical coordinates `(x, y)`, origin `(0, 0)` top-left, `x` to the right, `y` down.
- **Movement:** 4-directional (no diagonals). Movement cost 1 per tile ([ADR-0008](decisions/ADR-0008-four-directional-grid.md)), +1 for a step that leaves a tile next to the enemy (tackle, [15](15-rules-reference.md) §2).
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

Design rule: the Manhattan distance between **any** P1 spawn and **any** P2 spawn is **11–20 tiles**: never in reach on the first turn, and contact in ~2–4 turns with Move 4–5.
Each player has **9 spawns**, different on each map: the middle, the flanks, some closer, some further back.

## 2. Terrain

| Terrain | ID | Walkable | Blocks LoS | Special |
|---------|----|----------|------------|---------|
| Floor | `.` | ✅ | ❌ | — |
| Obstacle (rock, pillar, tree, wall) | `#` | ❌ | ✅ | Push stopped here: Kael's bonus damage |
| Chasm / deep water | `~` | ❌ | ❌ | Pushed into it: **13–17 dmg per tile the push had left**, the unit stays on the last floor tile before the chasm |
| Tall grass | `"` | ✅ | ✅ through it | A unit **in** grass can be targeted only from adjacent tiles (distance 1). Units in grass can target out normally if LoS from their tile is clear. |
| Spawn tile P1 / P2 | `1` / `2` | ✅ | ❌ | 3–11 per side (9 on the launch maps); both players pick one at the same time before the round, hidden until both are ready |
| Center | `C` | ✅ | ❌ | Exactly one per map. Decoration only |

Dynamic blockers (created in combat): **Frozen Wall** tiles (block movement + LoS, 30 HP, melt after 3 turns) and **Smoke** (blocks LoS only, 2 turns).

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
| 1 | Beam on a random tile: everybody sees the first shard coming. |
| 2 | The first shard lands. It is always **Power**. |
| 4 → 5, 7 → 8, 10 → 11… | Beam, then the shard lands one round-turn later. |

- The tile is drawn among **all walkable tiles** without a shard, at least **3 tiles from both heroes**, so nobody gets it for free.
- The tile and the type are drawn **when the beam appears** and shown to both players.
- **Max 2 shards** on the board: if 2 are there when a beam is due, that spawn is skipped.
- A unit standing on the beam tile does not block the landing.
- Random choices come from the seeded match RNG ([15](15-rules-reference.md) §11).

Why random: the fight moves across the whole map instead of staying at the center ([ADR-0017](decisions/ADR-0017-shards-anywhere.md)).
Giving the second player first access to new shards makes up for playing second.

### Picking up
- **Enter the tile** → you take it: walking, landing from a dash, pushed or pulled. A walk goes on after it.
- Dashes take the shards they cross (not the one under the enemy). A shard that lands on a hero is taken at the end of that hero's own turn.
- Effect + **1 Sigil stack** (max 3, +10 damage per action for the rest of the round).
- Stacks are lost at the end of the round.

The beam gives one round-turn to race for the tile, or to block the way. Never push the enemy over a shard.

### Shard types
| Shard | Weight | Effect | Greater (round-turn ≥ 9) |
|-------|--------|--------|--------------------------|
| ⚡ Power | 25 | Next damaging action +20 | +40 |
| 👟 Haste | 20 | +3 Move next turn | +5 |
| 🔷 Energy | 20 | +2 AP next turn | +4 |
| 🛡️ Ward | 20 | 40-point shield | 80-point shield |
| ❤️ Mend | 15 | Heal 50 (not above max HP) | Heal 90 |

A shard is Greater if it **lands** on round-turn 9 or later. Data: `game/data/shards.json`.

### Sigil Burn (end of long rounds)
From round-turn 13, the active unit loses HP at the start of its turn: 10 on RT 13, 20 on RT 14, 30 on RT 15…
It ignores shields and can eliminate. It guarantees that every round ends ([ADR-0010](decisions/ADR-0010-sigil-burn.md)).

### Damage formula (for reference, owned by 02)
```
damage = drawn_damage × (1.5 if critical) + sigil_stacks × 10 + (power_bonus if consumed) + other_bonuses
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
`graybox_01`. Open, pillars, central chasm ring around the center. Teaches LoS and pushes.

### Frozen Pass
`frozen_pass`. Two corridors split by a frozen lake (water = chasm tiles), tall-grass flanks. The center is an island reached by a narrow causeway from each corridor; on each side, two slabs of thin ice give a shortcut that works once. Rewards Warden walls and Shade ambushes.

### Ashen Ruins
`ashen_ruins`. Tight corners, many obstacles, short sightlines. Kael and Shade shine, Pyra must play the edges.

The player chooses the map before the match, or "random": the match seed then draws it. `game/tests/unit/test_maps.gd` checks the rules of §5 (except 7) on every map.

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
    "........#........",
    "...1........#.2..",
    "..1..#.~.~....2#.",
    "..#...~..#~.\"\"...",
    ".11...~...~...22.",
    "..1.....C.....2..",
    ".11...~...~...22.",
    "...\"\".~#..~...#..",
    ".#1....~.~.#..2..",
    "..1.#........2...",
    "........#........",
    "..#...........#.."
  ],
  "props": { "barrel": [[5, 8], [11, 4]], "pillar": [[9, 2], [7, 10]] },
  "decor_seed": 1234
}
```

- One string per row, one character per tile (IDs from §2).
- The loader validates: size (both dimensions odd), exactly one `C` on the middle tile, 3–11 spawns per side, spawn distance (11–20), symmetry, connectivity (every walkable tile reachable).
- `props`: tiles of the barrels, cracked pillars and cracked slabs (`barrel`, `pillar`, `slab`; rules in [15](15-rules-reference.md) §15). The loader checks that they are on plain floor, symmetrical,
  and that the map stays connected with every slab fallen and every barrel and pillar standing.
- `theme`: `temple`, `frost` or `ash`. For now it only changes the colors of the temple pieces in 3D (own pieces: M3) — gameplay never depends on it.
- The example above is illustrative; real layouts are designed in the graybox.

## 8. Living scenery

| Object | Numbers | Temple | Frozen Pass | Ashen Ruins |
|--------|---------|--------|-------------|-------------|
| Barrel | 40 damage within 1 tile, then fire | 2 | – | 4 |
| Cracked pillar | 40 HP, 50 damage on 2 tiles | 2 | 2 | – |
| Cracked slab | chasm once left | – | 4 | 2 |

On Frozen Pass, the slabs are thin ice: a shortcut across the lake, for one crossing on each side.

## 9. Elevation (post-launch)

2–3 height tiers: +1 range when shooting down, high ground blocks LoS from below. Not in launch scope.
