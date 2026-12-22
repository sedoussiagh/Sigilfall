# 15 — Rules Reference

> **Doc version:** 0.9.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

Exact rulings for `core/`. Read only the section your task names. Numbers live in `game/data/`;
this doc defines **behavior**. If a case is missing here, add a ruling before coding it.

## 1. Turn order

**Start of turn** (unit U is active):
1. If second player: shard step (§10). Then, if U stands on a shard, U takes it (§10).
2. Sigil Burn: if round-turn ≥ 13, U loses `(round_turn − 12) × 10` HP, ignoring shields. If U dies, the round ends.
3. The comets and the raised swords **of U** land (§9). If someone dies, the round ends.
4. U's cooldowns −1 (min 0), uses per turn back to 0.
5. U's shield timer −1; at 0 the shield is removed. Same for U's shadow.
6. Tick the walls, smoke and fire **created by U** (−1); at 0 they are removed.
7. If U has 3 Chill or more, U is rooted for this turn and its Chill goes back to 0 (§7). `move_left` = 0 if rooted, else `max(0, move + haste − slow)`. Haste is consumed.
8. `ap` = 6 + points kept + energy (+ Last Breath, §14). All are consumed.

**During the turn**, in any order: moves (split freely while `move_left` > 0) and abilities. An ability needs its cost in AP,
a cooldown at 0 and, if it has a limit per turn, a use left. The ultimate has no other condition. A command is final.

**End of turn:**
1. If U stands on a shard, U takes it (§10): only possible if it landed on U during this turn.
2. If U stands in fire, it burns (§8). If U dies, the round ends.
3. U loses 1 Thirst if none of its blows hit since the start of this turn (§7). Remove slow and root from U. U keeps `min(ap, 2)` points (3 with Reserve).
4. The other player's turn starts. After the second player, `round_turn` +1.

A cooldown of 2 means: used on your turn *t*, usable again on your turn *t+2*. The ultimate starts each round with a cooldown of 3: usable on your 3rd turn.

## 2. Movement

- 4 directions, 1 point per tile. **Tackle:** a step that starts on a tile next to the enemy hero (4 directions) costs `tackle_cost` (1) more, also from one such tile to another. Only walking: teleports, dashes, slides, pushes and pulls pay nothing. A step costing more than `move_left` can't be taken.
- `#`, `~`, Frozen Walls, barrels, cracked pillars (§15) and the enemy block. Grass, smoke and shards don't.
- The walk stops on a hidden trap that springs (§8). The path is never refused because of it, and its preview doesn't show it.
- Entering a tile with a shard takes it (§10), and the walk goes on. Each burning tile entered hurts (§8); if the unit dies, it stops there.
- The path offered to the player crosses as little fire as the points left allow, then costs as few points as possible (tackle included), then is as short as possible.
- `MoveCommand.path` excludes the start tile. Each step must be adjacent to the previous one.

## 3. Line of sight

Opaque tiles: `#`, tall grass, Frozen Wall, smoke, cracked pillar. Start and target tiles are never tested. Units don't block.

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
| `unit` | The enemy, or a Frozen Wall, barrel or pillar tile, at Manhattan distance in `range`, with LoS if `los`, in the same row or column if `line` |
| `tile` | Any walkable, Frozen Wall, barrel or pillar tile in `range`, with LoS if `los`, with or without a unit. Damage only hits the enemy or the object on it |
| `self` | No target |
| `line_tile` | Free tile in a cardinal line within `range`. Every tile before it must be free floor, or be listed in `crosses` |
| `direction` | One of 4 directions; affects the next `length` tiles, through everything. For a slide: a direction whose first tile is free |
| `free_tile` | Any free tile within `range`, no LoS needed |
| `tile_pair` | Two adjacent free tiles, both within `range`, no LoS needed, without shard or beam |
| `enemy_within` | The enemy within `range`, no LoS needed |
| `own_wall` | One of the caster's Frozen Wall tiles within `range`, no LoS needed |
| `own_shadow` | The caster's shadow, at any distance, if its tile is free (`occupied`: even under a unit) |
| `own_spear` | The tile where the caster's spear is planted, at any distance or within `range`, no LoS needed; with `free`, only if no unit stands on it |

- *Free tile* = floor, grass, smoke, or spawn, with no unit, wall, barrel or pillar. A fallen slab is a chasm.
- **Tall grass:** a unit standing in it can be targeted by `unit` abilities only from distance 1. `tile`, `direction` and `enemy_within` ignore grass.
- Min range counts: Pyra can't use Fire Bolt or Fireball at distance 1.
- In a command, the target tile is: the enemy (`unit`, `enemy_within`), the caster (`self`), the landing tile (`line_tile`),
  the tile next to the caster (`direction`; a direction that leaves the map at once is illegal), the tile of the wall (`own_wall`) or of the
  shadow (`own_shadow`) or of the spear (`own_spear`). `tile_pair` sends two tiles, in any order; every other ability refuses a second one.

## 5. Damage

For each `damage` / `damage_line` op of an ability:

1. A number drawn between the two of `amount`, both included (of `execute_amount` if target HP × 100 ≤ max HP × `execute_below_pct`, shield not counted, checked before damage).
   Critical hit: × `critical_damage_pct` / 100, rounded down
2. + conditional bonus of the op, + `next_basic_bonus` if it is a basic attack (consumed)
3. + attacker's Sigil stacks × 10, + Power (consumed)
4. − `owner_damage_reduction` if the target is the Shade who owns the smoke it stands in (min 0)
5. Shield absorbs first, the rest goes to HP.

- **Critical hit:** drawn once per cast, at the start, for any ability with a `crit` chance, even if it ends up hitting nothing. It counts for all
  the damage the ability draws, not for bonuses, stacks, Power, collision or chasm.
- **Drawn, never critical:** collision and chasm (§6), drawn when the hit happens.
- **Not drawn, never critical:** fire, explosion, falling pillar, trap, Ember Shield reflect, heals, Sigil Burn, and the shields of bonuses and shards (Opening Guard, Shielding Dash, Ward).
- **Shields of spells** (Iron Skin, Earthbreaker, Ember Shield, Frost Ward, High Guard): a number drawn between the two, both included, never critical, even when Earthbreaker's damage is. A lower draw still never replaces a higher shield.
- **Previews** show the lowest and highest damage without a critical hit, "KO!" if the lowest kills and "KO?" if the highest or a critical hit would. They never use the real draw. Bots count the middle of the range.
- **No stacks and no Power** on: fire, comets, collision, chasm, explosion, falling pillar, trap, Ember Shield reflect. Steps 4–5 still apply.
- With several damaging abilities in a turn, stacks count on each; Power only on the first.
- Conditional bonuses are checked when the op runs: Fire Bolt looks at the fire under the enemy at that moment.
  Its fire bonus (10–20) is drawn right after the damage, only when the enemy stands in fire, and a critical hit doesn't double it.
- **Frozen Wall target** (`unit` and `tile`, whoever raised the wall): it loses `amount` (critical included) + stacks × 10 + Power HP. Nothing else applies to it: no conditional or next basic bonus (kept),
  no Chill, push, pull or slow. Fire is still lit, after the damage: a wall destroyed by Fireball leaves a burning tile.
- **Smoke:** step 4 counts for every hit, fire, comet and collision included. A hit brought down to 0 does nothing, and doesn't break a shield.
- Effects run in the order of the data. If the target dies, the remaining effects on it are skipped; self effects still run.

## 6. Push and pull

- Direction: from attacker to target on the axis with the larger difference; if equal, the x axis.
- Tile by tile. Blocked by `#`, wall, barrel, pillar, map edge → stop, collision damage once (even if the first step is blocked).
- Next tile is `~` or a fallen slab → stop on the current tile, chasm damage. This is not a collision.
- **Damage of both:** `push_damage_per_tile` (13–17) × the tiles the push still had to go, the blocked one included: push 3 blocked at once = 3 tiles, after 2 steps = 1. Drawn once between (13 × tiles) and (17 × tiles), the same for every spell. Brutal Impact adds 5 to both numbers, collision only.
- A pull never deals collision damage; at a chasm it counts the tiles it had left like a push.
- A shard on a tile entered is taken by the target, and each burning tile entered hurts at once (§8). If the target dies, it stops there.
- **Pull** (Chain Hook): same rules toward the attacker, until the tile next to it. Reaching the attacker is not a collision.

## 7. Statuses

| Status | Effect | Ends |
|--------|--------|------|
| Slow | −X Move on the next turn. Doesn't add up: highest wins | End of that turn |
| Root | `move_left` = 0; no dash, no slide, no Blast Jump. Teleports and other abilities allowed | End of that turn |
| Chill | Adds up. At the start of a turn with 3 or more: root for that turn, and back to 0, whatever was above 3 is lost | When it turns into a root, or end of the round |
| Power | +X on the next `damage` op of an ability (Power shard, War Cry). Highest wins | When used |
| Haste | +X Move next turn. Highest wins | Start of next turn |
| Energy | +X AP next turn. Highest wins | Start of next turn |
| Next basic bonus | +X on the next basic attack (Iron Skin). Highest wins | When used, or end of the round |
| Thirst | Morgrave only, 0 to 3, what goes over is lost. Both players see it | Spent by Quench or Crimson Harvest, −1 at the end of a turn without a hit, 0 at the start of a round |

**Thirst:** Steel Bite, Red Waltz, Sentence and Tyrant's Fall give 1 when they hit the enemy, even if the shield or the smoke takes it all; a Frozen Wall, a barrel or a pillar gives nothing.
A hit is one of these four, Quench or Crimson Harvest. Black Rush and Blood Tithe give Thirst but are not hits: a turn with nothing else still loses 1 at its end.

## 8. Shields, fire, walls, smoke

- **Shield:** one at a time. A new one replaces the old one (amount, timer and break effect) only if its amount is ≥ the current amount. Timer = 2, so it covers exactly 2 enemy turns.
- **Ember Shield:** when an attack brings it to 0 and Pyra survives, the attacker takes 40 damage if at distance 1 at that moment. Expiring doesn't trigger it.
  "Attack" = any damage from an enemy ability, its push damage included. Fire, comets, explosions, falling pillars and traps are not attacks. A reflect never triggers another reflect.
  If it eliminates the attacker, the rest of the ability is cancelled.
- **Iron Skin:** when an attack brings it to 0 and Kael survives, his next basic attack deals +30. Same definition of "attack". The bonus doesn't add up.
- **Fire:** on walkable tiles only (not obstacles, chasms or Frozen Walls). 16 to 24 damage, drawn at each burn, to **any** unit, its owner included, when it enters
  a burning tile by walking, being pushed or pulled, or landing from a dash, and when it ends its turn on one. Lighting a fire under
  a unit doesn't hurt it at once. Timer 2, so it covers exactly 2 enemy turns. A new fire replaces the old one, whoever lit it.
  Fire doesn't block LoS, and it goes out only with time.
- **Frost Ward:** when an attack brings it to 0 and Warden survives, the attacker gets 2 Chill, at any distance. Same definition of "attack".
  Broken during the attacker's own turn, the Chill counts from their next turn.
- **Frozen Wall:** timer 3, 30 HP per tile, each tile on its own. Removed at the start of Warden's 3rd next turn. Raising one puts out the fire of its tiles.
  A comet still lands there, without hurting the wall.
- **Smoke:** 3×3 around Shade (clipped to the map, obstacles and chasms included), timer 2. A new cast replaces the old one. A tile holds one smoke: the last one.
- **Shadow:** appears on the tile Shade leaves with Shadow Step. One at a time, a new one replaces it. Timer 3, so it covers exactly 3 enemy turns.
- **Dagger** (Shade's basic): range 1–3 with LoS. 26–34 next to her, 18–26 at 2 or 3 tiles. Critical hits and bonuses apply to the amount of that distance.
  It blocks nothing, can't be targeted, and both players see it.

- **Spear (Nyra):** in her hand, or planted on a tile. She has it in hand at the start of each round. Planted, it blocks neither passage nor sight, can't be targeted,
  both players see it and the enemy can't take it. It stays until she has it back; there is no time limit. Nyra takes it back by entering its tile in any way (or ending her turn on it), before the shard, the fire and the trap.
  - *Where it is planted:* Throw on the enemy: the tile just behind them, in the direction of the throw. If nobody can walk there (obstacle, wall, barrel, pillar, chasm, edge), the tile of the enemy.
    Throw on an empty tile: that tile. Throw on a Frozen Wall, barrel or pillar: the damage first, then that tile if it is now free to walk on, else the last walkable tile before it; if that is Nyra's own tile, she keeps the spear.
  - If its tile later becomes a wall or a hole, the spear stays there: it can still be recalled, not vaulted to.
- **Trap:** hidden: only its owner sees it. The enemy knows that a trap was set, not where, and neither previews nor bots use it against them.
  Springs when the enemy of its owner enters the tile in any way, after the shard and the fire: 60 damage, then −2 MP at once (min 0) during that unit's own turn, or slow 2 during the other one.
  A walk stops there; a push goes on. Never springs for its owner. No time limit, gone at the end of the round. Two per player: a third one removes the oldest.

## 9. Ability rulings

- **Styles:** each class has three. Each style after the first replaces two spells of the first one, everything else is the same. The style is chosen with the spawn at the start of each round (§13); the launch screen only gives the first default.
- **Shot** (Aëla): the damage, then +2 MP this turn (none if rooted), hit or not. Not at distance 1.
- **Falcon Arrow** goes through everything to the edge of the map, like Inferno, and leaves Frozen Walls alone.
- **Leap** (Aëla), **Ground Slam** (Kael) and **Frost Step** (Warden) are jumps, like Blast Jump. Ground Slam then hits around the landing tile ("Around a tile").
- **Arrow Rain** needs no LoS and hits around its tile ("Around a tile"). **Fire Arrow** is a Fireball: damage to the enemy on the tile, then the tile and its 4 neighbors burn.
- **Wolf Trap** is a trap of Shade's Trap (§8): two at most, the oldest goes.
- **Crossing** and **Last Breath** (Ren) are dashes in a straight line that cross the enemy (Last Breath chasms too), never obstacles or walls, and land on a free tile.
  If the enemy stood on a tile crossed, they are hit after the landing: an attack, Stacks and Power count. A dash that crosses nobody hurts nobody.
- **Dance of Three Blades:** 3 blows, each drawn apart; one critical draw for the spell. Stacks and Power count on the first blow only. The blows stop when the enemy is eliminated.
- **Whirlwind** follows "Around a tile", around Ren; he is never hurt. **Gale Step** gives the shield, then +2 MP (none if rooted). **Focus** gives Power like War Cry.
- **Fire Wall** (Pyra) lights the 3 walkable tiles in front of her, in a straight line, through everything, nobody hurt yet. **Ember Rain** follows "Around a tile", then lights the middle tile and its 4 neighbors.
- **Ice Prison** and **Net Arrow:** damage, then root (§7). **Maul**, **Knife Fan** and **Hobbling Arrow:** damage, then slow.
- **Surf** (Nyra) is a Glide. **Tidal Wave** is a Shockwave. **Quickstep** (Shade): +2 MP this turn, none if rooted.
- **Chains** (Morgrave) is a Chain Hook that feeds the sword. **Bloodletting:** damage, then the heal, then 1 Thirst if it hit.
- **Detonation:** damage, then push 1 (§6), collision 13–17 (§6). No fire.
- **Blast Jump** flies over everything, obstacles and walls included, to a free tile. Landing: shard, fire, trap, Shielding Dash, then the damage, if she is still alive.
- **Around a tile** (Blast Jump, Exploding Shadow): the 3×3 tiles around the landing tile or the shadow, through everything. One draw for all: the enemy, then each barrel, pillar and Frozen Wall (by y, then x).
  It is an attack. Stacks and Power count, and Power is kept if nothing is hit.
- **Frost Nova** needs no LoS, like Blizzard. **Ice Lance** looks at the Chill when it hits and doesn't use it up.
- **Exploding Shadow:** legal even if a unit stands on the shadow. The shadow then disappears. Shade isn't hurt.
- **War Cry:** Power 30 (it doesn't add up with a Power shard) and +1 MP this turn, none if rooted.
- **Shockwave** goes through everything, like Inferno, but leaves Frozen Walls alone. It pushes only an enemy it hits.
- **Without the spear:** Thrust has range 1–2 and 20–26, High Guard gives 25–45, Throw can't be used. Skylance doesn't change.
- **Recall:** allowed in the turn of the Throw. The spear comes back in a straight line from its tile to Nyra's, through everything; the line crosses the same tiles as the
  line of sight (§3), a corner touches neither side. The enemy is hit if they stand on one of these tiles, the spear's own tile included. Walls, barrels and pillars are not hit. Grass and smoke don't matter.
  It is an attack. Legal even if nobody is hit. Stacks and Power count, and Power is kept if nobody is hit.
- **Vault** is a jump, like Blast Jump: over everything, not while rooted, to the spear's tile if it is free. She takes the spear, then: shard, fire, trap. Allowed in the turn of the Throw.
- **Skylance** goes through everything, like Inferno, and leaves Frozen Walls alone. It pushes only an enemy it hits. The planted spear doesn't move.
- **Lightning Rod** (Tempest) needs the spear planted, at any distance, no LoS. It strikes like Red Waltz, but around the spear: its tile and the 8 around, the enemy, barrels, pillars and walls; never Nyra. The spear stays.
- **Arc** (Tempest) needs the spear planted. It goes along the way of the Recall, through everything, and hits only the enemy; walls, barrels and pillars are not hit. The spear stays. Allowed in the turn of the Throw.
- **Blood Tithe** takes 20 HP, shield ignored. It is not damage: nothing reduces it, nothing reacts to it. Illegal at 20 HP or less, so it never kills him.
- **Black Rush** crosses nothing, like Bull Rush. 1 Thirst if it ends at distance 1 of the enemy and he is still alive.
- **Red Waltz** and **Tyrant's Fall** follow "Around a tile"; the leap is a jump, like Blast Jump. Morgrave is never hurt by his own sword.
- **Quench** goes through everything, like Inferno, and leaves Frozen Walls alone. The bonus of the Thirst comes after the critical hit, and also counts on barrels and pillars.
- **Quench** and **Crimson Harvest** spend the Thirst only if they hit the enemy. The heal of Crimson Harvest comes after its damage.
- **Sentence:** marks 3 tiles in a straight line from the tile next to him (clipped to the map), seen by both players. It falls at step 3 of his next turn, wherever he is, through everything, and hurts only the enemy:
  not him, not walls, barrels or pillars. The damage is drawn when it is cast and shown on the board. Like a comet, it is not an attack and takes no Stacks or Power. Hit or missed: 1 Thirst, and it counts as a hit of that turn.
- **Dashes** fly over fire: only the landing tile burns. They take the shards on the tiles crossed, in order, and go on; the shard under the enemy stays theirs. Then the landing tile counts as usual.
- **Flame Dash** crosses the enemy and chasms, not obstacles or walls, and must land on a free tile. It lights the tile she leaves
  and the tiles crossed, the enemy's included, not the landing tile.
- **Bull Rush** crosses nothing. If it ends at distance 1 of the enemy, the enemy gets slow 1.
- **Fireball** lights its target and the 4 neighbors, after the damage.
- **Comet:** marks 3×3 tiles (clipped to the map) around the target. It lands at step 3 of its owner's next turn and deals its damage to every unit
  in them, the same number for both, drawn when it is cast and shown on the board: the enemy first, then the owner if the enemy is still alive. It ignores LoS and grass, then lights its walkable tiles (fire rules of §8, after the damage, not if the round is over), and
  doesn't affect Frozen Walls. Several comets land in the order they were cast.
- **Inferno** hits the enemy if in the 5 tiles, destroys every Frozen Wall in them, then lights them.
- **Shatter** removes the chosen tile only, then hits the enemy if at distance 1 of it: damage, then 1 Chill. Legal without an enemy nearby, to reopen a path.
- **Glide** goes straight until the tile before an obstacle, a wall, a unit, a chasm or the edge. Same rules as a dash for fire, shards and root.
- **Blizzard** needs no LoS and ignores walls, grass and smoke.
- **Shadow Step** and **Shadow Swap** are teleports, not dashes: allowed while rooted, and nothing on the way counts. Landing takes the shard, then burns (§10).
- **Shadow Swap** exchanges the two places; the shadow keeps its turns left. Illegal if a unit (Shade included) or a wall stands on the shadow's tile.
- **Backstab:** the bonus counts if the enemy is at distance 1 or less of the shadow (4 directions) when the spell hits.
- **Assassinate:** the shield doesn't count for the 40%.
- **Earthbreaker:** damage, push 3, then the shield, even if the enemy dies.

## 10. Shards

Shard step, at the start of the **second player's** turn:
1. If a beam is waiting, its shard lands (Greater if round-turn ≥ 9).
2. If round-turn is 1, 4, 7, 10…, create a beam: draw the tile, then the type.

- The tile is drawn among all walkable tiles without shard, Frozen Wall or cracked slab, at Manhattan distance 3 or more from both units. If there is none, skip the beam.
- 2 shards on the board after step 1 → no beam this time.
- A unit may come on the tile after the beam: the shard still lands.
- The first type is always Power, without an RNG roll. Others: weighted draw from `shards.json`.
- "The first type is Power" restarts every round.
- List the tiles by y, then x, before drawing, so the result is deterministic.
- **Taking:** whoever enters the tile, during any turn: walking, crossing or landing from a dash, pushed or pulled. Effect first, then +1 stack (max 3), then the fire of the tile if it burns, then the trap (§8).
- A unit that starts its turn on a shard takes it at once, right after the shard step: haste and energy count for this turn. A shard that lands on the first player is taken at the start of their next turn, unless the enemy pushes them away first.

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

**Order of rolls in a match:** first player (`roll(2)`), then per beam: tile, then type (except the first beam of a round); per cast of an ability with a `crit` chance: critical (`roll(100) < crit`),
then each damage op that hits: `lowest + roll(highest − lowest + 1)`. The comet draws when it is cast.
At the end of a round that isn't the last: the 3 bonuses of the loser, then the 3 of the winner (§14).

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

- Round 1: random first player. Next rounds: the loser plays **second**, and starts with 2 AP kept.
- Reset between rounds: everything except the score, the bonuses (§14) and the RNG state.
- **Spawns:** at the start of each round, both heroes stand on the middle tile of their list of spawns (by y, then x). Both players then choose at the same
  time, in any order: keep it, or pick another of their spawns. The tile is final once the player is ready. The enemy sees the default one until both are ready;
  then both tiles are shown and the first player's turn starts. The result doesn't depend on who was ready first.
- **Style:** with the spawn, each player picks one of the styles of their hero, hidden like the tile. The default is the style of the last round (round 1: the one chosen before the match).
  Once both are ready, both styles are shown (`StyleShown`), then the tiles. A new style takes its cooldowns at the start of the round; HP, Move, AP kept and the shield of Opening Guard are the same.
- Barrels, pillars and slabs are back at the start of each round (§15).
- The round ends at the first unit at HP ≤ 0. Damage is applied one hit at a time, so both can't die together.
- Timers live outside `core/`: on timeout, `MatchController` sends `EndTurnCommand`.

## 14. Bonuses between rounds

After every round except the last, each player takes one bonus out of three and keeps it until the end of the match. Numbers: `game/data/boons.json`.

- **Offer:** drawn when the round ends, for the loser, then for the winner. Pool: the bonuses for all heroes and those of the player's hero, in file order, including those for a spell of any of its styles (`needs`),
  without the ones the player already has. Three times: `roll(size of the pool)`, and the bonus drawn leaves the pool. Both players may be offered the same one.
- **Order:** the loser picks first, then the winner, who has seen that pick. Then the next round starts (§13). Nothing else is legal in between.
- **Time:** 20 s each, outside `core/`. Then the first bonus of the offer is taken. The reserve of the turn doesn't count.
- The bonuses of both players are visible all the time. A bonus for a spell the current style doesn't have is kept but does nothing; it works again in a style that has the spell.

| Bonus | Ruling |
|-------|--------|
| Light Boots | +1 Move, before slow and haste |
| Reserve | Keeps up to 3 AP at the end of a turn |
| Tough Skin | +30 max HP, from the start of the round. Percentages count the new maximum |
| Opening Guard | Shield 40 at the start of each round. It covers the first 2 enemy turns, whoever plays first. Breaking it does nothing special |
| Keen Eye | +10 to the critical chance of abilities that have one |
| Shard Hunter | Taking a shard heals 30, after the effect of the shard |
| Ember Feet | Fire deals 10 less to this hero (6 to 14), whoever lit it. Comets and Inferno don't change |
| Last Breath | At step 8 of a turn, if HP × 100 ≤ max HP × 30: +2 AP. Once per round |
| Lasting Embers | Pyra's fire has timer 3 instead of 2 |
| Shielding Dash | Flame Dash or Blast Jump: after the landing and its fire, shield 20, by the rule of §8: it never replaces a higher one |
| Brutal Impact | +5 per tile left to the collision damage of Kael's pushes (§6). Chasms don't change |
| Long Chain | Chain Hook: range 2–5 |
| Thick Ice | Each wall tile raised has 50 HP |
| Biting Cold | Ice Dart gives 2 Chill. Walls still take none |
| Lasting Shadow | Shadow Step leaves a shadow with timer 4 |
| Dense Smoke | −30 instead of −20 in their own smoke |

## 15. Living scenery

Placed by the map file (doc 03 §7), numbers in `rules.json`. "Player" below is the one whose command, or comet, started it all.

**Barrel** — blocks movement, not sight.
- It explodes when an attack or a comet hits it, whatever the damage, and when a unit is pushed or pulled into it: after the collision damage, if the unit is still alive. Fire next to it does nothing.
- Order: the barrel disappears; **40 damage** to every unit within 1 tile, diagonals included, through obstacles, the player's enemy first; its tile burns, as a fire of the player;
  then each object within 1 tile (by y, then x) takes 40 damage: barrels explode, pillars and Frozen Walls lose HP. Each reaction ends before the next object.

**Cracked pillar** — blocks movement and sight, **40 HP**.
- Attacks and comets hurt it like a Frozen Wall (§5). A unit pushed against it doesn't.
- At 0 it falls away from what hit it (caster, barrel, center of the comet, other pillar), on the axis of §6. Center of the comet on the pillar: away from the player.
- It covers **2 tiles**, or fewer if a `#` or the edge stops it. **50 damage** to every unit on them, the player's enemy first, then to each object on them, the nearest first. Its tile is free afterwards.

**Cracked slab** — a floor tile. When a unit leaves it, in any way, it becomes a chasm until the end of the round; its fire goes out.
- A path can't come back on a slab it has left. Flying over it or being stopped on it does nothing.
- A shadow left on a fallen slab stays, but its tile isn't free: no Shadow Swap.

**All of them**
- Attacks that target the enemy's tile or a tile can target a barrel or a pillar: only their damage counts on it, then their effects on the ground and on the caster. Inferno and Shockwave hit those in their line, after the enemy. Abilities "within" a distance (§4) only see the enemy.
- The player can be hurt by what they start. As soon as a unit is eliminated, the rest of the reaction is cancelled.
- A comet hits the units first, then the objects in its tiles: its center, then by y, then x. A fire lit then covers 1 enemy turn only, since the fires of its owner count down just after (§1).
