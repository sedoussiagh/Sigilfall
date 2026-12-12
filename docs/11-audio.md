# 11 — Audio

> **Doc version:** 0.3.0 · **Status:** Draft · **Last updated:** 2026-12-12

## 1. Goals

Audio sells impact and the 3D space. It's a polish layer: **never blocks a milestone**, but
the vertical slice (M2) must have placeholder sounds for every event.

## 2. Buses (Godot AudioServer)

| Bus | Content | Default |
|-----|---------|---------|
| Master | — | 100% |
| Music | Menu, match themes | 60% |
| SFX | Abilities, impacts, footsteps | 90% |
| UI | Clicks, hovers, timer tick | 70% |
| Ambience | Map loops | 50% |

Sidechain: SFX ducks Music by −4 dB during ultimates.

## 3. Sound list

### Shared
- `ui_hover`, `ui_click`, `ui_confirm`, `ui_cancel`, `ui_error`
- `turn_start_you`, `turn_start_enemy`, `timer_tick` (last 5 s), `timer_reserve_start`
- `step_<surface>` (stone, snow, grass, wood) ×4 variations
- `hit_light`, `hit_heavy`, `shield_gain`, `shield_hit`, `shield_break`, `shield_expire`
- `shard_beam`, `shard_land`, `shard_pickup_<type>`, `sigil_stack_gain` (pitch rises per stack)
- `low_hp_heartbeat` (≤ 25% HP), `elimination`, `round_win`, `round_lose`, `match_victory`, `match_defeat`

### Per class (each: cast + travel + impact where relevant)
- **Pyra:** `pyra_basic`, `pyra_fireball`, `pyra_flame_dash`, `pyra_ember_shield`, `pyra_inferno`
- **Warden:** `warden_basic`, `warden_ice_shard`, `warden_wall_rise`, `warden_wall_crack`, `warden_wall_shatter`, `warden_glide`, `warden_blizzard`
- **Shade:** `shade_basic`, `shade_backstab`, `shade_step_out`, `shade_step_in`, `shade_smoke`, `shade_assassinate`
- **Kael:** `kael_basic`, `kael_bash`, `kael_collision`, `kael_rush`, `kael_iron_skin`, `kael_earthbreaker`

### Ambience
- Sunken Temple: dripping water, distant wind chimes.
- Frozen Pass: wind, creaking ice.
- Ashen Ruins: crackling embers, distant rumble.

## 4. Music

- Menu theme, 1 match theme per map with **2 intensity layers** (calm → intense when any unit ≤ 50% HP or in round 3).
- Victory / defeat stings (3–5 s).
- Launch can ship with 2–3 tracks; licensed or commissioned (budget item, see [14](14-assessment.md)).

## 5. Implementation

- `Audio` autoload: `Audio.play(id, position := null)`; ids map to `AudioStreamRandomizer` resources (pitch ±5%, volume ±2 dB) in `game/assets/audio/`.
- 3D sounds use `AudioStreamPlayer3D` placed at the unit; UI sounds are 2D.
- Max 12 simultaneous SFX voices; priority: ult > impact > cast > footstep.
- Formats: `.ogg` for music/ambience, `.wav` for short SFX.
- Placeholder sources for M0–M2: free CC0 libraries (track licenses in `game/assets/audio/LICENSES.md`).
