# 10 — UI / UX

> **Doc version:** 0.10.0 · **Status:** Draft · **Last updated:** 2026-12-13

## 1. Principles

- **Show, don't hide math:** hovering any target shows the lowest and highest damage, shield absorption and kill/no-kill before confirming.
- **Two clicks max** for any action (select ability → click target).
- **A step can't be taken back.** The path, the steps left and the fire damage on the way are shown before the click.
- **Nothing to dismiss:** the turn change is a short message ("Player 2, your turn!", about 1 s). The player can act at once.
- Desktop first (mouse + keyboard), layouts designed to scale to touch.

- **One player per window.** It obeys and shows the spells of its own player only, always on the left.

## 2. Screen flow

```
Boot → Launch screen
  ├─ hero + name ─► Play (against the computer) ─► Match ─► Results ─► (rematch | launch screen)
  │             └─► With a friend: create (code) | join ─► Match
  ├─ Watch the last match, How to play, Settings, Quit
  └─ * Tutorial, map choice, online, character slots and creator
* later milestones
```

### Launch screen

- **Center:** the chosen hero in 3D on a pedestal. Turns with the mouse, `◀` `▶` or the arrow keys; a click makes it show off a spell.
- **Left:** specialty, name, two sentences, HP and tiles per turn, strengths out of 5.
- **Right:** the two styles, each with one sentence and the icons of its two spells; then the 6 spells. The one under the mouse is explained below. The two spells of the style have a gold edge. The style is kept for each hero.
- **Bottom,** one strip read from left to right:
  - the maps: a small drawing of each, and `?` for a random one. The choice is kept for the rematch and for the next time. With a friend, the one who creates the match chooses the map;
  - eight places for the heroes: an animated portrait for each, then dark figures for the four to come. The chosen one rises and shines;
  - player name (3 to 16 characters, [04](04-character-creator.md) §4), required to start, kept for the next time; then the start.
- **Color:** the light, the air and the start button take the color of the chosen hero.
- **Settings:** language, animation speed, 3D quality, window or full screen, decorated or tactical board, turn timer. Saved at once.

### Start of a round

Both players choose their start tile at the same time. Each sees only their own hero move; the status line says who is still choosing. Both heroes take their place together.

## 3. Match HUD

```
┌──────┬──────────────────────────────────────────────┐
│avatar│   [Ada   ●○]  ( Round 1 )  [○○    Bob]        │
│█████░│   Ada to play (24 · Turn 3) next shard: turn 5│
│216 🛡40├─────────────────────────────────────────────┤
│ 6 AP │ [Slowed 1]                                   │
│ 4 MP │ [Sigil +10]                                  │
│ [Q]  │                                              │
│ [W]  │                  (board)      ┌ Bob · Shade ┐ │
│ [E]  │                            (B)│ 117 / 260   │ │
│ [S]  │                               │ 🛡40 6AP 5MP│ │
│[Spc] │                               └─────────────┘ │
│ [R]  │                                              │
│ End  │                                              │
│ » ⇄ ☰│                                              │
└──────┴──────────────────────────────────────────────┘
```

- **Top bar:** a medallion with the seconds left (a gold ring empties around them), the round and the turn. On each side, a plate per player:
  name, hero, and one gem per round won. The plate of the active player lights up in their color. Under them, what happens now (and the time in reserve), and the next shard or Sigil Burn.
- **Material:** carved stone plates with a metal rim, lit from the top left like the board (`Relief`). A button that is chosen sinks and turns gold. Points are glass: AP a yellow star, MP a green tilted square like a tile; the score gems,
  HP a glass tube (`Gauge`) where the HP just lost stay pale for a moment.
- **One column for my hero**: animated portrait, HP, shield, AP, MP, 6 spells, end turn. Thin by default; `C` or `»` makes it wide
  (name, HP out of the maximum, names of the spells). `X` or `⇄` puts it on the other side. Both choices are kept, also in the settings.
- **Colors:** HP blood red, AP yellow, MP green, shield blue. The same on the board. Each number has its unit written next to it.
- **Spells:** one icon each, with cost and turns to wait over a grey icon; no key on the icon. Under the mouse, or while the spell is aimed: a card with the name and its key, tags for cost, range and wait, the effect with damage numbers in red, shield in blue and healing in green, then the critical chance; the AP it costs blink. While aiming, a line under the board gives the key, the name and how to cancel (right click or Esc).
  The aimed spell turns gold with a dark icon and a shadow.
- **Portrait:** plays the spells, hits and falls of the hero; flashes red at 30% HP or less.
- **Enemy:** HP bar over the hero at all times. The mouse over the enemy shows HP, shield, AP and MP (those of their next turn if it isn't their turn).
- **Log** (`L`) and **controls** (`H`): hidden at first, on the side away from the column.
- Same order and position of the spells for every class: muscle memory transfers.
- Before the first turn, the heroes are already on the board. A click on a highlighted tile moves yours, as often as you like; "Ready" (the End turn button) confirms.

- **Bonus between rounds:** three cards in the middle (click, or `1` `2` `3`), with the seconds left. The winner of the round also sees what the other took.
  Each player's bonuses (◆) stay beside the column, and on the enemy card.

## 4. Board feedback

| State | Visual |
|-------|--------|
| Reachable tiles | Green fill, the color of MP; number of tiles left on hover |
| Mouse over the enemy | Green fill with a frame on the tiles it can walk to (on its next turn if it isn't its turn), in place of yours. Not while aiming a spell |
| Path preview | Dotted line + footprints, fire damage and shards on the way |
| Heroes | Player name in the team color, above the health bar |
| Ability range | Orange fill; tiles without LoS hatched grey |
| AoE / line | Red fill on affected tiles |
| Fire | Flames and orange tile |
| Ice wall | Crystals, HP left, one dot per turn left in the color of its owner; cracked once hit |
| Barrel, pillar, slab | Under the mouse: what it does, and the tiles of the explosion in red. While aiming or walking: every tile an explosion, a falling pillar or a slab would touch, in red |
| Aiming a wall | The first click chooses a tile, the second its neighbor; cancel goes back one step |
| Smoke, shadow | Violet smoke on its tiles; dark see-through copy of Shade. One dot per turn left |
| Comet waiting | Red frame on its 9 tiles, its damage, the comet in the sky |
| Enemy threat (hold `Alt`) | Red outline of all tiles the enemy can hit next turn |
| Shard beam | Light pillar + icon + "lands next turn" label |
| Sigil Burn (RT ≥ 12) | HUD warning with the HP lost next turn |
| Critical hit | Big gold "CRITICAL -51", longer on screen; also in the log |
| Push preview | Ghost of the target at the landing tile + collision icon |

## 5. Controls (desktop)

| Action | Mouse | Keyboard |
|--------|-------|----------|
| Move | Click tile | — |
| Basic attack, 3 spells | Click button | `Q` `W` `E` `S` (`1` to `4` alt.) |
| Mobility spell, ultimate | Click button | `Space`, `R` (`5`, `6` alt.) |
| Confirm target | Click | `Enter` |
| Cancel | Right-click | `Esc` |
| End turn, Ready | Button | `Tab` (hold 0.3 s to avoid accidents) |
| Rotate camera | — | `A` / `D` (90°) |
| Zoom: whole board, duel (default), near | Wheel | `+` / `-` |
| Threat view | — | hold `Alt` |
| Column wide or thin, other side | `»` `⇄` in the column | `C`, `X` |
| Log, controls | Buttons in the column | `L`, `H` |
| Animation speed, 3D quality | Settings | — |
| Turn the hero (launch screen) | Drag, `◀` `▶` | Left / right arrows |
| Tactical mode: board without decoration | — | `T` |
| Change view: 3D, isometric graybox, graybox from above | — | `V` |
| Debug panel (graybox) | — | `F3` |

All rebindable. Touch (later): tap = select, tap again = confirm, long-press = info.

## 6. Tutorial (5 short duels, ~2 min each)

1. **Move & attack** (Kael vs dummy): move, basic attack, end turn.
2. **Abilities & cooldowns** (Kael): Shield Bash into a rock, Iron Skin.
3. **Action points and combos** (Shade): Shadow Step → Backstab, keep 2 AP for later.
4. **Line of sight & range** (Pyra vs Warden bot): use pillars, minimum range.
5. **Shards & ultimates** (any class vs Apprentice bot): walk over one, see stacks, fire the ult.

Skippable; each step unlocks a cosmetic accessory color (no gameplay reward).

## 7. Results screen

The camera goes to the winner, who raises their weapon. On the right: victory or defeat, the score, and for each player damage taken, hardest blow,
critical hits, shards taken, damage done by the scenery. Under the score, how close it was: "You were 14 HP short" (the HP the winner had left).
Then the report of this window's player (of the winner when both are watched): damage given per spell as bars, the rest as "Scenery and effects",
then damage given, best turn and shards taken against the average of the earlier matches with this hero (▲ above, ▼ below, = level),
kept on this computer only (`user://records.cfg`, `HeroRecords`). Then the hero for the rematch (any hero and style, the one played first;
with a friend, each window chooses its own) and rematch and menu. "Reduce motion": no camera move.

Before the first turn, each hero is presented for 2 seconds. Any key or click skips it, and a rematch doesn't show it again. No currency popups, no "come back tomorrow".

## 8. Accessibility

- Colorblind modes (deuteranopia, protanopia, tritanopia) — gameplay colors swap; shapes already differ.
- Text size 100–150%, UI scale 80–130%.
- Reduce motion (done, in the settings): no camera shake, no close-up on the final blow, shorter stops.
- Turn timer option in local/AI modes: off / 45 s / 90 s.
- Full keyboard play; screen-reader-friendly event log (later).

## 9. Localization

- All strings in Godot translation files (`.csv` → `.translation`), keys like `UI_END_TURN`.
- Launch: **English, French**. Then Spanish, Portuguese (BR), Arabic (RTL test early).
