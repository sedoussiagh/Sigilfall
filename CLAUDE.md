# Sigilfall

1v1 turn-based tactical duel on a grid. Godot 4.7, statically typed GDScript. 6 heroes (2 styles each, Nyra 1 for now), 3 maps, 3D, online play: all playable.
Now: testers try the published build (`docs/playtests/M2.md`). Gameplay and feel come first; bot and sound later.

## Where things are
- `docs/18-backlog.md`: open tasks, same text as the board cards; the "Ready" column is what to build next. Finished ones: docs 16 and 17
- `docs/15-rules-reference.md`: exact rulings and test values (wins over other docs on behavior)
- `docs/07-technical-architecture.md`: engine API, folders, conventions
- `game/data/`: all gameplay numbers
- `game/core/`: pure rules engine; imports nothing outside `core/`, no Node, float, time or `randi()`
- `game/ai/` bots, `game/presentation/` events to views, `game/ui/` screens, `game/net/` friend matches

## Commands
Run from Git Bash. `GODOT` = the Godot console executable. No Python here: script edits with Node (`tools/edit.mjs`).
- Tests: `tools/test.sh [filter]` (full: 3 minutes, so run it once, at the end)
- Picture: `tools/shot.sh <name> launch|match [options]`, then read the file it prints. `head -12` of the script lists the options
- In motion: `tools/movie.sh <name> match [same options]` records 20 fps frames in `game/build/movies/<name>/`; frame sizes jump at an impact
- Speed: `tools/fps.sh [commit to compare with]` (FPS and GPU ms), `tools/hitch.sh` (late frames while a match plays). Online match: `tools/online.sh`
- Balance: `tools/balance/run.sh` (quick), `tools/balance/styles.sh` (8 heroes, in the background): see the `balance` skill
- Board: `node tools/backlog.mjs --next`, `tools/board.sh "In progress" 35`
- Play: `play.cmd` (or `"$GODOT" --path game`)

## Rules
- Never invent a rule. If doc 15 doesn't cover a case, ask, or add a ruling there in the same commit.
- New gameplay is shown to the user as a short table and approved before it is coded.
- Gameplay numbers stay in `game/data/`; keep docs 02/03 in sync in the same commit.
- Class numbers are placeholders: don't retune them unless asked.
- `docs/archive/` is frozen and ADRs are append-only.
- Conventional Commits. `main` always passes the tests. Push only when the user asks.
- Never stop a Godot window you didn't open: the user may be playing.

## Saving tokens
- One subject per session. When a new subject comes after a finished one, say in one line that a new session would be cheaper, then do the work.
- Before ending, leave what the next session needs in the repo (backlog card, doc, CHANGELOG), not in the conversation.
- Grep the name, then read that range. No whole docs or scripts, no re-reading of what is in context, no pasted files in replies.
- Filter outputs (`grep`, `head`, `cut -c1-200`). Long results go to a file, then read the lines that matter.
- One picture per check, cropped to what changed; a sheet of several pictures only for the last look.
- Group edits and their check in one command. Run long jobs in the background and don't poll.
- A script needed twice goes in `tools/`, not in the scratchpad.
