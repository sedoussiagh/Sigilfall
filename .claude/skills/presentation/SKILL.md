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
- Tactical mode (`T`): a new kind of tile or obstacle needs its look in `ScenicMap` and in `TacticalMap`.
- Models come from `tools/blender/build.sh`: change the script, rebuild, look at the preview, then at the game.
- 3D: materials and simple meshes come from `Toon`, repeated things go in a `MultiMesh`. Effects of a spell: one entry in `SpellFx`.
- Every state has a shape or icon as well as a color (colorblind safe).
- UI text goes through `tr("UI_...")` from the start; languages are English and French.
- Build scenes in small `.tscn` files with scripts; create repeated things (tiles, buttons) in code.

Read only when needed: layout `docs/10-ui-ux.md` §2–5, `docs/05-art-style-guide.md` and `docs/06-asset-pipeline.md`.

## Pitfalls met
- A `Control` given a size before it enters the tree doesn't emit `resized`: set sizes again in `_ready`. A `SubViewport` drawn at another ratio than its picture is stretched.
- Set the size of a `Label` after adding it, or its smallest size is computed with the default font and grows.
- A hero takes several frames to build: build before the fight, then show and hide.
- Clicks in tests: use a separate `SubViewport`, the panel of GUT covers a corner of the window.

## Speed (target: 60 fps at 1080p on Intel UHD 620)
The sun doesn't move: what is far or flat is lit once (`Toon.far`, `Toon.light_far`), not per pixel. `SteadyFrames` shrinks the 3D picture when the chip is hot.
After adding a light, a shader or large surfaces: `tools/fps.sh HEAD` before committing (compare the GPU ms: the FPS move with the heat). After a change to what a refresh or an event does: `tools/hitch.sh`. Never make materials in `refresh()`: keep them.

## Check
`tools/shot.sh` takes a picture of the launch screen, the start of a match, or a spell aimed or cast, and prints script errors. Look at it once, cropped.
For what only shows in motion, run `"$GODOT" --path game` with a time limit. Say what you could not see yourself.
