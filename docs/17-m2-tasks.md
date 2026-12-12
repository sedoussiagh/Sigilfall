# 17 — M2 Tasks

> **Doc version:** 0.4.0 · **Status:** Draft · **Last updated:** 2026-12-12

The finished M2 tasks (3D vertical slice). Same working rules as [16](16-m0-tasks.md).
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

- [x] **M2-05 Final models**, with Warden (M3-01) and Shade (M3-02). Body, outfits, weapons, one idle per class.
  - Result: 9.5k to 12.6k triangles per hero. Intel UHD 620 at 1920×1080, medium quality: 66 to 75 fps.
  - Done before the M0 playtest ([ADR-0020](decisions/ADR-0020-final-heroes-early.md)).
- [x] **M2-16 Light, camera and horizon.** Low warm sun, mist and far rocks, camera framing the duel.
  - Result: Intel UHD 620 at 1920×1080, medium quality: 60 to 70 fps.
- [x] **M2-17 Spell effects and ultimates.** One shader for all the effects, four staged ultimates with their own clips.
  - Result: 52 fps on average during Inferno, 59 to 63 during the three others.
- [x] **M2-18 Entrance and victory.** Two new clips, names of the heroes over the picture, last screen with five figures per player.
- [x] **M2-20 Smooth on a small graphics chip.**
  - Where the time went (Intel UHD 620, 1920×1080, medium, 11.3 ms for the 3D picture): floor 3.0, shadows 2.9, smoothing 2.7, water 2.2, far rocks 1.0.
  - Water and far rocks no longer ask the engine for light: the sun doesn't move, so it is computed once. Shadow map no further than the board, so 1536 is as fine as 2048 was.
  - `SteadyFrames`: if frames come late because of the graphics chip (heat), the 3D picture gets smaller by steps, down to 70 %, and grows back later.
  - Heroes seen later (landing place, shadow of Shade) are built before the fight. Small portraits are drawn one frame out of two.
  - Result, same machine, same minute, before / after: 74 / 81, 71 / 77, 71 / 77 fps on the three maps, 66 / 72 on the launch screen. 3D picture: 9.2 ms. With two heroes fighting for 45 s: 60 fps, 1 or 2 late frames.
  - Measure before and after **in the same minute**: this machine drops to 40 fps when it is hot, whatever the version.

The remaining tasks (M2-06 to M2-08) are in [18](18-backlog.md).

The M2 gate also needs the AI opponent, which is part of M1 ([08](08-ai-design.md)).
