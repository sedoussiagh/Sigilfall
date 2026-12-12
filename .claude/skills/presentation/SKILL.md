---
name: presentation
description: Conventions for Sigilfall views, HUD and input. Use when working in game/presentation, game/ui or game/scenes.
---

# Presentation

- Flow: UI builds a command → `MatchController` validates and applies → events go to `EventPlayer` → views animate.
- Views read state and events. They never change state or compute a rule: for damage numbers call `preview()`.
- Block input while `EventPlayer` is playing. "Fast animations" scales durations in one place.
- Undo: keep a `duplicate_state()` taken before the first uncommitted move.
- M0 is 2D: colored squares, circles, labels. No art, shader or 3D before the M0 gate passes.
- Every state has a shape or icon as well as a color (colorblind safe).
- UI text goes through `tr("UI_...")` from the start; languages are English and French.
- Build scenes in small `.tscn` files with scripts; create repeated things (tiles, buttons) in code.

Read only when needed: layout `docs/10-ui-ux.md` §3–5; from M2, `docs/05-art-style-guide.md` and `docs/06-asset-pipeline.md`.

Check the result: run the scene, look for errors in the output, and say what you could not see yourself.
