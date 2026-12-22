# 05 — Art Style Guide

> **Doc version:** 0.4.0 · **Status:** Draft · **Last updated:** 2026-12-12

## 1. Direction in one sentence

**Stylized 3D, toon-shaded, chunky shapes, saturated class colors on calmer environments**,
seen from a fixed tactical camera. References to study: Dofus / Wakfu (palette, readability),
Hades (VFX punch), Into the Breach (tactical readability), Tunic (toon 3D).

## 2. Readability rules (non-negotiable)

1. **Gameplay > beauty.** A player must read, in under 1 second: who is where, which tiles block, where the shards are.
2. Characters are the **most saturated** things on screen; environments are desaturated by ~30%.
3. **Walkable vs blocked** is readable without the grid overlay (obstacles are tall and dark-edged, floor is flat and light).
4. Tall grass and chasms have **unique silhouettes** (grass tufts, dark void with a rim light).
5. No decorative object on a walkable tile may be taller than knee height.
6. Grid lines: subtle at rest, highlighted on hover/targeting.

**Tactical mode** (`T`, kept between sessions): the same board with two plain floor tones, plain blocks for obstacles,
black holes, translucent green blocks for tall grass, no scenery. Everything that matters for the rules must be readable there,
so a new kind of tile needs both its temple and its tactical look.

## 3. Camera

- Perspective camera, **pitch ~45°**, FOV ~30° (near-isometric look, keeps 3D depth).
- 4 yaw angles, starting at 45° so the map is a diamond (`A`/`D` rotate by 90°, see [10](10-ui-ux.md)) for occlusion; obstacles and pillars between camera and units are dithered to 55%, their sides stay whole and a pale cold light marks them, so the shape stays readable.
- Zoom: 3 levels. Whole board, **duel** (default) and near the active hero.
- **Duel framing:** both heroes, 2.5 tiles around them, and every tile that can be clicked now. The camera moves at the start of a turn, or when one of these leaves the picture; never at each change. With "reduce motion", the default is the whole board.
- At 1080p with the whole board, a 17×13 map is ~1050 px wide between the HUD panels: one tile is a diamond ≈ **70 px** wide.

## 4. Color

### Class colors
| Class | Primary | Secondary | Accent / VFX |
|-------|---------|-----------|--------------|
| 🔥 Pyra | `#E8572A` ember orange | `#7A1F12` deep red | `#FFD27A` hot yellow |
| ❄️ Warden | `#4FB3E8` ice blue | `#1D4E7A` deep blue | `#DFF6FF` frost white |
| 🗡️ Shade | `#7B4FD6` violet | `#1E1530` near-black | `#FF3D6E` red glint |
| 🔱 Nyra | `#2FB5A8` turquoise | `#12474F` deep teal | `#FFD27A` gold |
| 🩸 Morgrave | `#B3202F` crimson | `#343A48` black steel | `#FF4A4A` red glow |
| 🏹 Aëla | `#35703A` forest green | `#1F4A2E` deep green | `#FFD27A` gold |
| ⚔️ Ren | `#F7F1EE` white silk | `#24222E` ink | `#E8638C` cherry pink |
| 🛡️ Kael | `#D9A441` gold | `#4A5560` steel | `#FFF1C9` warm white |

Each character's outfit gets a **class trim** in its primary color so the class is readable whatever outfit the player picks.

### Team colors
- Player 1: **cyan ring** under the character `#3FD0FF`. Player 2: **coral ring** `#FF6B5A`.
- Always shown in addition to shape (colorblind-safe: P1 ring is solid, P2 ring is dashed).

### Map palettes
| Map | Palette |
|-----|---------|
| Sunken Temple | Mossy greens, sand stone `#CDBB94`, teal water |
| Frozen Pass | Cold greys, snow `#EEF3F7`, dark pine |
| Ashen Ruins | Charcoal, rust `#8A4B2F`, ember glows |

- Frozen Pass: the chasm tiles form one lake, dark water under an edge of ice. No ice crystals in the decoration: those are Warden's walls.
- Ashen Ruins: the only fire that moves or shines is Pyra's. Embers are small, dull red and still.
- Snow or ash falls slowly over these two maps, except with "Less motion".

### Gameplay colors (UI overlays)
| Meaning | Color |
|---------|-------|
| Reachable tiles | `#7FD8FF` 35% |
| Attack range | `#FF8A5B` 35% |
| Area of effect | `#FF4D4D` 50% |
| Blocked LoS | grey hatching |
| Shard beam | white core + shard-type tint |

## 5. Shading & lighting

- Toon shader: **2 light bands + rim light**, dark outline (inverted hull, as a second pass of the toon material). Heroes have a rim of their team color (`rim_tint`), so they read against the scenery.
- Contact patches: a soft dark patch on the floor under heroes, obstacles, barrels and pillars (`contact.gdshader`), the ambient occlusion the Mobile renderer does not have.
- One directional light (sun), warm and low (44°), with real long shadows, + colder ambient from map palette. One more light for the spell that strikes (not in low quality).
- Post-processing: AgX tonemapping; a depth haze from the far edge of the board on, in the color of the sky; stronger colors and darker corners in `picture.gdshader`, in the same pass as the display of the 3D picture. Each map has its own grade (`grade` in `ScenicMap.THEMES`): a tint for the shadows and one for the lights. Halos on what shines: two levels in high quality, one in medium (about 1 ms), none in low.
- Heroes alone get light back from the floor (warm, on their sides) and from the sky (cold, on top), `bounce_ground` and `bounce_sky` in the toon shader: on the board it would light the chasms.
- **Cost on the graphics chip** (Intel UHD 620, 1080p, medium; `tools/fps.sh` gives "GPU ms", `tools/hitch.sh` the 3D picture over 16 ms): a match 10.5 to 12 ms, the plaza 12 far and 15.5 close. The sun shadows are the largest part (2.5 ms in a match, 3.8 on the plaza close): it is reading them on each pixel, not drawing what casts them. Their edges are hard in medium (soft cost 1.2 to 2 ms more, hard to see), soft in high only. Already tried and dropped: MSAA 2x in medium (3 ms, FXAA instead), foam computed by the whole water (1 to 3 ms, small squares instead), light back from the floor on the whole board (lit the chasms), a lighter floor or more ambient light on Ashen Ruins (no gain: its tiles are dark in their textures). The few late frames left in a match are the chip at 16 to 22 ms, not a script nor a first use of a shader. On top of the 3D picture, the screen itself costs about 2.5 ms: `picture.gdshader` 0.9, the interface 1.5 (its carved plates only 0.1; a loop bound by the number of hot places was slower than four fixed turns).
- **Around the board:** far rocks made in code for each theme (`Horizon`: mesas, snowy peaks, burnt spires) that melt into the mist. Those on the camera side are hidden.

## 6. Proportions & budgets

- Characters: **slightly heroic-chibi**, ~5 heads tall, big hands and weapons (readable from far).
- Character height ≈ 1.6 to 1.9 tiles (the heroes are 1.9 with their hair or helmet: smaller is hard to read at default zoom).
- One idea per silhouette, visible from the 4 angles:

| Hero | Silhouette | Weapon | Idle |
|------|------------|--------|------|
| Pyra | Mane of flames, coat ending in points of fire | Staff with a ball of fire | Staff across the body |
| Kael | Wide plates, winged helmet, cream cape, sun, chain on the hip | Hammer and shield | Upright behind the shield |
| Warden | Antlers of ice, beard of frost, white fur on the shoulders | Staff with a blade of ice | Bent, leaning on the staff |
| Shade | Pointed hood, long red scarf, torn cape | Two curved daggers | Low on the knees |
| Nyra | Wings of gold on the head, long dark tail of hair, flying cloths (first version); her own face: narrow sea-green eyes, straight dark brows, two strokes of gold under each eye, sun-tanned skin | Spear longer than her | Upright |
| Morgrave | Black plates all in points, closed helmet with red eyes, crimson plume and torn cape (first version) | Sword taller than him | Sword on the shoulder |
| Aëla | A falcon: hood with a golden beak and swept feathers, mantle longer on the left shoulder, cape of feathers in rows, pale braid, golden eyes | Tall recurved bow like two wings, string of light | Half turned, the bow ahead of her |
| Ren | A cherry tree in the wind: straw hat in bloom, white kimono off one shoulder, black lacquer arm, ink hakama that turns pink at the hem | Long katana, sheath at the hip | Low, one foot far ahead, the blade out |

| Asset | Triangle budget | Textures |
|-------|-----------------|----------|
| Character (all parts) | ≤ 30k | 1× 1024² atlas + palette ramp |
| Outfit (with hair and cloth that bend) | ≤ 25k | colors on the vertices |
| Accessory part | ≤ 6k each | colors on the vertices |
| Environment prop | ≤ 2k | 512² or trim sheet |
| Full map | ≤ 300k | — |

Targets: **60 fps** on a GTX 1060 / integrated Iris Xe at 1080p; mobile later at 30 fps. On a hot or small graphics chip, `SteadyFrames` draws the 3D picture smaller (70 % at least) to stay at 60; the interface stays sharp.

## 7. VFX

- Every spell follows: **anticipation (0.2–0.4 s) → travel → impact (hit-stop 50–120 ms) → decal (lasts 1–3 turns)**.
- Total cast duration ≤ **1.5 s** (ultimates ≤ 2.5 s). Players can toggle "fast animations" (×2 speed).
- Particles use class palettes only. Impacts flash white for 1 frame.
- Per-ability VFX bible: see [`archive/v0.2`](archive/v0.2/sigilfall-design-doc.md) §8 (still valid) plus Kael entries:
  - **Shield Bash:** shield flash, heavy thud, target skids with dust; crack on the obstacle when the wall bonus triggers.
  - **Bull Rush:** dust trail, ground cracks along the path.
  - **Iron Skin:** steel plates snap onto the body, golden glint; they fly off when an attack breaks the shield.
  - **Chain Hook:** steel chain, taut while it pulls.
  - **Earthbreaker:** ground slam, ring of stone shards, golden shield bubble.
- **In the game:** `SpellFx` holds one line of effects per spell, before and at the hit. A new spell needs its line (tested). Flames, smoke, sparks, halos, waves, cuts and stains on the ground are shapes of one shader without texture (`fx.gdshader`); burning tiles and smoke use it too.
- **Ultimates:** 0.9 s before the hit. The world gets dark, the camera comes near the hero (near the enemy for Assassinate), the name of the spell appears, the hero has its own clip (`ult_<class>`). At the hit the light and the camera come back. Inferno: fire runs along the line. Earthbreaker: a jump, a crater, two rings of slabs. Blizzard: turning snow, falling icicles. Assassinate: three cuts, then a last one.
- **Aëla:** real arrows with a head and feathers. Arrow Rain: a volley goes up, two arrows fall on each of the nine tiles and stay planted; Net Arrow: a rope net opens over the enemy and holds him; Hobbling Arrow: thorns around the feet; Hawk Eye: a small falcon turns above her; Wolf Trap: iron jaws when it springs; Falcon Arrow: a falcon of light down the line, feathers on every tile.
- **Ren:** white for the blade, pink for the petals. Wind Blade and Flying Slash: a crescent flies, a pink one in its wake; Dance of Three Blades: one cut for each hit, with the sword; Whirlwind: two turns on himself (`cyclone`), petals turn with him; Sheath Guard and Gale Step: petals in orbit; Crossing: a white stroke through the enemy, then the cuts; Last Breath: the stroke, a silence, then everything opens in petals.
- **A blow:** a short flash in the light color of the spell (white for the others), the hero's shading kept so its shape reads, the hero thrown back, everything stops 40 to 120 ms, then the camera shakes from 40 damage on and for every critical hit.
  Fire and the Sigil Burn do none of that. The numbers are in `EventPlayer`.
- **Final blow:** the camera comes near, the fall is slower (1.4 s).
- **Critical hit:** gold flash and star of sparks on the target, its number pops (×1.9, then settles), the edges of the screen glow gold (the only part in the flat views).
- **Push into an obstacle:** stone bits, dust and cracks on the side it hits, a jolt of the camera whatever the damage. **To the edge of a chasm:** the hero sways over the void (0.9 s), pebbles fall.
- **Shard taken:** a column of the shard's color, bits and a ring. **Sigil stack:** "+1 Sigil" pops; a violet glow per stack turns around the hero (3 at most), the new one closes in from afar.
- **Cracks** (comet, rubble, Shockwave, Earthbreaker, Bull Rush, Tyrant's Fall, Sentence, push into an obstacle): they race out from the point in 0.14 s + 0.05 s per tile of radius, bend and fork, never twice the same; lit from inside while they open (ember for the comet, gold for Kael, blood for Morgrave, dust otherwise), dark after 0.4 s, then they close and fade.
- **Sigils:** while a spell is prepared, a magic circle draws itself under the hero along its turn (two circles, a ring of runes, a six-pointed star turning the other way), tightens, flares at the hit and fades. Every spell has one but the basic attacks: small (0.75) unless its line asks for a bigger one. A shape of `fx.gdshader`.
- **Tile marks:** a filled tile is light in its middle so the ground shows, with a brighter rounded edge; frames, crosses and dots keep their shape. Reach, range, area, targets and threat breathe a little, in a wave across the board (`mark.gdshader`).
- **Whose turn:** a dashed ring of the team color turns under the hero who plays (slower with "Reduce motion").
- **Auras:** a few bits always float around each hero and go with it, full from the start, 1.9× the size of a spell's bits, none in Low: embers over Pyra, blue frost for Warden, violet motes for Shade, blood motes for Morgrave, golden glints for Kael, foam for Nyra, feathers for Aëla, falling petals for Ren.
- **Marks on the ground** (burnt, frozen, bloody): they stay 3 turns, fainter at each, 24 at most (the oldest goes).
- **Footsteps:** a little dust every half tile when walking; when dashing, more often, with sparks of the hero's color; dust and grit when pushed.
- **Air of the map:** always floating, lit once, none in Low: golden dust (graybox), snow (Frozen Pass), embers and ash (Ashen Ruins).
- **Damage numbers:** 20 to 28 points by the damage (110 = the most), they pop a little (×1.2 to ×1.6), rise fast then hang, and two in a row step aside.
- **Blur and heat** are drawn by the shader of the 3D picture, with no copy of the screen: a blur out from the hero hit, as strong as the shake and as long, none in Low or with "Reduce motion"; the air trembles over flames, blasts and burning tiles (4 places at most, the hottest).
- **Enemy card:** hidden while a spell plays or is aimed, so it never covers where it lands.
- **Light of a hit:** a flash of light is at 60 % of its color, and the light it throws stands 1.4 above the point: close to a hero it burnt it white.
- **Halo (glow):** on in Medium (one level) and High (two), off in Low.
- **Flames** (spells and burning tiles): a deep red rim, the color, a warm yellow heart low in the flame, soft between the bands; never a white heart, it reads as a hole.
- **Fire trail:** many small tongues and a thin smoke behind what flies.
- **Charge and travel:** a light of the spell's color grows in the right hand while it is prepared and bursts when it goes. What flies leaves from that hand with a flash and a few sparks, is a white heart in a glow of the spell's color, carries the light of the spells with it and looks where it goes along its curve.
- **After a blow:** embers (fire), frost, violet or blood motes float up slowly and go out, about 4× the length of the hit; none for dust and stone.
- **A blow** also flattens the hero an instant (6 to 20 %, by the power), back with a small bounce.
- **K.O.:** dust and small cracks when the body hits the ground, then a slow column and motes of the hero's color.
- **Reduce motion:** shorter hit-stop, no shake, pop, sway or flattening, runes turn slower, the screen edges glow half as much.

## 8. UI style

- Clean fantasy: dark translucent panels `#14161C` at 85%, gold thin borders, rounded 6 px.
- Font: a readable sans for numbers and UI (e.g. Inter or Nunito), a display font for titles only.
- Damage numbers: bold, outlined, color = damage source class.
- Icons: flat, 2-tone (ivory and the class color), 64 px source: `game/assets/icons/spells/<class>_<ability>.svg`, one per ability.

## 9. Do / Don't

| Do | Don't |
|----|-------|
| Big, simple shapes | Thin noisy details |
| Strong silhouettes per class | Realistic textures |
| Color carries meaning | Using class colors for decoration |
| Animate anticipation | Instant hits with no wind-up |
