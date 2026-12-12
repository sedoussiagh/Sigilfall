# 08 — AI Design

> **Doc version:** 0.4.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

## 1. Goals

- A bot that feels **fair and readable**, not omniscient.
- 3 difficulties for players, plus a **headless "max" bot** used for balance simulations.
- Uses **only** the public engine API ([07](07-technical-architecture.md) §4): same rules, no cheating.

## 2. Turn plan generation

A turn plan = `[optional move part 1] + [optional Swift] + [optional move part 2] + [action or none]`.
Full enumeration explodes, so generate candidates smartly:

1. **Destinations:** all reachable tiles (`legal_moves`), ≤ ~60 on a 17×13 map with Move 4–5.
2. For each destination, try: each available action on each legal target, or no action.
3. **Swift** variants: for each class, a small set of patterns:
   - Pyra: dash away after acting / dash in then shoot.
   - Warden: Glide then move (extended range).
   - Shade: Step → Backstab / Step away after attacking.
   - Kael: Rush → Bash / Rush toward shard.
4. Keep the top **K = 40** plans by a fast heuristic, then evaluate them fully (§3–4).

Simple and good enough: "move → act" and "act → move" orders are both generated for melee/ranged.

## 3. Utility score

For each plan, apply it on a cloned state and score the result:

```
score =  w_damage   * damage_dealt
       + w_kill     * (enemy eliminated ? 1 : 0)
       + w_shard    * shard_value_collected
       + w_stack    * my_sigil_stacks_gained
       + w_ult      * (ult_ready_next_turn ? 1 : 0)
       + w_position * position_value(my_tile)
       - w_threat   * enemy_best_damage_next_turn       # 1-ply lookahead
       - w_hp_risk  * (enemy can kill me next turn ? 1 : 0)
```

`position_value`: distance to the next shard spot / beam, cover (adjacent LoS blockers),
preferred range for the class (Pyra 3–5, Warden 2–3, melee 1), avoid chasm edges if the enemy can push.

**1-ply lookahead:** for the threat term, compute the enemy's best damage from their legal
plans (cheap version: enemy reachable tiles × their available damage abilities, no Swift chains).

## 4. Personalities (weights)

| Weight | Aggressive | Shard-hunter | Cautious |
|--------|-----------|--------------|----------|
| w_damage | 1.5 | 1.0 | 1.0 |
| w_kill | 100 | 100 | 100 |
| w_shard | 2 | 5 | 3 |
| w_stack | 3 | 6 | 3 |
| w_threat | 0.5 | 0.8 | 1.5 |
| w_hp_risk | 20 | 30 | 60 |

Personality is picked randomly per match (or set in custom games). Weights live in `game/data/ai/personalities.json`, stored ×10 as integers.

## 5. Difficulty

| Level | Lookahead | Noise on scores | Mistakes |
|-------|-----------|-----------------|----------|
| Apprentice | off | ±30% | 15% chance to take the 2nd–4th best plan |
| Duelist | on | ±10% | 5% |
| Master | on | 0 | 0 |
| Sim (headless) | on, deeper threat calc | 0 | 0, deterministic |

Apprentice never uses its ultimate on turns where it would overkill by more than 5.

## 6. Pathfinding

- **A\*** with Manhattan heuristic on the 4-dir grid. Units, walls, obstacles, chasms block.
- For reachable tiles use **BFS** limited to `move_left` (cheaper than many A\* calls).
- Cache per turn; invalidate when the board changes (wall raised/melted).

## 7. Timing & presentation

- Think time: compute instantly, then **wait 0.6–1.2 s** before acting (feels human).
- Show a short "thinking" indicator; never exceed 2 s total.
- The bot uses the same EventPlayer as humans: same animations.

## 8. Uses beyond the bot

- **Balance simulation (M1):** Sim bot vs Sim bot, 500 matches per matchup per map → win-rate matrix CSV.
- **Map validation:** P1 vs P2 fairness per map ([03](03-maps-and-shards.md) §5).
- **Fuzz testing:** random-legal-move bots to find crashes and soft-locks.

## 9. Tests

- Bot always returns a legal plan (property test, 1,000 random states).
- Bot takes a guaranteed kill when available.
- Bot ends its turn on a reachable shard when nothing better is available.
- Turn computation < 300 ms (Duelist) on the reference machine.
