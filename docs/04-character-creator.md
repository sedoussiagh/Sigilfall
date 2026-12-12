# 04 — Character Creator

> **Doc version:** 0.4.0 · **Status:** Draft · **Last updated:** 2026-12-12

## 1. Principles

- **Appearance is 100% cosmetic.** Class defines gameplay; the character is the player's identity.
- **Readable in combat:** whatever the player picks, the class must stay readable (class-colored trim, class silhouette props, see [05](05-art-style-guide.md)).
- **Modular 3D:** one base body per body type + swappable meshes + recolorable materials. No combination is pre-rendered.
- **Fast:** a player can make a character in under 1 minute (Randomize + Name + Save), or spend 10.

## 2. Flow

1. **Class**: Pyra / Warden / Shade / Kael (with a 5 s spell preview). Can be changed before each match: the character is not locked to a class.
2. **Body**: body type A / B, skin tone.
3. **Face**: face preset, eye color.
4. **Hair**: style, color.
5. **Outfit**: base outfit, main color (trim color is set by the class automatically).
6. **Accessory**: none or one of 3.
7. **Stance**: idle stance.
8. **Name** + **Save** (to a slot).

Always visible: rotating 3D pedestal (drag to rotate, scroll to zoom), **Randomize** (dice) button, **Undo**.

## 3. Launch option set

| Category | Options | Asset type |
|----------|---------|------------|
| Body type | 2 (A, B) | Base mesh + rig (shared skeleton) |
| Skin tone | 6 | Material param (palette) |
| Face preset | 4 | Face texture on one shared head |
| Eye color | 8 | Material param |
| Hair style | 5 (4 meshes + bald) | Mesh attached to `head` bone |
| Hair color | 12 | Material param |
| Outfit | 2 | Mesh per body type |
| Outfit color | 8 | Material param |
| Accessory | 3 + none | Mesh attached to `head` or `spine` bone |
| Idle stance | 3 | Animation clip |

Total meshes to produce: 2 bodies + 1 head + 4 hair + 4 outfits + 3 accessories = **14 meshes**.
Recolors and face textures carry the variety. More options come after early access ([ADR-0012](decisions/ADR-0012-launch-scope.md)).

## 4. Name rules

- 3–16 characters, letters (any language), digits, space, `-`, `_`.
- No leading/trailing spaces, no double spaces.
- Online: profanity filter + uniqueness is **not** required (display name + hidden ID, like most games).

## 5. Data model

```gdscript
# game/profile/character_data.gd
class_name CharacterData
extends Resource

@export var schema_version: int = 1
@export var id: String            # UUID v4
@export var name: String
@export var preferred_class: StringName = &"kael"
@export var body: StringName = &"a"        # a | b
@export var skin: int = 0                  # index in skin palette
@export var face: int = 0
@export var eye_color: int = 0
@export var hair_style: StringName = &"short_01"
@export var hair_color: int = 0
@export var outfit: StringName = &"tunic"
@export var outfit_color: int = 0
@export var accessory: StringName = &""    # empty = none
@export var stance: StringName = &"stance_calm"
@export var created_at: int                # unix time
@export var updated_at: int
```

Options are referenced by **stable string IDs** (never array indices for meshes), so adding
or reordering assets never breaks old saves. Colors use indices into versioned palettes defined in
`game/data/cosmetics/palettes.json`.

## 6. Save format

- File: `user://profiles/characters.json` (Godot `user://` folder).
- 3 slots at launch.
- JSON for readability and easy migration:

```json
{
  "schema_version": 1,
  "slots": [
    { "id": "6f1c…", "name": "Ayla", "preferred_class": "pyra", "body": "b", "skin": 3,
      "face": 1, "eye_color": 5, "hair_style": "braid_01", "hair_color": 7,
      "outfit": "robe", "outfit_color": 2, "accessory": "hood_01", "stance": "stance_proud",
      "created_at": 1797000000, "updated_at": 1797000000 },
    null,
    null
  ]
}
```

- **Migration:** if `schema_version` is older, run migrations in order (`migrate_1_to_2()`…). Unknown IDs fall back to defaults and log a warning; never crash on a bad save.
- **Online:** the same JSON is sent to the server and validated (all IDs must exist and be unlocked).

## 7. Unlocks

All launch options are **unlocked from the start**. Post-launch cosmetics are unlocked through play
(see [12](12-progression-and-healthy-engagement.md)) or optional cosmetic packs. Never gameplay.

## 8. Technical notes

- `CharacterAssembler` (scene script) builds the character: instantiate body → attach meshes to `BoneAttachment3D` nodes → set shader parameters (`albedo_tint`, palette index) on material instances.
- Use **one shared toon shader** with tint parameters; per-instance params (`instance uniform`) avoid duplicating materials.
- The same assembler is used in the creator, in combat and in the lobby.
- Preview performance: assembling a character must take < 50 ms.

## 9. Out of scope for launch

Sliders (height, proportions), face paint, pets, spell skins, emotes beyond stance. All post-launch.
