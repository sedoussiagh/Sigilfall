# 16 — M0 Tasks

> **Doc version:** 0.5.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

The M0 backlog. One task = one session = one commit. Do them in order.
Finished tasks describe what was built then; docs 02 and 15 say what the rules are now.
**Read** lists everything needed; don't load other docs. Check the box in the commit that finishes the task.
`[15 §3]` means section 3 of [15](15-rules-reference.md).

Progress is tracked on the [project board](https://github.com/users/sedoussiagh/projects/5). Issue numbers match: M0-05 is issue #5,
and its commit says `Closes #5`. This file stays the reference for what a task means.

**Done means:** acceptance tests written and green with `tools/test.sh`, no untyped declaration, `core/` uses no Node.

## Foundation

- [x] **M0-01 Project.** Godot project in `game/`, folders from 07 §3, GUT addon, one passing test, untyped-declaration warning on, GitHub Actions running the tests.
  - Read: 07 §2–3, §10–11
  - Accept: `tools/test.sh` prints a pass; CI is green.
- [x] **M0-02 Data loading.** `core/data/`: `ClassDef`, `AbilityDef`, `MapDef`, `RulesDef`, `ShardDef` + loaders. `Data` autoload.
  - Read: 07 §6, 03 §7, files in `game/data/`
  - Accept: all files load; every number is `int`; a map with an even size, a second `C`, broken symmetry, a wrong spawn distance or an unreachable tile is rejected with a clear message.
- [x] **M0-03 RNG and state.** `SigilRng`, `MatchState`, `UnitState`, `BoardState`, `duplicate_state()`, `to_dict()`, state hash.
  - Read: 07 §4, [15 §11]
  - Accept: seed values of [15 §11]; changing a clone never changes the original; equal states have equal hashes.

## Rules engine

- [x] **M0-04 Pathfinding.** BFS reachable tiles with paths.
  - Read: [15 §2], [15 §12]
  - Accept: values of [15 §12]; walls, chasms and the enemy block.
- [x] **M0-05 Line of sight.**
  - Read: [15 §3], [15 §12]
  - Accept: all values of [15 §12]; symmetric for all pairs of tiles of the map.
- [x] **M0-06 Commands and turns.** `GameEngine.new_match`, `validate`, `apply` for Move, PickSpawn, EndTurn; turn order; cooldowns; ult charge.
  - Read: 07 §4–5, [15 §1–2], [15 §13]
  - Accept: one test per numbered step of [15 §1]; illegal commands are refused and change nothing.
- [x] **M0-07 Damage and shields.** Ability resolver, targeting `unit` and `self`, ops `damage`, `shield`, `next_basic_bonus`, `heal`, `ult_charge`; both basics, Fireball, Ember Shield, Iron Skin.
  - Read: 07 §6, [15 §4–5], [15 §8]
  - Accept: damage order of [15 §5]; a shield covers exactly 2 enemy turns; Ember reflects only at distance 1.
- [x] **M0-08 Push and statuses.** Ops `push`, `apply_status`; Shield Bash.
  - Read: [15 §6–7]
  - Accept: wall, edge and chasm cases; slow lasts one turn; root blocks walking.
- [x] **M0-09 Swifts and ultimates.** Ops `dash_to_target`, `damage_line`; targeting `line_tile`, `direction`, `enemy_within`; Flame Dash, Bull Rush, Inferno, Earthbreaker.
  - Read: [15 §4], [15 §9]
  - Accept: one test per ruling of [15 §9] that concerns Pyra or Kael; one Swift per turn.
- [x] **M0-10 Shards.** Beam, landing, weighted types, Greater, collection, stacks.
  - Read: [15 §10–11]
  - Accept: timeline over 12 round-turns with a fixed seed; walking over a shard does nothing; max 2 shards; max 3 stacks.
- [x] **M0-11 Rounds and Sigil Burn.** Elimination, reset, loser bonus, match end, burn.
  - Read: [15 §1], [15 §13]
  - Accept: two units that only pass always finish the round; match ends at 2 eliminations.
- [x] **M0-12 Replay and fuzz.** Record commands, replay, `legal_targets`, `preview`, random-move bot.
  - Read: 07 §4, §7, §10
  - Accept: 200 seeded random matches finish without error, and their replays give the same hash.

## Graybox

- [x] **M0-13 Board view.** `MatchController`, 2D board, units as circles with HP, `EventPlayer` with simple tweens.
  - Read: 07 §8
  - Accept: a replay plays from start to end on screen.
- [x] **M0-14 Input.** Click to move with path preview and undo, ability buttons, target highlight, exact damage preview, spawn pick.
  - Read: 10 §4–5
  - Accept: a full hot-seat match can be played with the mouse.
- [x] **M0-15 HUD.** HP, shield, stacks, cooldowns, ult, timer and reserve, score, next shard, burn warning, event log, pass-device screen.
  - Read: 10 §3
  - Accept: every value changes live; a timeout ends the turn.
- [x] **M0-18 Isometric view.** Graybox board drawn in isometric with simple volumes, top view kept on a key. (Issue #26, added after the first playable build.)
  - Read: 05 §3, 07 §8
  - Accept: every tile can be clicked in both views; a full match can be played in isometric.
- [x] **M0-16 Debug panel.** LoS overlay, state dump, seed display, load scenario.
  - Read: 07 §8, §10
  - Accept: a bug can be reproduced from a saved scenario file.

## Gate

- [ ] **M0-17 Playtest.** Two parts:
  - [x] Before the matches: action points ([ADR-0016](decisions/ADR-0016-action-points.md)), richer kits for Pyra and Kael ([02](02-classes-and-combat.md)), no undo, no click between turns, bot check.
  - [ ] 10 matches between humans, results in [playtests/M0.md](playtests/M0.md). See [13](13-roadmap.md).
