# 06 — Blender → Godot Asset Pipeline

> **Doc version:** 0.3.0 · **Status:** Draft · **Last updated:** 2026-12-12

Tools: **Blender 5.3 / 5.2 LTS** → **glTF 2.0 (.glb)** → **Godot 4.7**. Pin versions per milestone.

## 1. Folder layout

```
art/                         # Blender sources (Git LFS)
├── characters/
│   ├── base/body_a.blend, body_b.blend, rig_humanoid.blend
│   ├── hair/hair_short_01.blend …
│   ├── outfits/outfit_tunic.blend …
│   └── accessories/acc_hood_01.blend …
├── props/<theme>/prop_rock_01.blend …
├── maps/<map_id>/           # optional hero pieces
└── vfx/                     # meshes for VFX (rings, shards)

game/assets/                 # exported, imported by Godot (Git LFS for .glb/.png)
├── characters/{base,hair,outfits,accessories}/*.glb
├── animations/*.glb         # animation library
├── props/<theme>/*.glb
├── textures/
└── shaders/
```

Models are built by scripts in `tools/blender/` (`build.sh <temple|frost|ash|living|heroes> [preview.png]`), so a change is a change of code and the result can be
rebuilt. `kit.py` has the simple solids, `terrain.py` the shapes every map needs. A `.blend` edited by hand replaces its script: delete the script then.
Small props of one map share one file (`props_temple.glb`, `props_frost.glb`, `props_ash.glb`), loaded by `PropKit`. `ScenicMap.THEMES` says which pieces, colors and scenery each theme uses.

Rule: **only `game/` is loaded by Godot**. Blender files never live inside `game/`.

## 2. Naming conventions

`<category>_<name>_<variant>` in **snake_case**, ASCII only.

| Prefix | Use | Example |
|--------|-----|---------|
| `body_` | Base bodies | `body_a.glb` |
| `head_` | Face presets | `head_a_02.glb` |
| `hair_` | Hair meshes | `hair_braid_01.glb` |
| `outfit_` | Outfits | `outfit_robe_a.glb` (per body type) |
| `acc_` | Accessories | `acc_hood_01.glb` |
| `prop_` | Environment | `prop_pillar_temple_02.glb` |
| `anim_` | Animation libs | `anim_common.glb`, `anim_pyra.glb` |
| `vfx_` | VFX meshes | `vfx_ring_rune.glb` |

Bones: Godot humanoid names (`Hips`, `Spine`, `Chest`, `Neck`, `Head`, `LeftUpperArm`…). Attachment helper bones: `socket_head`, `socket_back`, `socket_hand_r`, `socket_hand_l`.

## 3. Scale & orientation

- 1 Blender unit = **1 m** = 1 tile width is **1.0 m** in Godot.
- Character height ≈ 1.6 m. Origin at feet, centered.
- Forward = **-Y in Blender** → exported as glTF +Z forward; Godot characters face **-Z** after import (set "Root Type/Rotation" in import if needed, test once and document the result here).
- Apply all transforms (Ctrl+A) before export.

## 4. Rig

- One shared humanoid skeleton for body A and B (same bone names, different proportions via rest pose allowed).
- Bone names of Godot's **SkeletonProfileHumanoid**, T-pose. No retargeting needed while every body uses this skeleton.
- Skeleton, body, outfits, accessories and clips are in one file: `game/assets/characters/heroes.glb`. `CharacterAssembler` keeps the parts of a class, without the body when the clothes hide it (`COVERED`).
- Max 4 bone influences per vertex. Clothing and hair are skinned to the same skeleton (outfits) or rigid on a socket (accessories, most hair).

## 5. Animations

Made by `tools/blender/build_heroes.py` (poses in the `CLIPS` table; the models are in `heroes.py`), shared by every class:

| Clip | Loop | Use |
|------|------|-----|
| `idle_ready` | ✅ | Default, as is for Pyra |
| `idle_kael`, `idle_warden`, `idle_shade` | ✅ | `CharacterAssembler` puts them in place of `idle_ready` |
| `walk` | ✅ | 2 tiles per loop; the game sets the speed (1 tile = 0.24 s) |
| `dash` | ✅ | 3 tiles per loop |
| `cast_ranged`, `cast_self` | ❌ | Pyra's and Warden's attacks; every ability used on oneself, the teleports of Shade, Frozen Wall |
| `melee_light`, `shield_bash` | ❌ | Kael; Shade's daggers use the first one |
| `ult_pyra`, `ult_kael`, `ult_warden`, `ult_shade` | ❌ | The ultimate of each class |
| `victory`, `victory_shade` | ❌ | Presentation before the match, and the last screen |
| `hit_light`, `death` | ❌ | Then the hero dissolves |

Still to make: `idle_calm`, `idle_proud`, `run`, `hit_heavy`, `defeat`, `blink_out`, `blink_in`.

- **Every attack hits at 0.4 s** (`IMPACT` in the script, `HeroModel.IMPACT` in the game). The game changes the speed of the clip, never this moment. The ultimates hit at **0.9 s** (`ULTIMATE` in both).
- `HeroModel` chooses the clip of an ability (`ATTACKS`, `ABILITIES`).
- Export clips as actions in the `.glb`.

## 6. Materials

- **No Blender materials are used in-game**: `PropKit` replaces them with the shared toon shader (`game/assets/shaders/toon.gdshader`). What fades uses `toon_fade.gdshader` for that time (`Toon.fade`): its `discard` costs 3 ms per picture.
- Scripted models have no texture: the color is on the vertices (attribute `Color`), alpha below 1 = the part glows.
- Slot `M_Outline`: a copy of the mesh, 2–3 cm larger and inside out, which gives the dark outline. `kit.py` adds it. Not on floor tiles or grass.
- In Blender, assign material **slots by name** that the importer maps: `M_Skin`, `M_Hair`, `M_Eyes`, `M_Outfit_Main`, `M_Outfit_Trim`, `M_Metal`, `M_Prop`.
- Textures: base color as **grayscale value + palette tint** for recolorable parts, full color for props.

## 7. Export settings (glTF 2.0)

- Format: **glTF Binary (.glb)**
- Include: selected objects, custom properties off, cameras/lights off
- Transform: +Y up
- Geometry: apply modifiers, UVs, normals, tangents off (unless normal maps), vertex colors on if used
- Animation: export actions as separate clips, sampling 30 fps, "always sample" on
- Save an **export preset** named `sigilfall_glb` and use it every time.

## 8. Import settings in Godot

- Store per-asset import presets (`.import` files are versioned).
- Characters: humanoid retarget on, generate LODs on, shadow meshes on.
- Props: generate collision **off** (gameplay uses the grid, not physics), LODs on.

## 9. Checklist before committing an asset

- [ ] Name follows conventions, file in the right folder
- [ ] Transforms applied, origin at feet / base center
- [ ] Triangle budget respected ([05](05-art-style-guide.md) §6)
- [ ] Material slot names match the list
- [ ] Opens in Godot without warnings, looks right with the toon shader
- [ ] `.blend` committed in `art/`, `.glb` in `game/assets/` (both via LFS)

## 10. Placeholders

Until M2, use **Godot primitive meshes** (capsules, boxes) with class colors. Never block code work on art.
