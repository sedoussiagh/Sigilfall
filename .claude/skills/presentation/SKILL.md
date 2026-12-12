---
name: presentation
description: Conventions for Sigilfall views, HUD and input. Use when working in game/presentation, game/ui or game/scenes.
---

# Presentation

- Flow: UI builds a command → `MatchController` validates and applies → events go to `EventPlayer` → views animate.
- Views read state and events. They never change state or compute a rule: for damage numbers call `preview()`.
- Block input while `EventPlayer` is playing. The animation speed (`GameSettings`) scales durations in one place. A window obeys only `options.local_player`.
- Steps are final (no undo), and nothing between turns needs a click: use a short message that fades.
- Three views, changed with `V`: `BoardWorld` (3D, default), `BoardView` isometric and from above (graybox, for debugging). Screens talk only to `BoardDisplay`. A new highlight or event must show in all of them.
- Tactical mode (`T`): a new kind of tile or obstacle needs its look in `TempleMap` and in `TacticalMap`.
- Models come from `tools/blender/build.sh`: change the script, rebuild, look at the preview, then at the game.
- 3D: materials and simple meshes come from `Toon`, repeated things go in a `MultiMesh`. Class-specific models and effects wait for the M0 playtest (ADR-0014).
- Every state has a shape or icon as well as a color (colorblind safe).
- UI text goes through `tr("UI_...")` from the start; languages are English and French.
- Build scenes in small `.tscn` files with scripts; create repeated things (tiles, buttons) in code.

Read only when needed: layout `docs/10-ui-ux.md` §3–5; from M2, `docs/05-art-style-guide.md` and `docs/06-asset-pipeline.md`.

Check the result with the `godot` MCP server: `run_project`, wait about 15 seconds (the first start is slow), `get_debug_output`,
then always `stop_project`. If it is not connected, run
`"$GODOT" --path game` from Bash with a time limit. Fix every error in the output, and say what you could not see yourself.
