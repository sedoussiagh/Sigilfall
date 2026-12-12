# 17 — M2 Tasks

> **Doc version:** 0.4.0 · **Status:** Draft · **Last updated:** 2026-12-12

The M2 backlog (3D vertical slice). Same working rules as [16](16-m0-tasks.md).
Order: first what survives a rule change, last what doesn't ([ADR-0014](decisions/ADR-0014-start-m2-early.md)).

- [x] **M2-01 Playable 3D view.** Board, light, toon shader, camera with 4 angles and 3 zoom levels, highlights, shards, placeholder heroes made of primitives. The graybox views stay on a key.
  - Read: 05 §2–6, 07 §8, 10 §4–5
  - Accept: a full match can be played in 3D; every tile can be clicked from the 4 angles.
- [x] **M2-02 Performance.** Measure on integrated graphics, choose the renderer, add quality settings.
  - Result on Intel UHD 620, Mobile renderer ([ADR-0015](decisions/ADR-0015-mobile-renderer.md)): 1920×1080 = 135 / **67** / 36 fps in low / medium / high quality, 1280×720 = 305 / 147 / 60. It was 26 fps at 1080p. Shadows cost the most, then smoothing. Measure again after each art task.
  - Read: 05 §6, 07 §13
  - Accept: the targets of 05 §6 are met, or the missing part is written down.
- [x] **M2-03 Sunken Temple.** Props made in Blender: pillars, blocks, floor tiles, grass, borders. Tactical mode (`T`): the board without decoration, as in Dofus.
  - Read: 05 §4 and §6, 06 §1–3 and §6–9
  - Result: 23 pieces, ≤ 1.6k triangles each, 89 fps at 1080p in medium quality (tactical mode 120).
  - Accept: no primitive left on the map; triangle budgets respected.
- [x] **M2-04 Humanoid rig and animations.** Shared rig, placeholder body, walk, idle, cast, hit, death; `CharacterAssembler`.
  - Read: 06 §3–5 and §7–8
  - Result: 10 clips, ≤ 6k triangles per hero. Full scene on Intel UHD 620 at 1920×1080: 87 / 85 / 48 fps in low / medium / high quality, tactical mode 116.
  - Accept: Pyra and Kael use the same rig and animation set.

After the M0 playtest (they depend on the final abilities):

- [ ] **M2-05 Pyra and Kael models.** Final silhouettes and outfits.
  - Read: 05 §4 and §6, 06
  - Accept: each class is recognized in under 1 second from the default camera.
- [ ] **M2-06 Ability effects.** One effect per ability of Pyra and Kael (fire, comet and chain already have simple ones), hit-stop, camera shake, reduce-motion setting.
  - Read: 05 §7, 10 (accessibility)
  - Accept: durations of 05 §7 respected; every effect can be shortened with fast animations.
- [ ] **M2-07 Placeholder audio.** One sound per event type.
  - Read: 11
  - Accept: no silent action in a match.

The M2 gate also needs the AI opponent, which is part of M1 ([08](08-ai-design.md)).
