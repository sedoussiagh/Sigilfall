# 19 — The plaza: analysis and plan for a high-definition hub

> **Doc version:** 0.2.0 · **Status:** Draft, decisions of §8 taken · **Last updated:** 2026-12-21

Asked on 2026-12-21: analyze the plaza from scratch, every graphic aspect and effect included. The goal is a main lobby
in high definition that becomes **the entry point of the game**. Inspiration: the maps of Dofus, in the look of Sigilfall
([05](05-art-style-guide.md)). Network and chat: [09 §11](09-networking.md). Card: M2-21.

## 1. Where it stands (commit 8f8e8c1)

| Part | How it is made |
|---|---|
| Map | `game/data/plaza.map.json`: 21×15 hidden tiles (walls, ponds, grass), loaded as a duel map whose start-tile checks fail |
| Ground | `PlazaScenery` (extends `ScenicMap`): one plane, `plaza_ground.gdshader` paints meadow, paths and flagstones from noise, per pixel |
| Island | the plane on a brown box; around it, the water, mesas and floating ruins of the **temple duel map** |
| Decor | the duel obstacles (blocks, idol, obelisk, pillar) set on wall tiles, turned at random; tufts of the duel grass; ponds = flat discs with the water shader |
| Heroes | `HeroModel` of the duel: team rim and ring, **blue for oneself, red for everyone else** |
| Camera | `WorldCamera` of the duel: pitch 45°, whole plaza or near one's hero, Q/E turn |
| Light | temple theme: sun, ambient, AgX, haze, `picture.gdshader`; no light of its own, no bake |
| Life | grass that sways and bends; nothing else moves |
| Interface | built in code over the 3D: title, Leave, list, card, chat box, help line; launch theme |
| Flow | launch screen (name, hero) → "Online world" button → plaza. Solo, tutorial, replay: launch screen only |

Measured with `tools/fps.sh` (1920×1080, medium quality, Intel UHD 620 = the target chip of M2-20), twice:

| Picture | Graphics chip per frame | fps |
|---|---|---|
| Duel maps | 11.3 – 12.3 ms | 59 – 66 |
| Plaza, whole | **14.3 ms** | 56 – 59 |
| Plaza, near | **15.7 ms** | 54 |
| Plaza, whole, ground in one plain color | 11.6 ms | 67 |
| Plaza, near, ground in one plain color | 13.8 ms | 58 |

At 60 fps the budget is 16.6 ms: the plaza already uses 86 – 95 % of it. **The noise ground alone costs 2 – 3 ms.**

## 2. Diagnosis, aspect by aspect

Seen on pictures from far and near (`tools/shot.sh <name> plaza say=1`, `… plaza zoom=1 walk=13,9`).

| Aspect | What one sees | Why it falls short of a hub in HD |
|---|---|---|
| Identity | a green rectangle with paths in a cross | nothing says *Sigilfall*, nothing says *meeting place*: no landmark, no center, no place to go to |
| Shape | a flat slab with straight sides on a brown box | reads as a game board or a cake, not as a place; the straight sides hide nothing |
| Scale | 21×15 tiles, 6 heroes already crowd it | no room for areas (duel corner, gathering, calm corner) |
| Ground | soft noise, blurred up close, flagstones as a drawn ellipse | no texture, no relief, no transition (grass over stones, worn edges); low frequency = blurry near |
| Water | dark flat discs with a hard edge | holes rather than ponds: no shore, no depth, no reflection, no lilies or reeds |
| Decor | duel obstacles scattered on hidden tiles | they look like gravestones; same pieces as in a match; their placement follows a grid that no longer shows |
| Vegetation | grass tufts only | no tree, no bush, no flower bed, no hedge: no height, no shade, no frame |
| Surroundings | the temple map's mesas and drifting ruins | a copy of the duel, repeated in every direction; no sky, no horizon of its own |
| Light | the duel light | flat in the open: no shade of trees, no light of lanterns, no mood (time of day) |
| Life | grass only | a hub must breathe: water, leaves, birds, magic of the sigils, smoke, banners |
| Heroes | every other player wears the **red enemy ring** | meaning of the duel carried into a peaceful place; the ring and rim are for combat |
| Feedback | a ring where one clicks | no reaction of the ground, no dust, no emote, no way to say hello other than typing |
| Camera | duel camera, 4 turns, 2 zooms | a hub composed like a picture wants one fixed, framed view (Dofus) or a camera that follows |
| Interface | panels of the launch screen placed in code | no frame, no portrait of oneself, list and card are plain; the chat has no panel |
| Flow | the plaza is a button among others | not yet the entry point: solo and tutorial are elsewhere; without internet the plaza is empty |
| Cost | 14 – 16 ms on the target chip | no room left: any effect added as it is would drop under 60 fps |

## 3. Constraints that shape the answer

- **Mobile renderer** (`project.godot`): no SSAO, SSR, SDFGI or volumetric fog. Baked lightmaps (`LightmapGI`) and textures are
  the way to rich light at low cost; contact patches stay the ambient occlusion of moving things ([05 §5](05-art-style-guide.md)).
- **60 fps on Intel UHD 620 at 1080p, medium quality** (M2-20); halos (glow) cost about 8 fps and stay in high quality.
- Art guide: heroes are the most saturated things; environments ~30 % less; big simple shapes; no realistic textures;
  props ≤ 2k triangles, a whole map ≤ 300k ([05 §6](05-art-style-guide.md)). Assets go through Blender ([06](06-asset-pipeline.md)).
- The hidden grid stays: it says where one can walk, and the relay sends tiles (0 – 63). It may become finer (half tiles).

## 4. Target: the Sanctuary of Sigils

One place, made by hand like a picture, at the size of one screen (as a map of Dofus): **a temple courtyard on a cliff above the
sea**, the world of the duel maps seen from up close.

- **Center:** the Great Sigil, a stone ring on the floor around a floating crystal that pulses slowly (the shards of the matches
  come from it). Players gather there.
- **North:** the Gate of Duels, an arch with two braziers; a challenge accepted lights it. Later: entry to ranked play.
- **West:** six statues of the heroes on pedestals, each lit by its class color (the only saturated decor).
- **East:** a training ring with a dummy (match against the computer) and a lectern (tutorial, how to play, last replay).
- **South:** the stairs one arrives by, banners, a fountain; the cliff and the sea below.
- **Around:** an irregular island edge, rocks, trees that frame the picture (cut by the screen), birds, clouds far below.
- Walking areas are obvious without a grid: flagstones and paths walkable, grass walkable, statues, trees, water and walls not.

## 5. How to make it

| Topic | Choice | Cost on the chip |
|---|---|---|
| Scene | one `.tscn` built in the Godot editor from Blender pieces, not code; the walk mask is drawn from it (a layer of tiles) | — |
| Ground | a mesh with gentle relief and a cliff edge; 3 – 4 painted tileable textures (grass, earth, stone, moss) mixed by a painted map | less than the noise today |
| Light | `LightmapGI` baked for everything that doesn't move: soft shade under trees and arches, light of braziers, at no cost per frame | lower |
| Water | meshes with a shore line, a depth gradient, foam (the foam of the duel water), lilies and reeds | ~0.5 ms |
| Vegetation | trees and bushes with leaves that sway (the grass shader), flowers; MultiMesh as the grass | ~1 ms |
| Life | pollen and leaves (CPU particles, few), birds and butterflies as small animated cards, cloud shadows in the ground shader, fountain and sigil effects | ~1 ms |
| Heroes | no team rim or ring on the plaza: a soft gold ring under oneself, nothing under others; contact patch kept | lower |
| Quality | low: no particles, half the trees animated; medium: all of §5 within 14 ms; high: halos on the Sigil, braziers, sharper shadows | — |

Rule of each step: `tools/fps.sh` before and after; the plaza must stay **≤ 14 ms in medium quality** on the UHD 620.

## 6. Interaction and effects

- Click on the ground: a small sigil ripples where one clicked; dust at the first steps; double-click runs.
- Emotes (wheel or `/` in the chat): wave, bow, cheer, sit; the clips of the duel cheer and victory are reused first.
- Names: only on hover and for players near one's hero, as in Dofus; always for one's friends later.
- A challenge: the two heroes face each other, a line of light between them; on acceptance, both walk through the Gate of Duels.
- Coming back from a match: arrive by the Gate, the winner with a short glow.

## 7. Interface in HD

- Frame of the art guide: dark panels #14161C at 85 %, thin gold borders, 6 px corners ([05 §8](05-art-style-guide.md)).
- Top left: one's own card (portrait, name, hero, style; click = change hero, the launch screen as a panel).
- Bottom left: chat in a panel with tabs (Plaza, Match), the input inside.
- Right: online list with a search field and the status of each (free, in a match, muted), opened from an icon.
- Challenge: a panel with both heroes face to face (the hero cards of the launch screen), Accept / Refuse.
- No menu screen any more: Leave = quit the game, Settings from an icon.

## 8. Decisions for the owner

**Decided on 2026-12-21: the five recommendations.** One screen composed by hand; the game opens on the plaza after the name;
solo and tutorial from places in the plaza; the plaza opens without internet with its solo places; pieces modeled here in Blender,
after a sheet approved by the owner.


1. **Size:** one screen composed by hand (Dofus; recommended) or a bigger plaza where the camera follows the hero.
2. **Entry point:** the game opens on the plaza after the name (recommended), the launch screen becomes the "change hero" panel.
3. **Solo:** play against the computer and the tutorial from places in the plaza (recommended), or keep buttons.
4. **Without internet:** the plaza opens alone with its places for solo (recommended), or a message and the old menu.
5. **Making the pieces:** modeled here in Blender to the art guide, a sheet approved first (as M3-01); or bought kits reworked.

## 8b. Sheet (M2-22, to approve)

Block-out in plain shapes and function colors, at its final size, from the game camera and from above. Made by
`tools/blender/plaza_blockout.py` (Blender in the background, 1.5 minutes); the colored columns stand for players, one tile
wide and 1.9 tall. Nothing here is a final shape or color: only places, sizes, paths and light.

![The Sanctuary from the game camera](plaza/sheet_game.jpg)

![The Sanctuary from above](plaza/sheet_top.jpg)

To check: are the places where they should be, is the Sigil the center of the picture, is there room for 20 players,
do the paths lead the eye from the Arrival to the Gate.

## 8c. In the game (M2-23)

`tools/blender/plaza.sh game` builds the scene of the sheet and writes, from the same shapes, `game/assets/props/plaza/sanctuary.glb`
and `game/data/plaza.map.json`: 38×38 hidden tiles (the island turned 45° under the camera), walls where a thing stands on
the ground (tried from inside it, so treetops and banners don't block), water, and the tiles of the places ("places": arrival,
Sigil, Gate, dummy, lectern, fountain, statues). Change the layout in the script, never in the two files.

- `SanctuaryScenery` loads the scene and gives its colors the two light bands of the game; `PlazaWorld` shows the whole island
  (no turn), farther back in a window narrower than 16:9; the wheel zooms in twice on one's hero and the view follows it.
- A way of more than 3 tiles is run (dash clip, 5.5 tiles a second instead of 3). No ring under the mouse: only where one clicked.
- Heroes come in at the arrival, top of the stairs. A click on the dummy or the lectern walks there, then opens its panel.
- The game opens on the plaza when a name and hero are saved; the first start still goes through the launch screen.
- Without the relay the plaza stays: the others go, one's hero still walks, the places still work, "Try again" reconnects.
- Cost on the UHD 620 at 1080p, medium quality, six heroes: **12.7 ms** of the graphics chip, 63 fps (before: 14.3 ms).

## 8d. First models (2026-12-21)

`tools/blender/build_plaza.py` replaces the plain shapes in the game (the walk mask still comes from them): colors on the
vertices and the dark shell of `kit.py`, as every prop. 65k triangles in all, 12.7 ms as before.

- Ground in rings from the middle to an uneven edge, grass in soft patches; a cliff in strata down to the sea; rocks.
- Flagstones of uneven size on a bed of earth, a few mossy or missing; earth trails.
- Great Sigil: a round of stones, a ring of runes that glow, four standing stones, a stepped foot, the crystal and three
  shards that turn and float (`spin_*`). Gate of blocks with its keystone, banners, braziers with fire.
- Six statues in stone, each with a mantle, a plaque and a gem of its class color; the training ring with posts, rope,
  a straw dummy and its target, barrels; the lectern with its book and candle; the fountain; the pond with sand, reeds and
  lilies (`water_*` gets the water of the maps); trees, bushes, flowers; the stairs and their banners.
- Still to come (M2-24, M2-26): relief, painted textures, foam on the shores.

## 8e. Light and life (2026-12-21)

- **Light computed once** (`bake_light` in build_plaza.py): Cycles bakes the ambient occlusion of the whole scene into the
  colors of the vertices (`SHADE` 0.45: soft dark under trees, at feet, in corners), then pools of warm or violet light
  around the braziers, the crystal, the fountain, the lectern and the lanterns (`LIGHTS`). Nothing to pay at each frame.
  Godot's LightmapGI was set aside: it needs second UVs and a bake in the editor.
- **Life** (`PlazaLife`, places from the `mark_<kind>_<n>` empties of the scene): fire and embers on the braziers, motes
  rising from the ring of runes, sparkles round the crystal, the spray of the fountain, fireflies over the pond, leaves
  falling from the trees, butterflies over the meadows, birds circling the island, clouds drifting under it. Bits of the
  spells (`SpellFx`) made 1.9 times bigger.
- **Quality:** low keeps the fire; medium all; high 1.6 times as many. "Less motion": nothing moves.
- Cost: 13.0 ms of the graphics chip, 62 fps, medium quality (before: 12.7 ms).

## 9. Plan (cards M2-22 to M2-29 in [18](18-backlog.md))

| Step | Content | Size |
|---|---|---|
| A. Sheet | top view and one picture painted over a block-out: places, paths, light; approved before any modeling | S |
| B. Block-out | the scene in plain blocks at its final size, walk mask, camera, flow (entry point, solo places, offline) | M |
| C. Ground and cliff | relief, textures, edge, water with shores; the noise shader removed | M |
| D. Landmark pieces | Great Sigil, Gate, statues, fountain, ring and dummy, lectern, trees, braziers, banners | L |
| E. Light and life | bake, mood, particles, birds, cloud shadows, sigil and fountain effects, quality levels | M |
| F. Heroes and feedback | rings, ripple, dust, emotes, names on hover, challenge staging | M |
| G. Interface | frame, own card, chat panel, list, challenge panel | M |
| H. Check | fps on the UHD 620, a playtest of the flow by two testers | S |
