# 10 — UI / UX

> **Doc version:** 0.4.0 · **Status:** Draft · **Last updated:** 2026-12-12

## 1. Principles

- **Show, don't hide math:** hovering any target shows the exact damage, shield absorption and kill/no-kill before confirming.
- **Two clicks max** for any action (select ability → click target).
- **Movement can be undone** (`Z`) until you use a Swift, an action or `End turn`. Walking never reveals or collects
  anything, so undo is always safe: `MatchController` restores a copy of the state.
- Desktop first (mouse + keyboard), layouts designed to scale to touch.

## 2. Screen flow

```
Boot → Title → Main menu
  ├─ Play ─► Mode select (Tutorial | vs AI | Local | Online async | Online live*) ─► Character & class select ─► Map select/random ─► Match ─► Results ─► (rematch | menu)
  ├─ Characters ─► Slots ─► Creator
  ├─ Replays*
  ├─ Settings (Audio, Display, Gameplay, Accessibility, Controls, Language)
  └─ Quit
* later milestones
```

## 3. Match HUD

```
┌───────────────────────────────────────────────────────────────┐
│ [P1 portrait] HP ██████░░ 14/18  🛡3  ◆◆◇ stacks   R1  ●○ │ ○○  [P2 …]│
│                    Turn: P1  ⏱ 0:24 (+0:60)                    │
│                                                               │
│                         (board)                               │
│                                                               │
│ [Move 3/4]  [Q basic] [W ability] [E ability] [R ult ▰▰▰▰▱▱]  [⚡ Swift: SPACE] [End turn] │
└───────────────────────────────────────────────────────────────┘
```

- Top: both players' HP bars, shield value, Sigil stacks, round score (eliminations), timer + reserve.
- Bottom: ability bar with cooldown numbers, Swift slot highlighted, ult charge (6 segments), End turn.
- Event log (toggle, `L`): text history of the last 20 events.
- Hover a unit: tooltip with statuses (slow, root, power), cooldowns of the enemy (public info).

## 4. Board feedback

| State | Visual |
|-------|--------|
| Reachable tiles | Blue fill; number of tiles left on hover |
| Path preview | Dotted line + footprints |
| Ability range | Orange fill; tiles without LoS hatched grey |
| AoE / line | Red fill on affected tiles |
| Enemy threat (hold `Alt`) | Red outline of all tiles the enemy can hit next turn |
| Shard beam | Light pillar + icon + "lands next turn" label |
| Standing on a shard | "Collected if you end your turn here" label |
| Sigil Burn (RT ≥ 12) | HUD warning with the HP lost next turn |
| Push preview | Ghost of the target at the landing tile + collision icon |

## 5. Controls (desktop)

| Action | Mouse | Keyboard |
|--------|-------|----------|
| Move | Click tile | — |
| Basic attack / abilities / ult | Click button | `Q` `W` `E` `R` (`1` `2` `3` `4` alt.) |
| Swift ability | Click ⚡ button | `Space` |
| Confirm target | Click | `Enter` |
| Cancel | Right-click | `Esc` |
| Undo move | Button | `Z` |
| End turn | Button | `Tab` (hold 0.3 s to avoid accidents) |
| Rotate camera | — | `A` / `D` (90°) |
| Zoom | Wheel | `+` / `-` |
| Threat view | — | hold `Alt` |
| Fast animations | Settings | `F` toggle |
| 3D quality (low, medium, high) | Main menu | — |
| Tactical mode: board without decoration | — | `T` |
| Change view: 3D, isometric graybox, graybox from above | — | `V` |
| Debug panel (graybox) | — | `F3` |

All rebindable. Touch (later): tap = select, tap again = confirm, long-press = info.

## 6. Tutorial (5 short duels, ~2 min each)

1. **Move & attack** (Kael vs dummy): move, basic attack, end turn.
2. **Abilities & cooldowns** (Kael): Shield Bash into a rock, Iron Skin.
3. **Swift** (Shade): Shadow Step → Backstab combo.
4. **Line of sight & range** (Pyra vs Warden bot): use pillars, minimum range.
5. **Shards & ultimates** (any class vs Apprentice bot): grab the center, see stacks, fire the ult.

Skippable; each step unlocks a cosmetic accessory color (no gameplay reward).

## 7. Results screen

Winner pose with the full avatar, match stats (damage, shards taken, ults used, turns), replay
button, rematch, back to menu. No currency popups, no "come back tomorrow".

## 8. Accessibility

- Colorblind modes (deuteranopia, protanopia, tritanopia) — gameplay colors swap; shapes already differ.
- Text size 100–150%, UI scale 80–130%.
- Reduce motion: no camera shake, no chromatic aberration, softer hit-stop.
- Turn timer option in local/AI modes: off / 30 s / 60 s.
- Full keyboard play; screen-reader-friendly event log (later).

## 9. Localization

- All strings in Godot translation files (`.csv` → `.translation`), keys like `UI_END_TURN`.
- Launch: **English, French**. Then Spanish, Portuguese (BR), Arabic (RTL test early).
