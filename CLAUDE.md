# Sigilfall

1v1 turn-based tactical duel on a grid. Godot 4.7, statically typed GDScript. Phase: M2 started early (ADR-0014), 3D with placeholder shapes; the M0 playtest is still to do.

## Where things are
- `docs/16-m0-tasks.md`: backlog; each task lists what to read (M0-05 = GitHub issue #5). M2: `docs/17-m2-tasks.md`
- `docs/15-rules-reference.md`: exact rulings and test values (wins over other docs on behavior)
- `docs/07-technical-architecture.md`: engine API, folders, conventions
- `game/data/`: all gameplay numbers
- `game/core/`: pure rules engine; imports nothing outside `core/`, no Node, float, time or `randi()`

## Commands
- Tests: `tools/test.sh [filter]` (needs `GODOT` = path to the Godot console executable)
- Balance: `tools/balance/run.sh [matches]` (bots, real engine; 40 matches = about 4 minutes)
- Play: `play.cmd` (or `"$GODOT" --path game`)

## Rules
- Never invent a rule. If doc 15 doesn't cover a case, ask, or add a ruling there in the same commit.
- Gameplay numbers stay in `game/data/`; keep docs 02/03 in sync in the same commit.
- Class numbers are placeholders: don't retune them unless asked.
- `docs/archive/` is frozen and ADRs are append-only.
- Conventional Commits. `main` always passes the tests. Push only when the user asks.

## Saving tokens
- Read only the sections a task names (grep the heading, then read that range).
- One task per session. Don't re-read files already in context, don't paste whole files in replies.
