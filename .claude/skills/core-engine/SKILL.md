---
name: core-engine
description: Conventions and pitfalls for the Sigilfall rules engine. Use when writing or debugging code or tests in game/core or game/ai.
---

# Rules engine

Shape: command in → `validate` → `apply` mutates `MatchState` → returns `Array[GameEvent]`. Nothing waits or draws.

## Adding an ability effect
1. Ruling in `docs/15-rules-reference.md` (§5–9).
2. Data in `game/data/classes/*.json`: reuse an existing op with a parameter before creating one.
3. One resolver function per op in `core/abilities/`, dispatched by `op` name.
4. Unit test per op, plus a scenario test if it interacts with another rule.

## Godot pitfalls
- `JSON.parse_string` returns all numbers as `float`: convert to `int` in the loader, once.
- `Dictionary` and `Array` are references: `duplicate_state()` must copy each container explicitly. Test it.
- Integer division truncates. Compare percentages by multiplying: `hp * 100 <= max_hp * pct`.
- Ints are signed 64-bit and `>>` is arithmetic: mask to 32 bits in RNG and hash code.
- Don't name anything `seed`, `range`, `Engine`: they shadow built-ins.
- New `class_name` files are unknown to headless runs until Godot has imported the project (`--import`; `tools/test.sh` does it).
- Iterate tiles by y, then x. Never let dictionary order decide gameplay.

## Tests
- GUT, one file per rule area: `game/tests/unit/test_<area>.gd`.
- Build small states from ASCII maps with a shared helper, not full matches.
- Bug report from the user: read the file in `bug_reports/` (start, commands, expected), reproduce it with `Scenario.run`, then follow docs/07 §10.
- Assert state **and** event order. Use the values of doc 15 §12.
