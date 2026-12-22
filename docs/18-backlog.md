# 18 — Backlog

> **Doc version:** 0.9.0 · **Status:** Draft · **Last updated:** 2026-12-12

Every open task. Each `##` is a milestone card and each `###` a task card on the
[project board](https://github.com/users/sedoussiagh/projects/5). Finished tasks are in [16](16-m0-tasks.md) and [17](17-m2-tasks.md).

## How it works

1. The owner moves the cards they want to **Ready**.
2. `/next-task` takes the Ready card with the highest priority whose `After` tasks are done, builds it, tests it, commits it and
   moves it to **In review**. One card per call. On push, GitHub closes it and moves it to **Done**.

- **Priority:** P0 = first, other tasks wait for it. P1 = needed to finish the milestone. P2 = useful, can wait.
- **Size:** XS to XL, compared with each other. L and XL may need several sessions.
- **Proposed rulings:** answers to rule questions the docs leave open. Moving the card to Ready accepts them; to change one, edit the card first.
- **human:** needs people, not code. `/next-task` skips these cards.
- This file and the cards hold the same text. `node tools/backlog.mjs --update M1-01` copies a section to its card.

---

## M0 — Graybox

The rules engine and a first playable duel. The code is finished (doc 16); only the playtest is left.

**Gate:** at least 7 of 10 matches rated fun 4/5 or more, median length 15–25 min.

### M0-17 Playtest
P0 · M · After: — · human

Find out if the duel is fun before spending months on art. Everything else assumes the answer is yes.

**Steps**
- [x] Action points, richer kits for Pyra and Kael, no undo, no click between turns
- [x] Form to fill in: `docs/playtests/M0.md`
- [ ] 10 matches with at least 3 different people
- [ ] Write the conclusions: spells nobody uses, confusing rules, boring moments
- [ ] Turn each problem found into a card

**Read:** doc 13 (M0)

**Accept**
- At least 7 matches of 10 rated 4/5 or more, median length 15–25 min, no rule still confusing after one match

---

## M1 — Full rules & balance

Four playable classes, an opponent played by the computer, and two more maps, with placeholder graphics.

**Gate:** all matchups 40–60% between bots; humans enjoy all 4 classes.
**Estimate:** 6–8 weeks.

### M1-01 Warden: Chill, Ice Dart and Frost Ward
P0 · S · After: —

First part of Warden, the control class. Chill is their signature: three marks and the enemy can't walk.

**Steps**
- [x] Status `chill` on units: saved, copied, part of the state hash
- [x] Ice Dart (basic): 17–23 damage and 1 Chill
- [x] Frost Ward: shield 40; if an attack breaks it, 2 Chill to the attacker
- [x] Event and log line when Chill is gained and when it turns into a root
- [x] Chill marks in the player panel and next to the unit
- [x] Rulings in doc 15 §7–8

**Rulings** (doc 15)
- Chill stays until it reaches 3 or the round ends. At 3 or more, at the start of their turn: root for that turn, Chill back to 0, any excess is lost.
- Chill does nothing to a Frozen Wall.
- Frost Ward gives Chill at any distance. "Attack" has the same meaning as for Ember Shield.

**Read:** doc 02 (Warden), doc 15 §5, §7, §8

**Accept**
- 3 Ice Darts root the enemy for exactly one turn, then Chill is 0
- Fire or a comet breaking Frost Ward gives no Chill

### M1-02 Warden: Frozen Wall and Shatter
P0 · M · After: M1-01

Warden changes the map: a wall protects, blocks a path or a shot, then explodes on whoever stands next to it.

**Steps**
- [x] Targeting `tile_pair`: choose a first tile, then its neighbor, with the mouse (no spell aims at tiles with the keyboard yet)
- [x] Op `raise_wall`: 2 tiles, 30 HP each, 3 turns
- [x] Targeting `own_wall` and op `shatter_wall`: 44–56 damage and 1 Chill
- [x] Walls can be targeted and destroyed by the enemy, with their HP shown
- [x] Walls drawn in the three views, with the turns left
- [x] Rulings in doc 15 §8–9

**Rulings** (doc 15)
- Raising a wall on a burning tile puts the fire out. A comet still lands there, but doesn't hurt the wall.
- Shatter needs no line of sight and destroys only the chosen tile. It hits the enemy if next to that tile (4 directions).
- Shatter is legal without an enemy nearby, to reopen a path. Sigil stacks and Power apply to its damage.

**Read:** doc 02 (Warden), doc 15 §3–6, §8, doc 07 §4 and §6

**Accept**
- A wall blocks walking, dashes and line of sight, and a push into it counts as a collision
- It disappears at the start of Warden's 3rd next turn
- Inferno destroys it; Fireball damages it

### M1-03 Warden: Glide, Blizzard, playable
P0 · M · After: M1-02

Last two spells, then Warden can be chosen in the menu.

**Steps**
- [x] Op `slide` for Glide
- [x] Blizzard (ultimate): 44–56 damage within 3 tiles and root
- [x] Warden in the menu, with names and descriptions of the 6 abilities in English and French
- [x] Simple placeholder look in the 3D view and the two graybox views
- [x] Full match by random bots and by `GreedyBot`, without errors
- [x] Warden in the replay and fuzz tests

**Rulings** (doc 15)
- Glide goes straight until the tile before an obstacle, a wall, a unit, a chasm or the edge. Illegal if it can't move by one tile.
- Like other dashes: flies over fire, burns on the landing tile, not allowed while rooted.
- Blizzard needs no line of sight and ignores grass and smoke.

**Read:** doc 02 (Warden), doc 15 §6, §7, §9, doc 10 §3–5

**Accept**
- A full match Warden vs Pyra and Warden vs Kael can be played with the mouse
- 100 random matches with Warden end without an illegal state

### M1-04 Warden: placeholder 3D outfit and effects
P1 · M · After: M1-03

Same level of finish as Pyra and Kael today: recognizable, not final.

**Steps**
- [x] Outfit and staff or shield made by the Blender script, on the shared skeleton
- [x] Cast animations chosen for the 6 abilities
- [x] Ice wall that rises, cracks when hit and shatters
- [x] Simple effects: ice dart, ward, slide trail, blizzard circle

**Read:** doc 05 §4, §6–7, doc 06 §3–9

**Accept**
- Warden can't be confused with Pyra or Kael at the default zoom
- Triangle budget of doc 05 §6 respected, frame rate not lower than before by more than 10%

### M1-05 Shade: shadow, Shadow Step and Swap
P0 · M · After: —

Shade leaves a shadow behind and attacks from two places. The shadow is the base of all their combos.

**Steps**
- [x] Shadow in the state: tile and turns left, saved, copied, part of the state hash
- [x] Targeting `free_tile` and op `teleport` with `leave_shadow`
- [x] Targeting `own_shadow` and op `swap_shadow`
- [x] Shadow drawn in the three views, with the turns left
- [x] Rulings in doc 15 §8–9

**Rulings** (doc 15)
- The shadow appears on the tile Shade leaves. One at a time: a new one replaces it. It lasts 2 enemy turns.
- It blocks nothing, can't be targeted, and both players see it.
- Swap exchanges the two places at any distance; the shadow keeps its turns left. Illegal if its tile holds a unit or a wall.
- Teleports are allowed while rooted. Arriving on a burning tile hurts, as for a dash.

**Read:** doc 02 (Shade), doc 15 §2, §4, §7, §9

**Accept**
- Shadow Step then Swap brings Shade back to the start tile, with the shadow on the other one
- Shadow Step crosses obstacles and chasms but never lands on them

### M1-06 Shade: Smoke Bomb
P0 · S · After: M1-05

Smoke cuts lines of sight and protects Shade: the answer to ranged classes.

**Steps**
- [x] Op `create_smoke`: 3×3 around Shade for 2 turns
- [x] −20 damage for Shade inside their own smoke
- [x] Damage preview takes the smoke into account
- [x] Smoke drawn in the three views, units inside stay readable

**Read:** doc 02 (Shade), doc 15 §3, §5, §8

**Accept**
- Pyra can't aim Fire Bolt at Shade through the smoke, but a comet still works
- The reduction never brings damage below 0 and helps nobody else

### M1-07 Shade: Dagger, Backstab, Assassinate, playable
P0 · M · After: M1-06

The damage spells, then Shade can be chosen in the menu.

**Steps**
- [x] Dagger (basic), and Backstab with +30 near the shadow
- [x] Assassinate (ultimate): 62–78 damage, 106–134 if the enemy is at 40% HP or less
- [x] The preview shows the bonus before the click
- [x] Shade in the menu, texts in English and French, simple placeholder look in all views
- [x] Full matches by bots, replay and fuzz tests

**Rulings** (doc 15)
- Backstab's bonus counts if the enemy is on the shadow's tile or next to it (4 directions), checked when the spell hits.

**Read:** doc 02 (Shade), doc 15 §5, §9, doc 10 §3–5

**Accept**
- A full match with Shade against each other class can be played with the mouse
- At exactly 40% HP Assassinate deals 120 on average; just above, 70

### M1-08 Shade: placeholder 3D outfit and effects
P1 · M · After: M1-07

Same level of finish as the other classes today.

**Steps**
- [x] Hood, daggers and outfit made by the Blender script, on the shared skeleton
- [x] Cast animations chosen for the 6 abilities
- [x] Shadow: dark transparent copy of the hero
- [x] Simple effects: disappear and appear, smoke, strike from behind

**Read:** doc 05 §4, §6–7, doc 06 §3–9

**Accept**
- Shade and the shadow can't be confused with each other
- Triangle budget respected, frame rate not lower than before by more than 10%

### M1-09 Computer opponent: the brain
P2 · L · After: —

Today's test bot plans its own turn but ignores the answer. This one looks at what the enemy can do next, so it fears comets and traps.

**Steps**
- [ ] Score of doc 08 §3, with the weights of `game/data/ai/personalities.json`
- [ ] Enemy's best damage next turn taken into account
- [ ] Value of shards, of kept AP, of fire and comets
- [ ] Three personalities: aggressive, shard-hunter, cautious
- [ ] Computation spread over frames or in a thread: the game never freezes
- [ ] Balance runner can use this bot

**Read:** doc 08, doc 07 §4 and §7

**Accept**
- The 4 tests of doc 08 §9 pass, turn computed in less than 300 ms
- It wins at least 65% of 100 matches against `GreedyBot`

### M1-10 Play against the computer
P1 · M · After: M1-09

A solo mode: also the easiest way to test the game alone.

**Steps**
- [x] Play button on the launch screen, against the simple bot (M2-09)
- [x] Level choice: Apprentice, Duelist, Master (under PLAY, kept for next time)
- [x] Mistakes and noise by level (doc 08 §5, `game/ai/bot_level.gd`)
- [x] Waiting time before each action
- [x] Player input blocked during the computer's turn
- [x] Texts in English and French
- [x] Measured with `tools/balance/tournament.sh -l apprentice:master`

**Read:** doc 08 §5 and §7, doc 10 §2–3

**Accept**
- A full match against each level can be played, then a rematch
- Master beats Apprentice in at least 80% of 50 matches

**Measured (2026-12-13), not reached yet:** Master beats Apprentice in 65% of 792 matches (all duels), 69% of 144
with the same hero on both sides; 74% with a weaker Apprentice (±50%, 30% mistakes). The owner decides: weaker
Apprentice, or a lower target.

### M1-11 Balance report for the 4 classes
P2 · S · After: M1-03, M1-07

Measures only: no number changes without the owner's decision.

**Steps**
- [ ] All pairs of classes on every map, results in `tools/balance/results/*.csv`
- [ ] Win rates, first player's wins, turns per round, use of each ability
- [ ] Short summary in doc 14 with the two or three largest problems

**Read:** doc 08 §8, `tools/balance/README.md`

**Accept**
- One command gives the full table, and the same seed gives the same result

### M1-12 Map: Frozen Pass (graybox)
P1 · S · After: —

Two corridors split by a frozen lake, with tall grass on the sides. Good for Warden walls and Shade ambushes.

**Steps**
- [x] `frozen_pass.map.json`, 17×13
- [x] Every rule of doc 03 §5 checked by a test that runs on all maps
- [x] Bot matches on the map, first player's win rate noted

**Read:** doc 03 §2 and §5–7

**Accept**
- The map test passes and 40 bot matches finish

### M1-13 Map: Ashen Ruins (graybox)
P1 · S · After: —

Tight corners, many obstacles, short sightlines. Good for Kael and Shade.

**Steps**
- [x] `ashen_ruins.map.json`, 17×13
- [x] Every rule of doc 03 §5 checked by the map test
- [x] Bot matches on the map, first player's win rate noted

**Read:** doc 03 §2 and §5–7

**Accept**
- The map test passes and 40 bot matches finish

### M1-14 Choose the map in the menu
P1 · S · After: M1-12

**Steps**
- [x] Map choice in the menu, with a small preview and "random" (drawn by the match seed; the host chooses when playing with a friend)
- [x] The 3D view shows any map, with the temple pieces until each map has its own
- [x] The choice is kept for the rematch and saved in the replay

**Read:** doc 10 §2, doc 03 §7, doc 07 §8

**Accept**
- Each map can be played in the three views, and its replay gives the same result

### M1-15 Playtest with 4 classes
P1 · M · After: M1-03, M1-07 · human

**Steps**
- [ ] 12 matches, every pair of different classes at least twice
- [ ] Same questions as in `docs/playtests/M0.md`, in a new `docs/playtests/M1.md`
- [ ] For each class: the favorite spell, and the one never used

**Read:** doc 02 (checklist for a fun kit)

**Accept**
- Every class is somebody's favorite, and none is called boring by most players

### M1-16 Bigger numbers
P0 · S · After: —

Damage of 3 or 4 looks weak. Everything about health is multiplied by 10: a hit now shows 30 or 40.

**Steps**
- [x] HP, damage, shields, heals, Power, Sigil stacks and Sigil Burn ×10, in `game/data/` and in the rules
- [x] Steps, ranges and action points don't change
- [x] Texts, docs 02, 03 and 15, tests and saved situations
- [x] Bots give the same results as before

**Read:** doc 02, doc 03 §4, doc 15 §5

**Accept**
- Every damage shown is a multiple of 10, and no fight lasts longer or shorter than before

### M1-17 Shards anywhere, taken on the way
P0 · M · After: —

Shards always fell in the same places, mostly the center, and taking one meant ending the turn on it. Now they fall anywhere and walking over one is enough.

**Steps**
- [x] The landing tile is drawn among all the free tiles of the map, away from both heroes
- [x] Any hero who enters the tile takes the shard: walking, landing from a dash, pushed or pulled
- [x] Taking a shard in the middle of a walk doesn't stop it
- [x] The path shown before the click announces the shard
- [x] ADR-0017, doc 03 §4 and doc 15 §2, §6, §10

**Rulings**
- At least 3 tiles from both heroes when the beam appears, so nobody gets it for free. The beam still comes one round-turn before the shard.
- A dash flies over a shard without taking it, as for fire. On a burning tile, the shard is taken first, then the fire hurts.
- A shard that lands on a hero is taken at the end of that hero's turn: the enemy has one turn to push them away.

**Read:** doc 03 §4, doc 15 §10

**Accept**
- Over 200 draws, shards land in every part of the map
- Walking across a shard takes it and the hero can go on walking

### M1-18 Damage ranges and critical hits
P0 · M · After: M1-16

As in Dofus: a spell deals between two numbers, and sometimes a critical hit.

**Steps**
- [x] `[lowest, highest]` damage and critical chance per spell, in `game/data/`
- [x] Draws from the match RNG: replays and the two windows still agree
- [x] The preview shows both numbers, "KO!" or "KO?", and never reveals the draw; nor does the bot read it
- [x] Critical hits in gold on the board, and in the log
- [x] ADR-0018, docs 02 and 15 §5, §11

**Read:** doc 15 §5 and §11, ADR-0018

**Accept**
- Over many casts, every number of the range comes out and critical hits match their percentage

### M1-19 Bonus between rounds
P1 · L · After: M1-18

Asked on 2026-12-12: a reason to want the next round.

**Steps**
- [x] Rulings, `boons.json`, 16 bonuses
- [x] The loser picks first, then the winner; 20 s each
- [x] Three cards on screen, bonuses shown for both players
- [x] Computer and friend in another window

**Read:** doc 15 §14

**Accept**
- Both windows agree on the bonuses; a replay gives the same match

### M1-20 Living scenery
P1 · L · After: M1-19

Asked on 2026-12-12: a board that changes during the round. Numbers are placeholders.

Rulings: doc 15 §15. Frozen Pass got a floor tile on each side of its center, so that the thin ice makes a shortcut.

**Steps**
- [x] Rulings in doc 15, numbers in data, the three maps
- [x] Preview before the click: who is hit, which way the pillar falls
- [x] Models, also in tactical mode
- [x] The computer knows about them

**Read:** doc 15 §2–6, doc 03 §5–7

**Accept**
- Both windows agree after explosions in a chain; a replay gives the same match

### M1-21 Two styles per hero
P1 · XL · After: M1-20

Asked on 2026-12-12, spells approved by the owner the same day: each hero has a second style that changes two spells.

**Steps**
- [x] List of the spells, approved by the owner before coding
- [x] Rules and data: eight spells, hidden traps, bonuses that fit the style
- [x] Choice on the launch screen, kept for each hero; both windows, replays, computer
- [x] Icons, effects, texts

**Read:** doc 02, doc 15 §8–9

**Accept**
- Two players with the same hero can play in clearly different ways

### M1-22 Something to do during the enemy turn
P1 · L · After: M1-21

Asked on 2026-12-12: prepare the next move while the other plays, and send small reactions.

**Steps**
- [ ] Proposal approved by the owner before coding
- [ ] Plan a move and a spell during the enemy turn
- [ ] Small reactions, with a way to hide them

**Read:** doc 10 §3

**Accept**
- Waiting for the other player no longer feels like a pause

### M1-23 Start tiles chosen at the same time
P1 · M · After: M1-20

**Steps**
- [x] Both players choose together, hidden until both are ready, online too
- [x] Nine start tiles per player, different on each map

**Read:** doc 15 §13

**Accept**
- The two windows agree whatever the order of the two choices

### M1-24 Balance the 8 heroes
P1 · M · After: M1-21

Asked on 2026-12-12. First measure, 672 matches between bots: Pyra wins 88% of hers, Illusionist Shade 4%.

**Steps**
- [x] Simulator for the 8 heroes, with a bot that foresees the enemy's answer
- [x] What each spell is worth: keep, adjust or replace
- [x] New numbers, approved by the owner from a before/after table
- [x] Docs 02 and 03 in step with `game/data/`
- [ ] The three duels still uneven, and Comet

**Numbers in the game since rules 0.13.0** (third trial: every hero between 40 and 62%, first player 48%)
- Pyra: basic 20–26 at range 2–4, Fireball 31–39, Detonation 49–61
- Shade: 300 HP, Trap 60, Shadow Burst 52–68 with cooldown 2
- Kael: Shockwave 35–45. Warden: Ice Lance 26–34, +10 on chill
- Still uneven, 83% each: Pyra and Frost Warden beat Breaker Kael, Kael beats Illusionist Shade
- Comet is worth nothing to the bots (Pyra wins as much without it), Chain Hook is the weakest of Kael, Blast Jump does 5 damage a round

**Read:** doc 02

**Accept**
- Every matchup between 40 and 60%, first player between 45 and 55%

### M1-25 New hero: Nyra, the lancer
P2 · XL · After: M1-24

Idea accepted on 2026-12-12; the name is provisional. Gold and turquoise, fights at middle range.
Her toy: **the spear stays planted where she throws it**. Without it she hits less hard. Called back, it returns in a straight line
and hurts whoever is in between. The enemy sees the spear and avoids the line.

Spells and numbers: doc 02; rulings: doc 15 §8 and §9. Second style, **Tempest** (approved 2026-12-13): Lightning Rod replaces High Guard (lightning on the planted spear, 46–58 around it, cooldown 1), Arc replaces Recall (44–56 on the way for 1 AP, the spear stays).
  Bots: with the first numbers (30–38 and 28–34) Tempest won 7%. With these, and Crimson Harvest 30–38 healing 15 (approved 2026-12-13), 528 matches: Tempest 50%, Headsman 49%. Still uneven: Kael 70%, Pyra 39%.

**Steps**
- [x] Exact rules and numbers of each spell approved by the owner before coding
- [x] Rulings in doc 15, numbers in `game/data/`, engine and tests
- [x] Playable with a simple model
- [ ] The owner has played her and finds her fun

  First measure (CarefulBot, 24 matches against each hero): she wins 11% ±4. Throw and Recall at 44–56, Recall for 1 AP, stronger without the spear: 12%.
  Recall allowed in the turn of the Throw, first numbers: 21%. So the rule matters more than the numbers; the owner chooses.

  Second pass on the 9 heroes, waiting for the owner's approval: `tools/balance/proposal.json` (measure it with `tools/balance/try.sh`). Wins: Kael 59%, Breaker 52, Nyra 44, Pyra 51, Explosive 47, Shade 49, Illusionist 44, Warden 53, Frost 51 (±4).
  Duels still uneven: Shade beats Illusionist 92%, Kael beats Nyra and both Shades about 80%.
- [ ] Second style, approved before coding
- [ ] Final model, effects, portrait, place in the hero choice
- [ ] Balance against the others

**Read:** doc 02 (checklist for every class), doc 15 §5–9

**Accept**
- A new player understands the spear in one match
- Standing between Nyra and her spear is a risk both players see

### M1-26 New hero: Sylve, the druid
P2 · XL · After: M1-25

Idea accepted on 2026-12-12; the name is provisional. Green and wood, prepares the ground several turns ahead.
Her toy: **seeds that grow**. A seed planted this turn is a bramble next turn. The enemy sees it and can destroy it before.
Keep her clearly different from Warden: she lures, he blocks.

Draft of the spells, without numbers:
- Thorn (basic): small damage at range, more near a bramble
- Seed: plants a seed, a bramble next turn
- Bloom: a bramble bursts, damage around it
- Vine: pulls the enemy one or two tiles toward a bramble
- Bark: shield, stronger near a bramble
- Ultimate, Living Forest: every seed grows at once and roots the enemy nearby
- Second style, Venomous: brambles poison instead of bursting

**Steps**
- [ ] Exact rules and numbers of each spell approved by the owner before coding
- [ ] Rulings in doc 15, numbers in `game/data/`, engine and tests
- [ ] Playable with a simple model, to judge the fun
- [ ] Second style
- [ ] Final model, effects, portrait, place in the hero choice
- [ ] Balance against the others

**Read:** doc 02 (checklist for every class), doc 15 §5–9

**Accept**
- The enemy has a real choice between destroying the seeds and attacking
- She doesn't play like Warden

---

### M1-27 New hero: Morgrave, the cursed knight
P2 · XL · After: M1-25

Asked on 2026-12-13: a knight with a big sword who bets on damage, with two styles. Black steel and crimson. His sword is called Redmaw.
His toy: **Thirst**, from 0 to 3, shown to both players. A blow that hits gives 1; a turn without a hit takes 1 away. One spell spends it all.
Clearly different from Kael: Kael moves the enemy and has shields, Morgrave has no shield at all.

300 HP, 4 Move. Numbers are provisional.
- Steel Bite (basic, 2 AP, once per turn): range 1, 28–36
- Red Waltz (3 AP, cooldown 2): 33–43 on the 8 tiles around him, barrels and pillars too
- Black Rush (2 AP, cooldown 2): straight dash of 3 tiles; 1 Thirst if he ends next to the enemy
- Ultimate, Tyrant's Fall (6 AP, cooldown 4, ready on turn 3): leaps within 3 tiles, 70–90 on the 3×3 tiles
- First style, Bloodbound: Blood Tithe (1 AP, cooldown 3): loses 20 HP, gains 2 Thirst. Quench (3 AP, cooldown 2): line of 2 tiles, 24–30, +15 per Thirst, spends it all
- Second style, Headsman: Sentence (3 AP, cooldown 3): marks a line of 3 tiles, the sword falls at the start of his next turn, 60–76. Crimson Harvest (2 AP, cooldown 2): range 1, 24–30, heals 15 per Thirst, spends it all

Between bots he wins 22% of his matches in both styles with these numbers (456 matches). With 350 HP and about 6 to 16 more damage per spell, on top of the rest of `tools/balance/proposal.json`:
Bloodbound 53%, Headsman 64% (304 matches). Not applied: waiting for the owner. The bots hardly use Blood Tithe, and Sentence almost never hits them.

**Steps**
- [x] Name, kit and go-ahead of the owner
- [x] Rulings in doc 15, numbers in `game/data/`, engine and tests
- [x] Playable with a simple model, in both styles
- [ ] The owner has played him and finds him fun
- [ ] Final model, effects, portrait
- [ ] Balance against the others

**Read:** doc 02 (checklist for every class), doc 15 §5–9

**Accept**
- The enemy can read his Thirst and knows when to stay away
- The two styles are played differently

### M1-28 Aëla and Ren: their own models
P2 · L · After: M1-27

Asked on 2026-12-21 with the two heroes. Models, idle poses, attacks and ultimates are done (`tools/blender/aela_ren.py`), and so are the effects of all their spells (doc 05, section 7).
- Aëla: a bow, a quiver, a light hooded cape (not Shade's), green and gold. Effects of her arrows: a trail, a net, a rain.
- Ren: a katana and its sheath, a scarf, a straw hat; white and pink. Crossing: a white stroke, the cut that bursts once he sheathes.
- Icons and animations of their spells (today: the ones of other heroes).

**Steps**
- [x] Models in `art/characters/heroes.blend`, then `heroes.glb`
- [x] Effects of their spells
- [ ] The owner has played them and finds them fun

**Accept**
- Nobody mistakes Aëla for Nyra, or Ren for Shade

## M2 — 3D vertical slice

One map and two classes at their final quality. Finished: 3D view, performance, Sunken Temple, skeleton and animations (doc 17).

**Gate:** 5 external testers would play again.
**Estimate:** 10–12 weeks.

### M2-05 Pyra and Kael: final models
P1 · XL · After: M0-17

Replaces the placeholder bodies. Done before the playtest, on the owner's request ([ADR-0020](decisions/ADR-0020-final-heroes-early.md)).

**Steps**
- [x] Reference sheet per class: silhouette, colors, weapon. The owner approves it before modeling
- [x] Pyra: body, hair, outfit
- [x] Kael: body, armor, hammer, chain
- [x] Clips adapted to the new proportions
- [x] Performance measured again

**Read:** doc 05 §4 and §6, doc 06

**Accept**
- Each class is recognized in under 1 second from the default camera
- At most 15k triangles per hero

### M2-06 Pyra and Kael: ability effects
P1 · L · After: M0-17

Every spell must feel like a moment. Fire, comet and chain already have simple versions.

**Steps**
- [x] Pyra: 6 effects (bolt, fireball, comet, shield, dash, inferno)
- [x] Kael: 6 effects (hammer, bash, chain, iron skin, rush, earthbreaker)
- [x] Short freeze and camera shake on strong hits
- [x] "Reduce motion" setting: no shake, softer freeze
- [x] All effects work with fast animations

**Read:** doc 05 §7, doc 10 §8

**Accept**
- Durations of doc 05 §7 respected
- 60 fps in medium quality at 1080p on an Intel UHD 620

### M2-07 Placeholder sounds
P2 · M · After: —

The game is silent today. Free sounds are enough to judge the rhythm.

**Steps**
- [ ] `Audio` autoload with the buses of doc 11 §2
- [ ] One free (CC0) sound per event: step, hit, shield, push, fire, shard, turn, round, victory
- [ ] One sound per ability of Pyra and Kael
- [ ] Volume sliders in the menu, choice saved
- [ ] Source and license of each file in `game/assets/audio/LICENSES.md`

**Read:** doc 11

**Accept**
- No silent action in a match, at most 12 sounds at once

### M2-08 Test by 5 people outside the project
P1 · M · After: M2-05, M2-06, M2-07, M1-10 · human

Message to send and table of answers: `docs/playtests/M2.md`.
Chosen: people next to the owner and far away, build on GitHub, questions in a message to copy.

**Steps**
- [x] Windows build to share, published: v0.1.0-alpha.2, then v0.1.0-alpha.3 (Nyra, Morgrave, balance, 3 computer levels), v0.1.0-alpha.4 (Pyra and Shade balance), v0.1.0-alpha.5 (effects, readable board, pushes and shields drawn, end-of-match report), v0.1.0-alpha.6 (names apart in melee, chill and buffs drawn on the board), v0.1.0-alpha.7 (tutorial, tackle, balance, rematch with other heroes, Nyra art), v0.1.0-alpha.8 (shards that explain themselves, Comet leaves fire, a real leap for Tyrant's Fall, higher jumps, kept AP shown, slabs in the tactical mode), v0.1.0-alpha.9 (Mac build, dashes take shards, enemy statuses, thrown heroes, winner celebration, tactical grass), v0.1.0-alpha.10 (the plaza: everyone online on one map, challenge without a code; team-colored rims), v0.1.0-alpha.11 (Aëla and Ren, a third style for every hero chosen before each round, chat, the Sanctuary, heroes better drawn)
- [ ] 5 people play at least 2 matches each, without help
- [ ] One question at the end: "do you want to play again?"

**Read:** doc 13

**Accept**
- All 5 would play again, or the reasons are written down as cards

### M2-09 One player per window
P0 · L · After: —

The game was two players sharing one window. Now each window belongs to one player, against a friend in another window or against the computer.

**Steps**
- [x] A window only obeys its own player, and shows their spells all the time
- [x] Against the computer, with the simple bot (levels: M1-10)
- [x] Against a friend: one creates the match, the other joins with an address. Same PC or same network
- [x] Both windows compare their state after each command
- [x] Message when the friend leaves, rematch if both want it

**Read:** doc 09 §2, doc 10 §2–3

**Accept**
- A full match between two real windows ends with the same state on both sides
- A wrong or unreadable message from the other window never crashes the game

### M2-10 Launch screen
P0 · L · After: M2-09

First impression of the game: the hero at the center, as in a big game.

**Steps**
- [x] One card per hero with an animated portrait; heroes not ready yet are shown as locked
- [x] The chosen hero stands at the center in 3D and turns left and right with the mouse, buttons or keys
- [x] Name, specialty, short description, strengths and the 6 spells of the hero
- [x] Player name, required to start, remembered for the next time
- [x] Settings: language, animation speed, 3D quality, full screen, turn timer; all saved
- [x] English and French

**Read:** doc 04 §4, doc 05 §4 and §8, doc 10 §1–2

**Accept**
- From the launch to the match in 3 clicks for a player who already has a name
- 60 fps in medium quality at 1080p on an Intel UHD 620

### M2-11 Player name above the hero
P1 · XS · After: M2-09

**Steps**
- [x] Name in the team color above the health bar, in every view
- [x] Same name in the panels, the messages and the log

**Read:** doc 10 §3–4

**Accept**
- The name stays readable at every zoom and never hides the damage preview

### M2-12 Heroes placed at the start
P1 · XS · After: M2-09

The board was empty until each player had picked a tile. Heroes now stand on a default tile, and the player may change it.

**Steps**
- [x] Both heroes on their middle start tile at the beginning of each round
- [x] A click on another start tile moves the hero, as often as wanted
- [x] "Ready" button to confirm, also with `Tab` or `Enter`
- [x] Ruling in doc 15 §13

**Read:** doc 15 §13, doc 10 §3

**Accept**
- A player happy with the default tile starts in one click

### M2-13 Blows you can feel
P1 · M · After: M2-06

**Steps**
- [x] Shake, short hold on the hit, slow motion and close-up on the last blow
- [x] Stronger effects for each spell
- [x] "Less motion" in the settings

**Read:** doc 05 §7

**Accept**
- The weight of a hit is seen without reading the number, 60 fps during the spells at 1080p

### M2-14 Top bar and column in relief
P1 · M · After: M2-13

**Steps**
- [x] Carved stone and metal, lit like the board
- [x] Medallion with the time, a plate per player with the rounds won
- [x] Column: glass tube for HP, gems for the points, spell buttons that sink
- [x] Card of the enemy in the same style

**Read:** doc 10 §3

**Accept**
- Who plays, the time left and the score are read at a glance, 60 fps at 1080p

### M2-15 Play with a friend anywhere
P0 · M · After: M2-09

Asked on 2026-12-12: testers are in different homes.

**Steps**
- [x] Relay on Cloudflare, codes of 5 letters
- [x] Code shown, copied, typed; clear message for each failure
- [x] Relay online, full match through it (two exported games on the same PC; two homes: first testers)

**Read:** doc 09 §9–10

**Accept**
- Two PCs on two networks finish a match with the same state

### M2-16 Light, camera and horizon
P0 · M · After: M2-05

Asked on 2026-12-12: make it look like a high-end game.

**Steps**
- [x] Low warm sun, colder shadows, stronger colors, darker corners
- [x] Far rocks and mist around the three maps
- [x] Camera that frames the two heroes and every tile to click
- [x] Top bar: the turn of the shard is readable. Launch screen: the hammer of Kael no longer hides his face

**Read:** doc 05 §3 and §5

**Accept**
- 60 fps at 1080p in medium quality; no tile to click is out of the picture

### M2-17 Spell effects and ultimates
P0 · L · After: M2-16

**Steps**
- [x] Flames, smoke, sparks, halos, waves, cuts, stains on the ground, in one shader
- [x] The 24 spells, burning tiles, smoke and the comet use it
- [x] Ultimates: own clip, dark world, near camera, name of the spell

**Read:** doc 05 §7, doc 06 §5

**Accept**
- Each ultimate is recognized without reading its name, and takes 2.5 s at most

### M2-18 Entrance and victory
P1 · M · After: M2-17

**Steps**
- [x] Each hero is presented before the first turn; any key skips it
- [x] Last screen: pose of the winner, what both players did, rematch
- [x] Two clips

**Read:** doc 10 §7

**Accept**
- Neither can be mistaken for a pause: the player is never blocked more than 4 seconds

### M2-19 Hero choice, redesigned
P1 · M · After: M1-21

Asked on 2026-12-12: finer, easier to use, with places for eight heroes, four of them to come.

**Steps**
- [x] One strip at the bottom: map, heroes, name and start
- [x] Cards that rise and shine; dark figures for the heroes to come
- [x] Styles with a sentence and the icons of their spells; spells with icons
- [x] Scene in the color of the hero

**Read:** doc 10 §2

**Accept**
- A new player chooses a hero and a style and starts without help

### M2-20 Smooth on a small graphics chip
P0 · M · After: M2-16

Asked on 2026-12-12: 40 fps measured once on the owner's laptop.

**Steps**
- [x] Measure what each part of the picture costs
- [x] Same picture for less work: water, far rocks, shadows, portraits
- [x] Resolution of the 3D picture that follows the machine
- [x] Nothing heavy built during a fight

**Read:** doc 05 §6, doc 17 M2-20

**Accept**
- 60 fps at 1080p in medium quality during a whole match on Intel UHD 620

### M2-21 The plaza: see everyone online and challenge them
P1 · L · After: M2-15

Asked on 2026-12-21: after choosing a name and a hero, walk on a shared map, see the other players and challenge them,
without sending a code. Inspired by the maps of Dofus, in the look of Sigilfall.

**Steps**
- [x] One plaza in the relay: who is there, where, busy or not; challenge, answer, code passed on (doc 09 §11)
- [x] Plaza screen: the map in 3D, click a tile and the hero walks there, the others with their name, list of who is online
- [x] Click a player, Challenge; the other accepts or refuses (30 s); the match starts by itself through the relay
- [x] After the match, back on the plaza where the hero stood; players in a match show ⚔ and can't be challenged
- [x] Asked on 2026-12-21: no tiles on the plaza, one plain ground; walking in 8 directions
- [x] Asked on 2026-12-21: chat on the plaza (bubble over the hero, chat box, hide a player's messages) and during a match
- [x] Asked on 2026-12-21: a plaza in HD, entry point of the game: analysis and plan in doc 19, cards M2-22 to M2-29

**Read:** doc 09 §10–11

**Accept**
- Two exported games on two networks see each other on the plaza, one challenges, the match is played, both come back

### M2-22 Plaza sheet: places, paths, light
P1 · S · After: M2-21

Asked on 2026-12-21: the plaza in HD, entry point of the game.

**Steps**
- [x] Block-out in Blender at the final size, from the game camera and from above, each place named (doc 19 §8b)
- [x] Approved by the owner before any modeling (2026-12-21)

**Read:** doc 19

**Accept**
- The owner approves the layout of doc 19 §4 from two pictures

### M2-23 Plaza block-out in the game, entry point
P1 · M · After: M2-22

Asked on 2026-12-21: the plaza in HD, entry point of the game.

**Steps**
- [x] The scene in plain blocks, its walk mask, the fixed camera of one screen (`tools/blender/plaza.sh game`, doc 19 §8c)
- [x] The game opens on the plaza once a name is saved; "Heroes and menu" shows the launch screen (as a panel: M2-28)
- [x] Dummy (match against the computer) and lectern (tutorial, how to play, last replay) as places to walk to
- [x] Without internet: the plaza opens alone, the solo places work, a line says it is offline, "Try again"

**Read:** doc 19

**Accept**
- A new player goes from the name to a match against the computer without a menu

### M2-24 Plaza ground, cliff and water
P1 · M · After: M2-23

Asked on 2026-12-21: the plaza in HD, entry point of the game.

**Steps**
- [ ] Ground with gentle relief and an irregular cliff edge
- [ ] Painted tileable textures mixed by a painted map; the noise ground removed
- [ ] Ponds with shores, depth, foam, lilies and reeds

**Read:** doc 19

**Accept**
- ≤ 14 ms on the UHD 620 in medium quality (tools/fps.sh)

### M2-25 Plaza landmark pieces
P1 · L · After: M2-22

Asked on 2026-12-21: the plaza in HD, entry point of the game.

**Steps**
- [x] Great Sigil and its crystal, Gate of Duels, six hero statues, fountain (first pass, doc 19 §8d)
- [x] Training ring and dummy, lectern, braziers, banners, trees and bushes (first pass)
- [ ] Each piece ≤ 2k triangles, colors on the vertices (doc 05 §6): colors yes; the gate is 3.8k with its shell

**Read:** doc 19

**Accept**
- Each place of doc 19 §4 is recognized without its name

### M2-26 Plaza light and life
P1 · M · After: M2-24, M2-25

Asked on 2026-12-21: the plaza in HD, entry point of the game.

**Steps**
- [x] Light baked for what doesn't move; braziers and Sigil light (in the colors of the vertices, doc 19 §8e)
- [x] Pollen, leaves, birds, butterflies, fountain and Sigil effects; clouds under the island (no cloud shadows yet)
- [x] Low, medium, high quality

**Read:** doc 19

**Accept**
- ≤ 14 ms on the UHD 620 in medium quality

### M2-27 Heroes on the plaza: rings, feedback, emotes
P1 · M · After: M2-23

Asked on 2026-12-21: the plaza in HD, entry point of the game.

**Steps**
- [ ] No team rim or red ring on the plaza: a soft gold ring under oneself only
- [ ] A sigil ripples where one clicks; dust at the first steps; double-click runs
- [ ] Emotes: wave, bow, cheer, sit; names on hover and near one's hero
- [ ] Challenge staged: face to face, then through the Gate of Duels

**Read:** doc 19

**Accept**
- A player says hello and challenges without typing

### M2-28 Plaza interface in HD
P1 · M · After: M2-23

Asked on 2026-12-21: the plaza in HD, entry point of the game.

**Steps**
- [ ] Frame of doc 05 §8; one's own card top left (portrait, change hero)
- [ ] Chat in a panel with tabs; online list with search and status; challenge panel with both heroes
- [ ] Settings and Leave from icons; no menu screen

**Read:** doc 19

**Accept**
- Every action of the old launch screen is reachable from the plaza

### M2-29 Plaza check
P1 · S · After: M2-26, M2-27, M2-28

Asked on 2026-12-21: the plaza in HD, entry point of the game.

**Steps**
- [ ] fps on the UHD 620 in the three qualities
- [ ] Two testers go through the whole flow on two networks

**Read:** doc 19

**Accept**
- No frame over 16.6 ms in medium quality; both testers play a match from the plaza

---

## M3 — Full roster & maps

Warden and Shade at final quality, three finished maps, a tutorial and the sound.

**Gate:** human win rates between 45% and 55%.
**Estimate:** 10–12 weeks.

### M3-01 Warden: final model
P1 · L · After: M1-04, M2-05, M1-15

**Steps**
- [x] Reference sheet, approved by the owner before modeling
- [x] Body, outfit, weapon
- [x] Clips checked, idle stance with character
- [x] Performance measured again

**Read:** doc 05 §4 and §6, doc 06

**Accept**
- Recognized in under 1 second among the 4 classes, at most 15k triangles

### M3-02 Shade: final model
P1 · L · After: M1-08, M2-05, M1-15

**Steps**
- [x] Reference sheet, approved by the owner before modeling
- [x] Body, hooded outfit, daggers
- [x] The shadow uses the same model
- [x] Performance measured again

**Read:** doc 05 §4 and §6, doc 06

**Accept**
- Recognized in under 1 second among the 4 classes, at most 15k triangles

### M3-03 Warden and Shade: ability effects
P1 · L · After: M2-06, M1-04, M1-08, M1-15

**Steps**
- [x] Warden: 6 effects (dart, wall, shatter, ward, glide, blizzard)
- [x] Shade: 6 effects (dagger, backstab, swap, smoke, step, assassinate)
- [x] Freeze, shake, reduce motion and fast animations, as for Pyra and Kael

**Read:** doc 05 §7, doc 10 §8

**Accept**
- Durations of doc 05 §7 respected, 60 fps in medium quality at 1080p on an Intel UHD 620

### M3-04 Frozen Pass in 3D
P1 · L · After: M1-12, M1-14

**Steps**
- [x] Snow and ice pieces made by a Blender script, as for the temple
- [x] Frozen lake, tall grass under snow, rocks, borders
- [x] Light and colors of the map (doc 05 §4)
- [x] Tactical mode works

**Read:** doc 05 §2–6, doc 06, doc 03 §6

**Accept**
- Every tile type is recognized without help, 60 fps in medium quality at 1080p on an Intel UHD 620

### M3-05 Ashen Ruins in 3D
P1 · L · After: M1-13, M1-14

**Steps**
- [x] Ruined walls, burnt wood, embers, made by a Blender script
- [x] Light and colors of the map (doc 05 §4)
- [x] Pyra's fire stays easy to tell from the decoration
- [x] Tactical mode works

**Read:** doc 05 §2–6, doc 06, doc 03 §6

**Accept**
- Every tile type is recognized without help, 60 fps in medium quality at 1080p on an Intel UHD 620

### M3-06 Tutorial: engine and lessons 1–2
P1 · L · After: M0-17

Learning by playing: short duels with one goal at a time.

**Steps**
- [x] Lessons as data files: map, units, allowed actions, goal, texts
- [x] A frame shows where to click, and wrong clicks do no harm
- [x] Lesson 1: move and attack. Lesson 2: abilities and cooldowns, push into a rock
- [x] Skip and restart buttons, texts in English and French
- [x] "Tutorial" entry in the menu

**Read:** doc 10 §6, doc 07 §8

**Accept**
- Someone who never saw the game finishes both lessons without help in under 5 minutes

### M3-07 Tutorial: lessons 3–5
P1 · M · After: M3-06, M1-03, M1-07, M1-10

**Steps**
- [x] Lesson 3: action points and combos, with Shade
- [x] Lesson 4: line of sight and range, Pyra against Warden
- [ ] Lesson 5: shards and ultimate, against the Apprentice bot (shards done; the ultimate needs too many turns for a 2-minute lesson)

**Read:** doc 10 §6

**Accept**
- Each lesson takes about 2 minutes and can be lost, then restarted

### M3-08 Sound pass
P2 · L · After: M2-07, M3-03

**Steps**
- [ ] Better sounds for the 24 abilities and the shared list of doc 11 §3
- [ ] Ambience for each of the 3 maps
- [ ] Music: menu, matches, victory and defeat
- [ ] Balance between music, effects and interface

**Read:** doc 11

**Accept**
- The four classes can be told apart by ear, and no sound is tiring after a full match

### M3-09 Human balance test
P1 · L · After: M3-01, M3-02, M3-03, M3-04, M3-05 · human

**Steps**
- [ ] At least 60 matches by several players, results noted per class and map
- [ ] Discuss the numbers with the owner before changing any

**Read:** doc 02 (Balance principles)

**Accept**
- Every class wins between 45% and 55% of its matches

---

## M4 — Character creator

Each player makes their own hero. Appearance only: it never changes the rules.

**Gate:** testers spend 2 minutes or more in the creator without being asked.
**Estimate:** 4–5 weeks.

### M4-01 Character data and saves
P1 · M · After: —

**Steps**
- [ ] `CharacterData` and 3 slots in `user://profiles/characters.json`
- [ ] Option lists and color palettes in `game/data/cosmetics/`
- [ ] Name rules of doc 04 §4
- [ ] Save versions: old or damaged files never crash the game

**Read:** doc 04 §3–6

**Accept**
- Save then load gives the same character; unknown options fall back to the default

### M4-02 The 14 meshes
P1 · XL · After: M2-05

**Steps**
- [ ] 2 bodies, 1 head with 4 faces
- [ ] 4 hair styles
- [ ] 2 outfits for each body
- [ ] 3 accessories
- [ ] 3 idle stances

**Read:** doc 04 §3 and §8, doc 05 §6, doc 06

**Accept**
- Every combination works without visible holes or overlaps, in all animations

### M4-03 Assemble a character
P1 · M · After: M4-01, M4-02

**Steps**
- [ ] `CharacterAssembler` builds a hero from `CharacterData`
- [ ] Colors through the shared toon shader
- [ ] Class color always visible on the trim

**Read:** doc 04 §8, doc 05 §4

**Accept**
- A character is built in less than 50 ms, and the class stays readable with any colors

### M4-04 Creator screen
P1 · L · After: M4-03

**Steps**
- [ ] The steps of doc 04 §2 with a hero that can be turned and zoomed
- [ ] Randomize and Undo buttons
- [ ] Slots: create, edit, delete with confirmation
- [ ] Mouse and keyboard, English and French

**Read:** doc 04 §2, doc 10 §1–2

**Accept**
- A character can be made in under 1 minute

### M4-05 Own characters in matches
P1 · M · After: M4-04

**Steps**
- [ ] Choose a character and a class before the match
- [ ] The avatar in the match, the panels and the results screen
- [ ] The replay keeps the appearance

**Read:** doc 04 §1 and §8, doc 10 §2 and §7

**Accept**
- Two players with the same class and look can still be told apart by the team color

---

## M5 — Async online

Play against a friend without being online at the same time.

**Gate:** 50 matches between friends without any difference between the two computers.
**Estimate:** 8–10 weeks.

Split into cards when M3 is close. Planned parts:
- [ ] Server (Nakama) and accounts
- [ ] Matches with a friend code, then an open queue
- [ ] Server check of each turn with the same rules engine
- [ ] Shard draws kept secret by the server
- [ ] Notifications, 24 h per turn, forfeit
- [ ] Export and delete the account
- [ ] Friends beta

Read: doc 09.

## M6 — Early access

The version sold on Steam, with a free demo.

**Gate:** good reviews of the demo during Steam Next Fest.
**Estimate:** 8 weeks.

Split into cards when M5 is close. Planned parts:
- [ ] Settings screen: sound, display, keys, language
- [ ] Accessibility: colorblind modes, text size, reduce motion
- [ ] Class mastery and feats, appearance rewards only
- [ ] Results screen with statistics, replay list
- [ ] Steam page, right after the M2 gate: wishlists need months
- [ ] Demo, trailer, screenshots
- [ ] Bug reports sent by players

Read: docs 10 §8, 12, 13.

## M7 — Live online (post-launch)

Play live against someone at your level.

**Gate:** enough players for a wait under 60 s.
**Estimate:** 8–10 weeks.

Planned parts:
- [ ] Dedicated server that runs the rules
- [ ] Timer on the server
- [ ] Queue by level, bot match offered after 60 s
- [ ] Reconnection during a match
- [ ] Ranks with cosmetic badges

Read: doc 09 §4–5.

## M8 — Mobile (post-launch)

**Gate:** to decide.
**Estimate:** to decide.

Planned parts:
- [ ] Touch controls: tap, confirm, long press for information
- [ ] Layout for small screens
- [ ] Compact maps
- [ ] 30 fps on a mid-range phone

Read: docs 10 §5, 03.
