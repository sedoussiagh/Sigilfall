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
1. Install Godot 4.7 and set the `GODOT` user variable to its console executable.
2. Install Node.js LTS: the `godot` MCP server in `../.mcp.json` needs it.
3. Restart Claude Code and approve the `godot` server when asked.

The MCP server runs the game and reads its errors. Tests don't use it: `tools/test.sh` is shorter and cheaper.

## Blender (from milestone M2)
The `blender` server in `../.mcp.json` lets Claude build and export models in an open Blender.
- Needs [uv](https://docs.astral.sh/uv/) and the "MCP for Blender" add-on, with its server started in Blender.
- Server and add-on versions go together: 2.3.1 is pinned. Update both at the same time.
- Telemetry is off and safe mode is on (scripts are checked before they run).
- Save your `.blend` first: scripts change the open scene. Keep the add-on on `localhost`, it has no password.
- Ask for it in the main conversation: `sigilfall-dev` has no Blender tools, which keeps coding sessions cheap.

## Project board
[SIGILFALL board](https://github.com/users/sedoussiagh/projects/5): one issue per M0 task, one per later milestone.
- Each task commit closes its issue once pushed; the card then moves to Done by itself.
- When a milestone starts, write its tasks in the docs. `tools/github_tasks.sh` reads only docs 13 and 16 for now.
- The script previews by default; `--apply` creates what is missing. It needs the GitHub CLI signed in with the `project` scope.
- If `gh` says you are not signed in inside the Claude app, set `GH_CONFIG_DIR` to a folder outside `AppData`.

## Keeping it cheap
- **One task per session**, then `/clear`. Long conversations cost more at every message.
- The agent uses **Sonnet**. Change `model:` to `opus` only for a task that failed twice or a design decision.
- Tasks name the sections to read, and `tools/test.sh` prints only failures.
- Keep `CLAUDE.md` under about 50 lines: it is paid for in every session.
- Give precise requests with a task id or a file, rather than "improve the game".
- Review each commit before the next task: a mistake found early is cheap to fix.
