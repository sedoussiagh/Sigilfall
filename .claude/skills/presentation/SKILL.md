---
name: presentation
description: Conventions for Sigilfall views, HUD and input. Use when working in game/presentation, game/ui or game/scenes.
---

# Presentation

- Flow: UI builds a command → `MatchController` validates and applies → events go to `EventPlayer` → views animate.
- Views read state and events. They never change state or compute a rule: for damage numbers call `preview()`.
- Block input while `EventPlayer` is playing. "Fast animations" scales durations in one place.
- Undo: keep a `duplicate_state()` taken before the first uncommitted move.
- M0 is drawn in 2D: isometric board (`V` = from above), simple volumes, labels. Convert tiles and pixels only through `BoardProjection`, and test changes in both views. No art, shader or 3D before the M0 gate passes.
- Every state has a shape or icon as well as a color (colorblind safe).
- UI text goes through `tr("UI_...")` from the start; languages are English and French.
- Build scenes in small `.tscn` files with scripts; create repeated things (tiles, buttons) in code.

Read only when needed: layout `docs/10-ui-ux.md` §3–5; from M2, `docs/05-art-style-guide.md` and `docs/06-asset-pipeline.md`.

Check the result with the `godot` MCP server: `run_project`, wait about 15 seconds (the first start is slow), `get_debug_output`,
then always `stop_project`. If it is not connected, run
`"$GODOT" --path game` from Bash with a time limit. Fix every error in the output, and say what you could not see yourself.
