# 07 — Technical Architecture

> **Doc version:** 0.9.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

This is the doc to read before writing code. Rules referenced here are defined in
[02](02-classes-and-combat.md) and [03](03-maps-and-shards.md); exact rulings are in
[15](15-rules-reference.md) and the task list in [16](16-m0-tasks.md).

## 1. Key principles

1. **The rules engine is pure** ([ADR-0004](decisions/ADR-0004-pure-rules-engine.md)): no nodes, no scenes, no rendering, no timers, no input. Plain GDScript `RefCounted` classes. *Data in → events out.*
2. **Deterministic:** same initial state + same seed + same commands → same result, on every machine. Enables replays, AI simulation, online validation and tests.
3. **Data-driven:** class stats and ability numbers live in data files, not in code. Balance changes = data changes.
4. **Presentation only listens:** the 3D (or 2D graybox) layer plays the events the engine emits. Swapping graybox → 3D must not touch the engine.
5. **One engine everywhere:** graybox, 3D game, AI, headless balance sims, server.

## 2. Tech stack

| Item | Choice |
|------|--------|
| Engine | Godot **4.7.x**, standard build |
| Language | **GDScript** with static typing everywhere (`var hp: int`) |
| Tests | **GUT** (Godot Unit Test) addon, in `game/addons/gut/` |
| CI | GitHub Actions, headless Godot: run tests + export check on every PR |
| Data | JSON in `game/data/` (diff-friendly), loaded into typed Resources at boot |
| Online (later) | See [09](09-networking.md) |

## 3. Project layout

```
game/
├── project.godot
├── addons/gut/
├── data/
│   ├── classes/{pyra,warden,shade,kael}.json
│   ├── shards.json
│   ├── rules.json               # global constants (action points, timers, max stacks…)
│   ├── maps/*.map.json
│   └── cosmetics/palettes.json
├── core/                        # ⚠️ PURE RULES ENGINE — no Node, no scene
│   ├── state/                   # MatchState, UnitState, BoardState, ShardState
│   ├── commands/                # MoveCommand, AbilityCommand, EndTurnCommand…
│   ├── events/                  # GameEvent subclasses (UnitMoved, DamageDealt…)
│   ├── rules/                   # Pathfinding, LineOfSight, DamageCalc, Targeting
│   ├── abilities/               # Effect primitives + ability resolver
│   ├── data/                    # Loaders: JSON → ClassDef, AbilityDef, MapDef
│   ├── rng.gd                   # Seeded deterministic RNG
│   └── engine.gd                # GameEngine: validate + apply commands
├── ai/                          # Bot (uses core only)
├── presentation/
│   ├── graybox/                 # M0: 2D top-down view
│   └── world3d/                 # M2+: 3D board, characters, VFX, camera
├── ui/                          # HUD, match screen, launch/ (first screen), creator
├── profile/                     # Character data, saves, settings
├── net/                         # MatchLink (two windows); online in M5+
├── autoload/                    # Few singletons: Data, Settings, SceneRouter, Audio
├── scenes/                      # main.tscn, match.tscn, menu.tscn…
└── tests/
    ├── unit/                    # core rules, one file per rule area
    └── scenarios/               # scripted matches (JSON) replayed and asserted
tools/                           # (repo root) balance sims, import scripts
```

**Dependency rule:** `core/` imports nothing outside `core/`. `ai/` imports only `core/`.
`presentation/` and `ui/` import `core/` read-only (state + events). Enforce in code review
(and later with a CI grep check).

## 4. Core model

### State
```gdscript
class_name MatchState extends RefCounted
var match_seed: int               # not "seed": it shadows a GDScript built-in
var rng: SigilRng
var board: BoardState            # tiles, walls, smoke, fire, comets (strikes), shards
var units: Array[UnitState]      # 2 units
var active_player: int           # 0 or 1
var round_index: int             # 1..3
var round_turn: int              # full exchanges in this round
var score: Array[int] = [0, 0]   # eliminations
var phase: Phase                 # SPAWN_PICK, TURN, MATCH_END, BOON_PICK
var boons: Array[Array]          # ids of the bonuses of each player; offers: the ones to choose from
var move_left: int               # steps left this turn
var ap: int                      # action points left this turn

class_name UnitState extends RefCounted
var player: int
var class_id: StringName
var pos: Vector2i
var hp: int
var max_hp: int
var move: int
var shield: int
var shield_expires_in: int       # enemy turns left
var saved_ap: int                # kept for the next turn
var sigil_stacks: int
var cooldowns: Dictionary        # ability_id -> int
var uses: Dictionary             # ability_id -> uses this turn
var boosts: Dictionary           # what the bonuses add, by effect: boost(&"crit")
var slow: int                    # also root, power, haste, energy, next_basic_bonus: 0 = none
```
State must be **cloneable** (`duplicate_state()`) cheaply: the AI clones it thousands of times.

### Commands (player intentions)
```gdscript
Command.move(player, path: Array[Vector2i])
Command.ability(player, ability_id: StringName, target: Vector2i)   # basic attack = ability "basic"
Command.end_turn(player)
Command.pick_spawn(player, tile: Vector2i)
Command.pick_boon(player, boon_id: StringName)
```
Commands are serializable to JSON (`to_dict()` / `from_dict()`) for replays and network.

### Engine API
```gdscript
class_name GameEngine extends RefCounted

func new_match(map: MapDef, class_ids: Array[StringName], match_seed: int) -> MatchState
func legal_moves(state: MatchState, player: int) -> Dictionary        # tile -> path
func legal_targets(state: MatchState, player: int, ability_id: StringName) -> Array[Vector2i]
func why_unusable(state: MatchState, player: int, ability_id: StringName) -> String   # "" = usable
func validate(state: MatchState, cmd: Command) -> String             # "" = legal, else the reason
func apply(state: MatchState, cmd: Command) -> Array[GameEvent]      # mutates state
func preview(state: MatchState, cmd: Command) -> Array[GameEvent]    # on a clone, for UI hover
```

### Events (what happened, in order)
`TurnStarted`, `TurnReady(ap, move)`, `SigilBurned`, `UnitMoved(path)`, `FireLit(tiles)`, `StrikeMarked`, `StrikeLanded`, `ShardCollected`,
`SigilStackGained`, `AbilityCast`, `DamageDealt(amount, absorbed, source)`, `ShieldGained`,
`ShieldBroken`, `ShieldExpired`, `UnitPushed(from, to, collided)`, `StatusApplied`,
`WallRaised`, `WallDamaged`, `WallMelted`, `SmokeCreated`, `ShardBeam`, `ShardSpawned`,
`UnitSpawned`, `Healed`, `TileEffectExpired`, `UnitEliminated`, `RoundStarted`, `RoundEnded(winner)`, `BoonPicked(boon)`, `LastBreath(amount)`, `MatchEnded(winner)`, `TurnEnded`.

The presentation layer has an **EventPlayer** that plays events one by one, awaiting each animation.
The engine never waits.

## 5. Turn state machine

```
ROUND_START ─► (spawn pick) ─► TURN(p) ─► TURN(other) ─► … ─► ROUND_END ─► (bonus pick) ─► ROUND_START | MATCH_END
```

The exact order of start-of-turn and end-of-turn steps is in [15](15-rules-reference.md) §1.

During the turn, in any order: `Move` (split allowed) and abilities, as long as there are steps and action points.
Turn ends on `EndTurnCommand` or timer (handled outside the engine, which then sends `EndTurnCommand`).

## 6. Abilities as data

Each ability is a list of **effect primitives** executed in order. New abilities = new data,
rarely new code.

```json
{ "id": "shield_bash", "kind": "spell", "cost": 3, "cooldown": 1, "crit": 10,
  "targeting": { "type": "unit", "range": [1, 1], "los": true },
  "effects": [ { "op": "damage", "amount": [26, 34] }, { "op": "push", "tiles": 2, "collision_damage": 30 } ] }
```

The four real class files already exist in `game/data/classes/`. They define the schema.
`styles` names the two styles; `second_style` holds the spells of the second one, each with the spell it `replaces`.
`GameData.heroes` has the 8 results by key: `pyra` (first style), `pyra:explosive`. Matches, replays and messages between two windows use this key; `class_id` stays for models and texts.

**Effect primitives for launch** (each one unit-tested):
`damage`, `damage_line`, `shield`, `heal`, `push`, `pull`, `dash_to_target`, `apply_status` (slow, root, power, haste, energy, chill),
`ignite`, `mark_strike`, `teleport`, `swap_shadow`, `slide`, `raise_wall`, `shatter_wall`, `create_smoke`,
`jump`, `damage_around`, `set_trap`, `clear_shadow`, `self_status`, `gain_move`.
`AbilityResolver.SUPPORTED_OPS` says what is coded: a class with another op can't be picked in the menu.
Conditional bonuses are parameters of the op (`collision_damage`, `bonus_on_fire`, `execute_amount`…), not separate ops.

**Targeting types:** `unit` (with `line`: same row or column only), `self`, `tile`, `line_tile`, `direction`, `enemy_within`,
`free_tile`, `tile_pair` (the second tile travels in `Command.second`), `own_wall`, `own_shadow`.

`cost` is in action points, `crit` in percent. The `amount` of an op that deals damage is `[lowest, highest]`. Optional: `cooldown`, `start_cooldown` (at the start of a round), `per_turn` (max uses per turn).
`kind`: `spell` or `ultimate`, for display only: both follow the same rules.

Global numbers live in `game/data/rules.json` (already written).

> ⚠️ Godot's JSON parser returns every number as `float`. The loader must convert to `int` at load time.

## 7. Determinism rules

- **One RNG**, `SigilRng` (xorshift32, exact code and test values in [15](15-rules-reference.md) §11), seeded per match. Never use `randi()`/`randf()` in `core/`.
- **Previews and searches never use the real draws:** `preview(state, cmd, luck)`, or `rng.luck` on a copy of the state (`LOW`, `AVERAGE`, `HIGH`, `CRITICAL`).
- No floats in rules logic (ints only). No dictionary iteration order dependence for gameplay (sort keys).
- No time, no frame count, no `OS` calls in `core/`.
- **Replay file** = map id + data version + seed + class ids + command list. Test: replaying any recorded match produces identical events (hash compare).

## 8. Presentation layer

- `MatchController` (Node): owns `GameEngine` + `MatchState`, receives input from UI, calls `validate`/`apply`, forwards events to `EventPlayer`.
- `EventPlayer`: queue; for each event updates the board's copy of the state, calls `BoardDisplay`, and `await`s the animation. The animation speed setting scales durations.
- `BoardDisplay`: what every view must do (show a state, highlights, tile ↔ pixel, cast, hit, move). `MatchScreen` and `EventPlayer` know only this class; `V` changes the view during a match.
- **Graybox view (M0):** `BoardView`, simple volumes drawn in 2D, isometric or from above. `BoardProjection` converts tiles to pixels for both. Must exist forever as a debug view.
- **3D view (M2+, default):** `BoardWorld` renders in a `SubViewport` behind the HUD, with bars and texts drawn in 2D on top. `WorldMap` (board and light; `ScenicMap` or, in tactical mode, `TacticalMap`), `PropKit` (meshes from Blender), `WorldCamera`, `TileEffects` (fire, comets), `TileMarks` (highlights), `CharacterAssembler` (parts and sockets on the shared skeleton), `HeroModel` (clips, facing, flash, fade), `Toon` (materials and simple meshes). Repeated meshes use `MultiMesh`. `GameSettings` keeps every choice of the player, quality level included (shadows, smoothing, 3D resolution). Still to come: `VfxDirector` scenes per ability id (`vfx/<ability_id>.tscn`, M2-06).
- `MatchOptions` says who plays: the heroes, the names, the opponent (computer or friend) and the only player this window obeys. The computer searches in a worker thread.
- `LaunchScreen`: hero choice, name, settings. `HeroStage` renders the hero in its own `SubViewport`.
- `MatchLink`: TCP connection with a friend's window ([09](09-networking.md) §9). `main.gd` owns it, rematches included.
- Input: hover tile → `preview()` → show damage numbers and affected tiles before confirming.

## 9. Autoloads (keep them few)

| Autoload | Role |
|----------|------|
| `Data` | Loads and validates all JSON at boot, exposes typed defs |
| `Settings` | User settings (audio, fast anims, language) |
| `SceneRouter` | Scene transitions |
| `Audio` | Plays sounds by id, manages buses |

Gameplay state is **never** in an autoload.

## 10. Testing strategy

- **Unit tests** for every rule area: pathfinding, LoS (with ASCII-map fixtures), damage calc, shields expiry, cooldowns, action points, fire, each effect primitive, shard spawn timeline.
- **Scenario tests:** `tests/scenarios/*.json` = start state + commands + expected state (`core/scenario.gd`). Every file there is replayed by the tests. Write one for every bug found.
- **Bug reports:** in a match, `F3` opens the debug panel, which saves the situation to `bug_reports/` (not in Git) and loads it back. To turn one into a test: fix the bug, correct `expected` in the file, move it to `tests/scenarios/`.
- **Property test (cheap):** AI vs AI for 200 seeded matches — no crash, every match ends, no illegal command accepted.
- **Balance sim:** `tools/balance/run.sh`, headless `GreedyBot` matches on the real engine. The M1 bot will replace `GreedyBot`.
- CI must be green before merge.

Run tests headless with `tools/test.sh [filter]`: it imports the project, runs GUT and prints only failures and the summary.

## 11. Code conventions

- Follow the official **GDScript style guide**: `snake_case` functions/vars, `PascalCase` classes, `CONSTANT_CASE`.
- Static typing everywhere; warnings for untyped declarations enabled in project settings.
- One class per file, `class_name` for every core class.
- Signals only in presentation/UI; `core/` returns events instead.
- No magic numbers in code: read from data/rules.

## 12. Git workflow

- `main` is always playable. Feature branches: `feat/<topic>`, `fix/<topic>`, `docs/<topic>`.
- **Conventional Commits:** `feat(core): add push effect`, `fix(los): corner case`, `test(shards): spawn timeline`.
- Small PRs (< 400 lines when possible), one reviewer (or self-review checklist if solo).
- Tags: `vX.Y.Z` for game builds, `docs-vX.Y.Z` for docs.
- Binary assets via Git LFS (`.gitattributes` at repo root).

## 13. Performance targets

| Item | Target |
|------|--------|
| `apply()` one command | < 1 ms |
| `duplicate_state()` | < 0.1 ms |
| AI turn (normal) | < 300 ms on desktop |
| 3D match | 60 fps at 1080p on GTX 1060 class GPU |
