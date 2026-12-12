# AI developer agent

A Claude Code setup that builds Sigilfall task by task. Open Claude Code in the repository root.

| You want | Type |
|----------|------|
| Build the next task | `/next-task` |
| Build a given task | `/next-task M0-05` |
| Anything else on the game | "Use sigilfall-dev to …" |
| Check or tune class strength | `/balance` |
| Publish a version | `/release` |

## Files
- `../CLAUDE.md`: short context loaded in every session
- `agents/sigilfall-dev.md`: the senior developer agent
- `skills/`: knowledge loaded only when needed

## Before the first task
Install Godot 4.7, then set `GODOT` to its console executable (`Godot_v4.7-stable_win64_console.exe` or similar).

## Keeping it cheap
- **One task per session**, then `/clear`. Long conversations cost more at every message.
- The agent uses **Sonnet**. Change `model:` to `opus` only for a task that failed twice or a design decision.
- Tasks name the sections to read, and `tools/test.sh` prints only failures.
- Keep `CLAUDE.md` under about 50 lines: it is paid for in every session.
- Give precise requests with a task id or a file, rather than "improve the game".
- Review each commit before the next task: a mistake found early is cheap to fix.
