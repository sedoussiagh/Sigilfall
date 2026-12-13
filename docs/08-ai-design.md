# 08 — AI Design

> **Doc version:** 0.9.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

## 1. Goals

- A bot that feels **fair and readable**, not omniscient.
- 3 difficulties for players, plus a **headless "max" bot** used for balance simulations.
- Uses **only** the public engine API ([07](07-technical-architecture.md) §4): same rules, no cheating.

## 2. Turn plan generation

A turn plan = a chain of moves and abilities, as long as there are steps and action points.
Full enumeration explodes, so generate candidates smartly (`game/ai/greedy_bot.gd` already does a simple version, without §3's look at the enemy's answer):

1. **Destinations:** all reachable tiles (`legal_moves`), ≤ ~60 on a 17×13 map with Move 4–5.
2. **Beam search:** from each kept state, try every ability on every legal target and the best destinations; keep the 8 best
   states; repeat up to 6 times. Aim `tile` abilities only near the enemy or its ways out.
3. Keeping 2 AP for the next turn has a value, higher when the ultimate is ready.
4. Keep the top **K = 40** plans by a fast heuristic, then evaluate them fully (§3–4).

Simple and good enough: "move → act" and "act → move" orders are both generated for melee/ranged.

## 3. Utility score

For each plan, apply it on a cloned state and score the result:

```
score =  w_damage   * damage_dealt
       + w_kill     * (enemy eliminated ? 1 : 0)
       + w_shard    * shard_value_collected
       + w_stack    * my_sigil_stacks_gained
       + w_saved_ap * ap_kept
       + w_position * position_value(my_tile)
       - w_threat   * enemy_best_damage_next_turn       # 1-ply lookahead
       - w_hp_risk  * (enemy can kill me next turn ? 1 : 0)
```

`position_value`: distance to the next shard spot / beam, cover (adjacent LoS blockers),
preferred range for the class (Pyra 3–5, Warden 2–3, melee 1), avoid chasm edges if the enemy can push.

**1-ply lookahead:** for the threat term, compute the enemy's best damage from their legal
plans (cheap version: enemy reachable tiles × their available damage abilities, within its action points).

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
Apprentice is GreedyBot (its own turn only); Duelist and Master are CarefulBot. Noise applies to what a plan gains
or loses; a mistake never replaces a kill. Code: `game/ai/bot_level.gd`. Chosen under PLAY on the launch screen.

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

**Luck:** the bot searches on a copy of the state with `rng.luck = AVERAGE`. It must never read the real draws, and it searches again when a draw makes its plan illegal.
