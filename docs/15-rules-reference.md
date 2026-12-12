# 15 — Rules Reference

> **Doc version:** 0.4.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

Exact rulings for `core/`. Read only the section your task names. Numbers live in `game/data/`;
this doc defines **behavior**. If a case is missing here, add a ruling before coding it.

## 1. Turn order

**Start of turn** (unit U is active):
1. If second player: shard step (§10).
2. Sigil Burn: if round-turn ≥ 13, U loses `round_turn − 12` HP, ignoring shields. If U dies, the round ends.
3. U's cooldowns −1 (min 0).
4. U's ult charge +1 (max 6).
5. U's shield timer −1; at 0 the shield is removed.
6. Tick the walls and smoke **created by U** (−1); at 0 they are removed.
7. `move_left` = 0 if rooted, else `max(0, move + haste − slow)`. Haste is consumed.
8. Reset `action_used`, `swift_used`, `damage_charge_gained`.

**During the turn**, in any order: moves (split freely while `move_left` > 0), one Swift, one action or ultimate.

**End of turn:**
1. If U stands on a shard, U collects it (§10).
2. Remove slow and root from U.
3. The other player's turn starts. After the second player, `round_turn` +1.

A cooldown of 2 means: used on your turn *t*, usable again on your turn *t+2*.

## 2. Movement

- 4 directions, 1 point per tile. `#`, `~`, Frozen Walls and the enemy block. Grass, smoke and shards don't.
- Walking triggers nothing: no pickup, no damage.
- `MoveCommand.path` excludes the start tile. Each step must be adjacent to the previous one.

## 3. Line of sight

Opaque tiles: `#`, tall grass, Frozen Wall, smoke. Start and target tiles are never tested. Units don't block.

```
los(a, b):
  nx = |b.x - a.x| ; ny = |b.y - a.y| ; sx, sy = signs ; (x, y) = a ; ix = iy = 0
  while ix < nx or iy < ny:
    c = (1 + 2*ix) * ny - (1 + 2*iy) * nx
    if c == 0:                                  # exact corner
      if opaque(x+sx, y) and opaque(x, y+sy): return false
      x += sx; y += sy; ix += 1; iy += 1
    elif c < 0: x += sx; ix += 1
    else:       y += sy; iy += 1
    if (x, y) != b and opaque(x, y): return false
  return true
```

It is symmetric: `los(a, b) == los(b, a)` for every pair. Test values are in §12.

## 4. Targeting types

| Type | Legal target |
|------|--------------|
| `unit` | The enemy, or a Frozen Wall tile, at Manhattan distance in `range`, with LoS if `los` |
| `self` | No target |
| `line_tile` | Free tile in a cardinal line within `range`. Every tile before it must be free floor, or be listed in `crosses` |
| `direction` | One of 4 directions; affects the next `length` tiles, through everything |
| `free_tile` | Any free tile within `range`, no LoS needed |
| `tile_pair` | Two adjacent free tiles, both within `range`, no LoS needed, without shard or beam |
| `enemy_within` | The enemy within `range`, no LoS needed |

- *Free tile* = floor, grass, smoke, spawn or shard spot, with no unit and no wall.
- **Tall grass:** a unit standing in it can be targeted by `unit` abilities only from distance 1. `direction` and `enemy_within` ignore grass.
- Min range counts: Pyra can't use basic or Fireball at distance 1.
- In a command, the target tile is: the enemy (`unit`, `enemy_within`), the caster (`self`), the landing tile (`line_tile`),
  or the tile next to the caster (`direction`; a direction that leaves the map at once is illegal).

## 5. Damage

For each `damage` / `damage_line` op of an **action or ultimate**:

1. `amount` (or `execute_amount` if target HP × 100 ≤ max HP × `execute_below_pct`, shield not counted, checked before damage)
2. + conditional bonus of the op, + `next_basic_bonus` if it is a basic attack (consumed)
3. + attacker's Sigil stacks, + Power (consumed)
4. − `owner_damage_reduction` if the target is the Shade who owns the smoke it stands in (min 0)
5. Shield absorbs first, the rest goes to HP.

- **No stacks and no Power** on: Swift damage, collision, chasm, Ember Shield reflect. Steps 4–5 still apply.
- **Ult charge:** +1 the first time U deals damage > 0 on its own turn, any source, absorbed or not. An ultimate sets the charge to 0 first, so it can give 1 back.
- **Frozen Wall target:** it loses `amount` + stacks + Power HP; the other effects and the ult charge don't apply.
- Effects run in the order of the data. If the target dies, the remaining effects on it are skipped; self effects still run.

## 6. Push

- Direction: from attacker to target on the axis with the larger difference; if equal, the x axis.
- Tile by tile. Blocked by `#`, wall, map edge → stop, apply `collision_damage` once (even if the first step is blocked).
- Next tile is `~` → stop on the current tile, apply 3 chasm damage. This is not a collision.

## 7. Statuses

| Status | Effect | Ends |
|--------|--------|------|
| Slow | −X Move on the next turn. Doesn't add up: highest wins | End of that turn |
| Root | `move_left` = 0; no Flame Dash, Bull Rush or Glide. Shadow Step and actions allowed | End of that turn |
| Power | +X on the next `damage` op of an action or ultimate. Highest wins | When used |
| Haste | +X Move next turn. Highest wins | Start of next turn |

## 8. Shields, walls, smoke

- **Shield:** one at a time. A new one replaces the old one (amount, timer and break effect) only if its amount is ≥ the current amount. Timer = 2, so it covers exactly 2 enemy turns.
- **Ember Shield:** when an attack brings it to 0 and Pyra survives, the attacker takes 2 damage if at distance 1 at that moment. Expiring doesn't trigger it.
  "Attack" = any damage from an enemy ability, its push damage included. A reflect never triggers another reflect.
  If it eliminates the attacker, the rest of the ability is cancelled.
- **Frozen Wall:** timer 3, 3 HP per tile. Removed at the start of Warden's 3rd next turn.
- **Smoke:** 3×3 around Shade (clipped to the map), timer 2. A new cast replaces the old one.

## 9. Ability rulings

- **Flame Dash** crosses the enemy (1 damage) and chasms, not obstacles or walls, and must land on a free tile.
  The crossing damage applies after landing, so a broken Ember Shield compares the distance from the landing tile.
- **Bull Rush** crosses nothing. If it ends at distance 1 of the enemy, the enemy gets slow 1.
- **Iron Skin:** the bonus waits until the next basic attack. It doesn't add up.
- **Glide:** `move_left` +2, plus the Move lost to slow this turn.
- **Backstab** gets +2 if Shadow Step was used this turn, before it.
- **Inferno** hits the enemy if in the 5 tiles and destroys every Frozen Wall in them.
- **Earthbreaker:** damage, push 1, then the shield, even if the enemy dies.

## 10. Shards

Shard step, at the start of the **second player's** turn:
1. If a beam is waiting, its shard lands (Greater if round-turn ≥ 9).
2. If round-turn is 1, 4, 7, 10…, create a beam: pick the spot, then the type.

- 1st, 3rd, 5th… beam: the center **C**, or a random empty **S** if C still holds a shard. Others: a random empty **S**.
- *Empty* = no shard and no Frozen Wall (a unit is fine). C follows the same test. If no spot is empty, skip the beam.
- 2 shards on the board after step 1 → no beam this time (the alternation still advances).
- The first type is always Power, without an RNG roll. Others: weighted draw from `shards.json`.
- The alternation and "the first type is Power" restart every round.
- List the spots by y, then x, before drawing, so the result is deterministic.
- Collecting: effect first, then +1 stack (max 3).

## 11. Random numbers and state hash

```gdscript
class_name SigilRng extends RefCounted
const MASK := 0xFFFFFFFF
var state: int

func _init(match_seed: int) -> void:
	state = match_seed & MASK
	if state == 0:
		state = 0x9E3779B9

func next() -> int:
	state ^= (state << 13) & MASK
	state ^= state >> 17
	state ^= (state << 5) & MASK
	return state

func roll(n: int) -> int:   # 0 .. n-1
	return next() % n
```

| Seed | First 5 values of `next()` |
|------|----------------------------|
| 1 | 270369, 67634689, 2647435461, 307599695, 2398689233 |
| 42 | 11355432, 2836018348, 476557059, 3648046016, 3759983556 |

Weighted draw: `r = roll(sum of weights)`, then walk the list in file order.

**Order of rolls in a match:** first player (`roll(2)`), then per beam: spot (only if random), then type.

**State hash:** FNV-1a 32-bit over the UTF-8 bytes of `JSON.stringify(state.to_dict(), "", true)` (sorted keys, ints only).

## 12. Test values

All on `game/data/maps/graybox_01.map.json`, coordinates `(x, y)`.

| Line of sight | Expected |
|---------------|----------|
| (8,6) → (8,2) | clear |
| (2,6) → (14,6) | clear |
| (8,6) → (7,4) | clear |
| (7,3) → (9,5) | clear |
| (8,6) → (5,3) | clear |
| (7,5) → (7,9) | blocked |
| (8,3) → (9,5) | blocked |
| (11,4) → (14,4) | blocked (grass) |
| (4,2) → (6,4) | blocked |
| (10,5) → (8,3) | blocked |

| Pathfinding (no units in the way) | Expected |
|-----------------------------------|----------|
| Distance (2,6) → (8,6) | 6 |
| Distance (2,6) → (8,3) | 9 |
| Tiles within 4 moves of (2,6), start included | 33 |

## 13. Rounds

- Round 1: random first player. Next rounds: the loser plays **second**, with +2 ult charge.
- Reset between rounds: everything except the score and the RNG state.
- **Spawns:** the second player picks a spawn tile first, then the first player.
- The round ends at the first unit at HP ≤ 0. Damage is applied one hit at a time, so both can't die together.
- Timers live outside `core/`: on timeout, `MatchController` sends `EndTurnCommand`.
