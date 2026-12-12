# Sigilfall — Game Design Document (v0.2)

> A 1v1 turn-based tactical duel with a **personalized avatar**, on **Dofus-scale maps**,
> with **3D-feeling movement and spell effects**. Simple to learn, 15–30 min matches,
> desktop-first, mobile-later.

**Version history**
- **v0.1** — core concept: 8×8 grid, 3 classes, flat 2D.
- **v0.2** — added character personalization, Dofus-scale maps, 3D presentation, and pickup-driven engagement (Sigil Shards) for big maps.

---

## 1. Vision

**One line:** Create your own duelist, then fight to the death on sprawling tactical maps where every move and spell *feels* 3D.

Sigilfall takes the tactical soul of Dofus (grid, positioning, classes, line-of-sight, big maps)
and compresses it into a fast, learnable duel. You play **your** character — named, dressed, and
styled by you — while a lightweight combat kit (3 abilities + ultimate) keeps the rules simple.

**Experience goals**
- A new player understands the rules in the first minute.
- A full match ends in **15–30 minutes** even on large maps.
- Every cast is a *moment*: anticipation, impact, particles, camera shake.
- The same rules power AI, local, and online play.

---

## 2. Target Audience

- Dofus/LoL fans who want something quicker but still *beautiful*.
- Players who enjoy character creators and showing off their avatar.
- Casual-to-mid strategy players; turn-based means no reflexes, mobile-friendly later.

---

## 3. Core Loop

One turn = **Move** + **Act**.

1. **Move** the hero up to its `Move` value in tiles (smooth, animated walk — not a teleport).
2. **Act** exactly once: **basic attack**, **one ability**, or **skip**.
3. Abilities go on **cooldown** (in your turns). The **ultimate** charges over time and when you deal damage.
4. A **30-second turn timer** (slightly longer for big maps) keeps the pace; on expiry the turn auto-passes.

Turns alternate between the two players.

---

## 4. Win Condition & Match Format

- Reduce the enemy's **HP to 0** → **elimination**.
- **First to 2 eliminations wins** (best-of-3 lives).

**Round flow**
- Duelists start on opposite sides of the map.
- Round 1: random starting player; afterward the *loser* moves first.
- Between rounds: HP, cooldowns, and ult charge reset.

### Anti-stalemate: Sigil Shards (pickups, not a timer)
Big maps + pure elimination = risk of endless kiting. Instead of a zone, clock, or objective,
the map spawns **valuable drops** — heal, damage, movement, ult charge — at the **center and
random spots** (see §7). Contesting these is how you *win*: ignore them and your opponent
snowballs in HP, damage, and mobility until they catch and kill you. Pure elimination stays
the only win condition.

---

## 5. Character & Personalization ⭐

Players create a **character** (appearance) and choose a **class** (combat kit). Appearance is cosmetic; class defines gameplay.

**Creation flow**
1. **Choose a class** (Pyra / Warden / Shade — more later).
2. **Choose body & gender** (body type A / B).
3. **Name** the character.
4. **Personalize appearance:**
   - Skin tone
   - Face & facial features
   - **Hair style + hair color**
   - **Eye color**
   - **Outfit + color** (a few base outfits, recolorable)
   - Accessories (headwear, etc.) — a few options
   - Idle emote / stance
5. **Preview** on a rotating pedestal (3D), then **save**.

**Persistence:** local character **slots** (e.g., 3–5), synced for online play. The same character carries its look into every mode.

### Starter option set (concrete)
- **Body & gender:** 2 body types (A / B) × 4 skin tones.
- **Face:** 4 face presets per body type; 8 eye colors.
- **Hair:** 10 styles × 10 colors (hue swatches).
- **Outfit:** 4 base outfits × 8 recolor swatches.
- **Accessories:** 4 headwear + 4 back/shoulder pieces.
- **Idle emote / stance:** 4 options.

Roughly ~10,000 combinations from a handful of assets — modular 3D makes this cheap to expand.

**Why this is easy in 3D:** a modular character (body mesh + swappable hair/clothing meshes + recolorable materials) gives thousands of combinations from a handful of assets — far simpler than re-rendering every hairstyle/color combo as 2D sprites.

---

## 6. Classes (combat kits)

Three starter classes. Numbers are starting points for playtesting.

### Shared model
- Stats: **HP**, **Move** (tiles/turn), **Range** (basic attack reach).
- **Basic attack** — costs your action.
- **3 abilities** — each with a cooldown (in your turns).
- **1 ultimate** — +1 charge per turn start, +1 when you deal damage; ready at **5 charges**.
- `Move` values are higher than v0.1 to suit larger maps.

### 🔥 Pyra — Ranged Burst
*Low survivability, high reach, spike damage.*

| Stat | Value |
|------|-------|
| HP | 18 |
| Move | 5 |
| Basic attack | 2 dmg, range 4 |

| Ability | Effect | Cooldown |
|---------|--------|----------|
| Fireball | 3 dmg, range 5, LoS | 2 |
| Flame Dash | Move up to 4 in a straight line, 1 dmg to enemies crossed (uses action) | 3 |
| Ember Shield | Block next **3 damage**; persists until used | 4 |
| **Inferno (Ult)** | 4 dmg to every tile in a 3-tile straight line (pierces) | charge |

### ❄️ Warden — Control / Zone
*High survivability, controls the board.*

| Stat | Value |
|------|-------|
| HP | 20 |
| Move | 4 |
| Basic attack | 2 dmg, range 2 |

| Ability | Effect | Cooldown |
|---------|--------|----------|
| Ice Shard | 2 dmg, range 4, LoS; target Move **−1** next turn | 2 |
| Frozen Wall | Place a wall (3 HP) on an empty adjacent tile; blocks movement & LoS | 3 |
| Glide | Gain **+2 Move** this turn | 3 |
| **Blizzard (Ult)** | 3 dmg to all enemies within 2 tiles + **root** next turn | charge |

### 🗡️ Shade — Mobility / Assassin
*Lowest HP, highest burst up close.*

| Stat | Value |
|------|-------|
| HP | 14 |
| Move | 6 |
| Basic attack | 2 dmg, range 1 |

| Ability | Effect | Cooldown |
|---------|--------|----------|
| Backstab | 4 dmg, range 1 | 3 |
| Shadow Step | Teleport to any tile within 3 | 2 |
| Smoke Bomb | Drop smoke on adjacent tiles blocking LoS for 2 turns | 4 |
| **Assassinate (Ult)** | 7 dmg, range 1, if target < 50% HP; else 3 dmg | charge |

---

## 7. Maps (Dofus-scale) ⭐

- **Isometric grid**, roughly **20×14 tiles** (size varies per map; expandable).
- Terrain: **walkable / blocked** cells, obstacles (trees, rocks, walls, water), **line-of-sight** rules.
- **Spawn zones** on opposite sides; **power-up spawn points**; **choke points** for tactical fights.
- **Multiple themed maps** with distinct palettes and layouts:
  - *Sunken Temple* (open, pillars)
  - *Frozen Pass* (narrow, ice patches)
  - *Ashen Ruins* (wreckage, tight corners)

### ✨ Sigil Shards (pickup-driven engagement)
Valuable drops both duelists want — the anti-stalemate mechanic (see §4).

**Spawn rules**
- A shard appears **every 2–3 turns**, announced by a glowing beam both players can see.
- Spawns alternate between the **map center** (contested hotspot) and **random tiles**.
- A shard persists until stepped on; a new one spawns after it's taken.

**Shard types**
| Shard | Effect |
|-------|--------|
| ❤️ Life | Restore **6 HP**. |
| ⚡ Power | **+2 damage** on your next damaging ability. |
| 👟 Haste | **+2 Movement** next turn. |
| 🔷 Charge | **+3 ultimate charge** (nearly ready). |
| 🛡️ Ward | Block the next **3 damage**. |

*Optional tuning knob: shards can scale up later in the match (e.g. ❤️ heals more) to accelerate the endgame.*

**Elevation** (a Dofus hallmark) is planned as a **later milestone** — 2–3 height tiers that affect range/LoS and add visual depth. Core maps ship flat-with-obstacles first.

---

## 8. Art & Presentation ⭐⭐ (heavy focus)

**Direction: stylized 3D with a fixed tactical camera.** Flat-ish cel/toon shading keeps it readable and cheap, while real 3D delivers the "everything looks 3D" requirement directly.

### Camera
- Fixed isometric/perspective tilt (~45° pitch) — Dofus/FF-Tactics feel.
- Subtle zoom/pan to follow the action; **camera shake** on impacts; slow drift to frame ultimates.

### Movement
- **Smooth grid-to-grid interpolation** with easing — no teleporting.
- Walk/run/idle cycles, **facing** the target, footsteps.
- Characters **step up/down** elevation and **walk behind obstacles** (automatic occlusion in 3D).

### Spell effects (the "wow" layer)
Because it's turn-based, only one action happens at a time — so we can afford **heavy juice**:
- **Cast anticipation:** character wind-up (recoil, glowing hands, rune circle).
- **Projectiles:** arcs with scale-in-perspective, motion trails, glow.
- **Impacts:** explosions, sparks, frost bloom, smoke; **hit-stop / freeze-frame** on big hits.
- **Ground decals:** burn marks, ice patches, shadow pools that persist a few turns.
- **Screen-space FX:** bloom, subtle chromatic aberration on ults, vignette when low HP.
- **Dynamic lighting + real shadows** ground the scene in 3D.

### Visual identity
- Bold, readable silhouettes; strong color coding per class (fire = warm, ice = cool, shadow = dark).
- One tile ≈ 96 px equivalent on desktop; UI scales to mobile.

### Spell VFX bible (per ability)
Concrete visual targets — every cast is a "moment."

**🔥 Pyra — fire (warm palette, embers, bloom)**
- *Basic attack:* small fire bolt, short orange trail, brief ember burst on hit.
- *Fireball:* hand glow → lobbed arcing projectile with smoke trail → impact: fire bloom + sparks + scorch decal.
- *Flame Dash:* character streaks in a line, leaving a fading flame trail; enemies crossed flare up.
- *Ember Shield:* translucent orange barrier with floating embers; cracks, then shatters when it blocks.
- *Inferno (ult):* screen dims, rune circle under caster, piercing beam with a chromatic-aberration kick and a lingering scorched line.

**❄️ Warden — ice (cool palette, crystals, haze)**
- *Basic attack:* short ice dart, frost puff on hit.
- *Ice Shard:* sharp shard with glitter trail → impact: ice splinter + frost tint on the slowed target.
- *Frozen Wall:* crystalline wall rises from the ground with a dust puff; cracks as it takes hits, shatters at 0 HP.
- *Glide:* ice sheen underfoot; quick skate animation.
- *Blizzard (ult):* cool color-grade + vignette, swirling snow, enemies flash blue and frost over when rooted.

**🗡️ Shade — shadow (dark palette, smoke, negative space)**
- *Basic attack:* quick dagger flick with a faint shadow streak.
- *Backstab:* brief vanish/ghost afterimage, then a dark slash with hit-stop.
- *Shadow Step:* dissolve into smoke at origin, reform at destination with a wisp burst.
- *Smoke Bomb:* thick black-purple plume fills tiles and occludes vision; dissipates over 2 turns.
- *Assassinate (ult):* screen dims to near-black, red glint, single strike with heavy hit-stop and a shockwave.

**Shared juice**
- Hits: screen shake scaled to damage; floating damage numbers.
- Death: hero dissolves into class-colored sigils that drift upward; brief slow-mo.
- Power-ups: glowing pickup, particle trail to the hero, HUD icon flash.

---

## 9. Balance & Pacing Notes

- **Soft matchup triangle:** Pyra out-ranges Warden, Warden walls off Shade, Shade bursts Pyra up close.
- **Ultimate cadence:** ~1–2 ults per hero per round.
- **Anti-turtle:** Sigil Shards and ult charge (earned by dealing damage) both reward aggression and map control.
- `Move` values are raised for big maps — tune so crossing the map takes ~3–4 turns (not 10).
- All numbers are hypotheses for the prototype.

---

## 10. Artificial Intelligence

Bots score legal (move + act) combos with a simple utility, and pathfind with **A\*** across the grid:

1. Take lethal damage if possible.
2. Deal any damage.
3. Contest high-value Sigil Shards (center spawns first).
4. Use defensive ability when about to be hit.
5. Approach the enemy (shortest safe path).

---

## 11. Game Modes (identical rules everywhere)

| Mode | Description |
|------|-------------|
| **vs AI** | Duel a bot; your avatar and cosmetics carry over. |
| **Local (hot-seat)** | Two players pass the same device. |
| **Online live** | 1v1 with the 30s turn timer; avatars shown. |
| **Online async** *(stretch)* | Chess-by-mail; nearly free because turns are discrete. |

---

## 12. Audio

- Per-ability sounds, turn tick, low-HP heartbeat, ult fanfare, victory sting.
- Ambient map audio + footsteps sell the 3D feel.
- Music optional at launch; audio is a polish layer, not a blocker.

---

## 13. Tech Recommendation ⭐

**Godot 4 (3D), fixed camera.**

Why 3D instead of 2.5D pre-rendered sprites:
- **"Everything looks 3D" is free** — it *is* 3D (smooth movement, lighting, particles, camera).
- **Personalization is far easier** — swap hair/clothing meshes + recolor materials, rather than re-rendering thousands of sprite frames per combination.
- **Exports to desktop, mobile, and web** from one codebase.

> *Decision: **real-time stylized 3D** (confirmed). 2.5D pre-rendered sprites are noted only as a fallback — they make personalization and camera FX much harder.*

**Art pipeline:** Blender → Godot (modular humanoid rig, hair/clothing attachments, toon shader).

---

## 14. Build Roadmap (each step is shippable)

1. **Prototype** — grid, move, basic attack, elimination. *Gate: is the loop fun?*
2. **Movement & feel** — smooth interpolation, facing, walk cycles, camera follow/shake.
3. **Pyra kit** — 3 abilities + ult, cooldowns, charge meter, first spell VFX.
4. **AI opponent** — A* pathfinding + utility; playable single-player.
5. **Warden + Shade** — three-class roster.
6. **Character creator** — body, hair/color, outfit/color, name, gender, slots.
7. **Dofus-scale maps** — 2–3 themed maps, obstacles, LoS, Sigil Shard spawns.
8. **VFX polish pass** — projectiles, impacts, decals, screen-space FX, ult cinematics.
9. **Local hot-seat** — pass-the-device.
10. **Online live** (async later) — matchmaking + avatar sync.
11. **Mobile port** — touch controls + responsive UI.

---

## 15. Future Expansion (post-launch)

- **Elevation tiers** and more map hazards.
- More classes + a **draft/ban** phase.
- **Team mode (3v3)** — single-hero rules scale to squads.
- More customization (outfits, pets, emotes, spell *skins* with alternate VFX).
- Ranked ladder, seasons, cosmetics shop.

---

## 16. Open Questions (decide later)

1. **Theme:** fantasy (mages/duelists) is assumed; confirm vs. sci-fi/abstract.
2. **Sigil Shard balance:** confirm spawn cadence and effect values — and whether late shards should scale up.
3. **Elevation:** ship in core maps or defer to a later milestone?
4. **Single-player content:** short campaign vs. pure skirmish?
5. **Monetization:** free + cosmetics, one-time purchase, or free?

---

*Living document — edit freely; every number is a hypothesis to test in the prototype.*
