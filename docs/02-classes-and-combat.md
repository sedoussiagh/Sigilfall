# 02 — Classes & Combat

> **Doc version:** 0.9.0 · **Status:** Approved for prototype · **Last updated:** 2026-12-12

## Universal combat model

Every class has:

- **Stats:** `HP` and `Move` (tiles per turn, 4-directional).
- **6 abilities**, in this order: a cheap basic attack, three spells, a mobility spell, an ultimate.
- Each ability has a **cost in action points (AP)** and, except the basic attack, a **cooldown** in *your* turns.

**A turn:** your steps, split as you like, and **6 AP** spent on any abilities, in any order ([ADR-0016](decisions/ADR-0016-action-points.md)).

- **Up to 2 unused AP are kept** for your next turn: 8 AP at most, or 10 and more with an Energy shard.
- The **basic attack** works once per turn.
- The **ultimate** is an ability like the others, only dearer: 6 AP, a whole turn. With 2 AP kept, it can be combined with a 2 AP spell.
  It is ready on your 3rd turn of the round, then 4 turns after each use.
- **Damage is drawn** between two numbers, and each damaging spell has a chance of a **critical hit**: ×1.5 ([ADR-0018](decisions/ADR-0018-damage-ranges-and-critical-hits.md)).
  15% for the basic attack, 10% for the other spells, 5% for the ultimate. Both numbers are shown before the click.
  Pushes against an obstacle or to a chasm are drawn too, never critical: 13–17 per tile the push had left. Bonuses, stacks, heals and fire stay fixed.
- Everything is public: the enemy sees your AP for next turn and your cooldowns.

> All numbers are **placeholders for the graybox prototype**, kept until real playtests.
> They live in `game/data/classes/*.json`: change both in the same commit.
> Exact rulings (order of effects, edge cases) are in [15](15-rules-reference.md).

## What makes a kit fun (checklist for every class)

1. **A signature toy** that changes the board, not only HP: fire, pushes, ice, a shadow.
2. **Combos**: the order of two spells matters.
3. **An answer**: the enemy can see the strongest play coming and do something about it.
4. **A risk**: each class can be hurt by its own toy.
5. **Saving AP is a threat** the enemy can read.

## The classes

| Class | Archetype | HP | Move | Toy | Status |
|-------|-----------|----|------|-----|--------|
| 🔥 Pyra | Zone mage | 300 | 4 | Fire on the ground | Playable |
| 🛡️ Kael | Bruiser (beginner) | 300 | 3 | Pushes, pulls, terrain | Playable |
| ❄️ Warden | Control | 300 | 4 | Walls to raise and shatter | Playable |
| 🗡️ Shade | Assassin | 300 | 5 | A shadow to swap with | Playable |
| 🔱 Nyra | Lancer | 300 | 4 | A spear that stays planted and comes back | First version |
| 🩸 Morgrave | Cursed knight | 335 | 4 | A sword that drinks: Thirst, from 0 to 3 | First version |
| 🏹 Aëla | Archer (beginner) | 290 | 4 | Each shot puts her back on the move | First version |
| ⚔️ Ren | Ronin (beginner) | 310 | 4 | Cuts through the enemy and lands behind | First version |

---

### 🔥 Pyra — Zone mage
*Burns the ground to choose where the enemy can stand. Fragile, weak at contact, and fire burns her too.*

| Ability | AP | Effect | Cooldown |
|---------|----|--------|----------|
| Fire Bolt (basic) | 2 | 20–26 dmg, range 2–4, LoS. **+10–20 dmg if the enemy stands in fire** | once per turn |
| Fireball | 3 | Any tile, range 2–5, LoS: 28–36 dmg to the enemy on it; **lights the tile and its 4 neighbors** | 2 |
| Comet | 3 | Any tile, range 1–6, no LoS. **Lands at the start of her next turn** on 3×3 tiles: 52–68 dmg (drawn when cast, shown to both) to everyone, Pyra included, **then sets its tiles on fire** | 3 |
| Ember Shield | 2 | Shield 25–45; if an attack breaks it, 40 dmg to an adjacent attacker | 3 |
| Flame Dash | 2 | Dash up to 3 tiles in a line, over the enemy and chasms; **leaves fire on her tile and the tiles crossed** | 2 |
| **Inferno (Ult)** | 6 | 62–78 dmg on a line of 5 tiles through everything, destroys Frozen Walls, **and the line burns** | 4, ready on turn 3 |

- **Combos:** Fireball then Fire Bolt. Comet, then fire on the ways out. Dash away and leave a burning trail.
- **Answers:** charge over the fire (dashes fly over it), break her shield with a small hit, stay off her lines, hook her back into her own fire or comet.

---

### 🛡️ Kael — Bruiser
*Slow, tough, and the map is his weapon. Recommended first class.*

| Ability | AP | Effect | Cooldown |
|---------|----|--------|----------|
| Hammer (basic) | 2 | 26–34 dmg, range 1 | once per turn |
| Shield Bash | 3 | 26–34 dmg, range 1, **push 2**; +13–17 dmg per tile left if stopped by an obstacle, a wall or the edge | 1 |
| Chain Hook | 3 | **Straight line only**, range 2–4, LoS: 17–23 dmg and **pulls the enemy next to him** | 3 |
| Iron Skin | 2 | Shield 25–45; **if an attack breaks it, his next Hammer deals +30** | 3 |
| Bull Rush | 2 | Charge up to 4 tiles in a line; if he stops next to the enemy, they get −1 Move next turn | 2 |
| **Earthbreaker (Ult)** | 6 | 62–78 dmg within 2 tiles, **push 3**, +13–17 dmg per tile left if stopped, then shield 25–45 | 4, ready on turn 3 |

- **Combos:** Hook then Hammer. Rush to the good side, then Bash into a rock, a chasm or a fire. Keep 2 AP, then Rush + Earthbreaker.
- **Answers:** never end a turn in line with him, or between him and an obstacle; let Iron Skin expire, or break it with fire.

---

### ❄️ Warden — Control
*Builds walls, then breaks them on the enemy.*

| Ability | AP | Effect | Cooldown |
|---------|----|--------|----------|
| Ice Dart (basic) | 2 | 17–23 dmg, range 1–4, LoS, **1 Chill**. At 3 Chill: rooted next turn, Chill back to 0 | once per turn |
| Frozen Wall | 3 | 2-tile wall within range 4 (30 HP per tile); blocks movement and LoS for 3 turns | 3 |
| Shatter | 3 | Destroys one of his wall tiles within 5: 44–56 dmg and 1 Chill to the enemy next to it | 2 |
| Frost Ward | 2 | Shield 25–45; if an attack breaks it, 2 Chill to the attacker | 3 |
| Glide | 2 | Slides in a line until something stops him | 2 |
| **Blizzard (Ult)** | 6 | 44–56 dmg to the enemy within 3 tiles, and root next turn | 4, ready on turn 3 |

---

### 🗡️ Shade — Assassin
*Fast, best burst. Leaves a shadow behind and strikes from two sides.*

| Ability | AP | Effect | Cooldown |
|---------|----|--------|----------|
| Dagger (basic) | 2 | Range 1–3, LoS: 26–34 dmg next to him, **18–26 further** | once per turn |
| Backstab | 3 | 36–44 dmg, range 1; **+30 if the enemy is also next to Shade's shadow** | 1 |
| Shadow Swap | 1 | Changes place with the shadow | 1 |
| Smoke Bomb | 2 | 3×3 smoke for 2 turns; blocks LoS; Shade takes −20 dmg inside | 4 |
| Shadow Step | 2 | Teleport to any free tile within 3 (no LoS needed); **leaves a shadow** for 3 turns | 2 |
| **Assassinate (Ult)** | 6 | Range 1: 62–78 dmg, or **106–134 dmg** if the target is at 40% HP or less | 4, ready on turn 3 |

### 🔱 Nyra — Lancer
*Middle range. Her spear stays planted where she throws it; called back, it hurts whoever is on its way.*

300 HP, 4 Move. First version: the numbers are provisional. Two styles: Skylancer (below) and Tempest (styles table).

| Ability | AP | Effect | Cooldown |
|---------|----|--------|----------|
| Thrust (basic) | 2 | 30–38 dmg, range 1–3; **without the spear: 20–26, range 1–2** | once per turn |
| Spear Throw | 3 | Straight line, range 2–4, LoS: 44–56 dmg; **the spear stays planted behind the enemy**, or on the empty tile aimed at | 2 |
| Recall | 2 | The spear comes back from anywhere: 48–60 dmg if the enemy is on its way | 2 |
| Vault | 2 | Jumps to the planted spear, up to 4 tiles, over everything, and takes it back | 3 |
| High Guard | 2 | Shield 35–55 with the spear, 25–45 without | 3 |
| **Skylance (Ult)** | 6 | Line of 5 tiles through everything: 62–78 dmg, push 2 (+13–17 per tile left if stopped) | 4, ready on turn 3 |

### 🩸 Morgrave — Cursed knight
*Bets everything on damage. His sword, Redmaw, drinks with each blow that lands; one spell lets it all out. No shield at all.*

350 HP, 4 Move. First version: the numbers are provisional. **Thirst** goes from 0 to 3 and both players see it: +1 for each blow marked 🩸 that hits, −1 at the end of a turn without a hit.

| Ability | AP | Effect | Cooldown |
|---------|----|--------|----------|
| Steel Bite (basic) 🩸 | 2 | Range 1: 34–42 dmg | once per turn |
| Red Waltz 🩸 | 3 | 40–50 dmg on the 8 tiles around him, barrels, pillars and walls too | 2 |
| Black Rush | 2 | Straight dash of 3 tiles; 1 Thirst if he ends next to the enemy | 2 |
| Blood Tithe | 1 | Loses 20 HP, gains 2 Thirst | 3 |
| Quench | 3 | Line of 2 tiles through everything: 30–38 dmg, **+18 per Thirst**, then the Thirst is 0 | 2 |
| **Tyrant's Fall (Ult)** 🩸 | 6 | Leaps within 3 tiles: 70–90 dmg on 3×3 | 4, ready on turn 3 |

---

### 🏹 Aëla — Archer
*Shoots, steps back, shoots again. Each arrow puts her back on the move. Nothing at contact, no shield.*

290 HP, 4 Move. First version: the numbers are provisional, the model is Nyra's without the spear for now. Styles: Scout (below), Volley and Sentinel (styles table).

| Ability | AP | Effect | Cooldown |
|---------|----|--------|----------|
| Shot (basic) | 2 | 22–28 dmg, range 2–5, LoS, **then +2 Move this turn** | once per turn |
| Heavy Arrow | 3 | 46–58 dmg, range 3–6, LoS, push 1 (+13–17 if stopped) | 2 |
| Hobbling Arrow | 3 | 18–24 dmg, range 2–5, LoS, slow 2 | 3 |
| Hawk Eye | 2 | Power 15 and +2 Move this turn | 3 |
| Leap | 2 | Jumps to a free tile within 3, over everything | 2 |
| **Falcon Arrow (Ult)** | 6 | 58–74 dmg on a line to the edge of the map, through everything | 4, ready on turn 3 |

- **Combos:** Hobbling Arrow, then Shot and two steps back: the enemy can't catch up. Hawk Eye, then Heavy Arrow.
- **Answers:** corner her against a wall or the edge; a dash catches her. She can't shoot at distance 1.

### ⚔️ Ren — Ronin
*Cuts through the enemy in one stroke and stands behind them. His wind blades push the other way.*

330 HP, 4 Move. First version: the numbers are provisional, the model is a placeholder. Styles: Ronin (below), Whirlwind and Iaido (styles table).

| Ability | AP | Effect | Cooldown |
|---------|----|--------|----------|
| Cut (basic) | 2 | 28–36 dmg, range 1 | once per turn |
| Wind Blade | 3 | Line of 3 tiles through everything: 32–40 dmg, push 1 (+13–17 if stopped) | 2 |
| Dance of Three Blades | 3 | Range 1: **3 blows** of 14–18 | 2 |
| Sheath Guard | 2 | Shield 25–45 | 3 |
| Crossing | 2 | Dash up to 3 tiles in a line **through the enemy**: 28–36 dmg if crossed | 2 |
| **Last Breath (Ult)** | 6 | Dash 2–5 tiles in a line through the enemy and chasms: 62–78 dmg if crossed | 4, ready on turn 3 |

- **Combos:** Crossing to get behind, then Wind Blade pushes the enemy into a rock, a fire or a chasm.
- **Answers:** stand with your back to an obstacle: with no free tile behind you, he can't cross.

---

## Three styles per hero

Chosen on the launch screen. The second and the third style each change two spells; HP, Move and the other four are the same. Rulings: [15](15-rules-reference.md) §9.

| Hero | Styles | Instead of | Spell | AP | Effect | Cooldown |
|------|--------|------------|-------|----|--------|----------|
| Pyra | Burning / **Explosive** | Fireball | Detonation | 3 | Range 2–5, LoS: 54–66 dmg, **push 1** (+13–17 if stopped), no fire | 2 |
| | | Flame Dash | Blast Jump | 2 | Jump within 3 tiles over anything, 17–23 dmg all around the landing | 3 |
| Warden | Builder / **Frost** | Frozen Wall | Frost Nova | 3 | 20–26 dmg within 2 tiles, no LoS, **2 Chill** | 3 |
| | | Shatter | Ice Lance | 3 | Range 1–5, LoS: 26–34 dmg, **+10 at 2 Chill or more** | 2 |
| Shade | Assassin / **Illusionist** | Backstab | Trap | 2 | Hidden, within 4 tiles: 60 dmg, −2 MP, stops the walk. Two at most | 2 |
| | | Smoke Bomb | Exploding Shadow | 2 | 60–76 dmg on 3×3 around the shadow, which disappears | 2 |
| Kael | Guardian / **Breaker** | Iron Skin | War Cry | 2 | +30 on the next attack, +1 MP this turn | 3 |
| | | Chain Hook | Shockwave | 3 | Line of 3 tiles through everything: 40–50 dmg, **push 1** (+13–17 if stopped) | 3 |
| Morgrave | Bloodbound / **Headsman** | Blood Tithe | Sentence 🩸 | 3 | Marks a line of 3 tiles; the sword falls there at the start of his next turn: 74–92 dmg; **1 Thirst, hit or dodged** | 3 |
| | | Quench | Crimson Harvest | 2 | Range 1: 30–38 dmg, **heals 15 per Thirst**, then the Thirst is 0 | 2 |
| Nyra | Skylancer / **Tempest** | High Guard | Lightning Rod | 2 | Lightning on the planted spear: 46–58 dmg on its tile and the 8 around, barrels and pillars too | 1 |
| | | Recall | Arc | 1 | Lightning from Nyra to the planted spear, on the way of the Recall: 44–56 dmg. **The spear stays** | 2 |
| Aëla | Scout / **Volley** | Heavy Arrow | Arrow Rain | 3 | 3×3 at range 3–6, no LoS: 22–28 dmg | 3 |
|  |  | Hobbling Arrow | Net Arrow | 3 | Range 2–5, LoS: 14–20 dmg, **root** | 3 |
|  | **Sentinel** | Heavy Arrow | Fire Arrow | 3 | Tile at range 2–5, LoS: 22–28 dmg, the tile and its 4 neighbors burn | 2 |
|  |  | Hawk Eye | Wolf Trap | 2 | Hidden, within 4 tiles: 40 dmg, −2 MP, stops the walk. Two at most | 2 |
| Ren | Ronin / **Whirlwind** | Blade Dance | Whirlwind | 3 | 44–56 dmg on the 8 tiles around him | 2 |
|  |  | Sheath Guard | Gale Step | 2 | Shield 20–30, +2 MP this turn | 3 |
|  | **Iaido** | Wind Blade | Flying Slash | 3 | Range 2–4, LoS: 40–50 dmg | 2 |
|  |  | Sheath Guard | Focus | 1 | Power 30 | 3 |
| Pyra | **Ash** | Comet | Ember Rain | 3 | 3×3 at range 2–5, LoS: 20–26 dmg, then the middle and its 4 neighbors burn | 3 |
|  |  | Ember Shield | Fire Wall | 2 | The 3 tiles in front of her burn | 3 |
| Kael | **Colossus** | Shield Bash | Maul | 3 | Range 1: 30–38 dmg, slow 2 | 1 |
|  |  | Bull Rush | Ground Slam | 2 | Jump within 3 over anything, 20–26 dmg all around the landing | 3 |
| Warden | **Glacier** | Frost Ward | Ice Prison | 3 | Range 1–4, LoS: 14–20 dmg, **root** | 3 |
|  |  | Glide | Frost Step | 2 | Jump within 3 over anything | 2 |
| Shade | **Blades** | Smoke Bomb | Knife Fan | 2 | Range 2–4, LoS: 34–42 dmg, slow 2 | 2 |
|  |  | Shadow Swap | Quickstep | 1 | +3 MP this turn | 2 |
| Nyra | **Tide** | High Guard | Tidal Wave | 3 | Line of 3 tiles through everything: 36–46 dmg, push 1 (+13–17 if stopped) | 2 |
|  |  | Vault | Surf | 2 | Slides in a line until something stops her | 2 |
| Morgrave | **Jailer** | Black Rush | Chains 🩸 | 3 | Straight line, range 2–4, LoS: 17–23 dmg, pulls the enemy next to him | 3 |
|  |  | Red Waltz | Bloodletting 🩸 | 3 | Range 1: 30–38 dmg, heals 20 | 2 |

The numbers are placeholders too.

---

## Combat rules

- **Line of sight (LoS):** needs an unblocked straight line. Obstacles, walls, smoke and tall grass block it. Chasms, fire and units don't.
- **Fire:** 16–24 dmg (drawn at each burn) when you walk or are pushed onto a burning tile, for each tile, and when you end your turn on one. It burns everyone and lasts 2 enemy turns.
- **Push and pull:** stop at obstacles, walls, units and the map edge. Against an obstacle or at a chasm: 13–17 dmg per tile the push had left, the blocked one included; the unit stays on the last floor tile.
- **Tackle:** a step that leaves a tile next to the enemy costs 1 more Move. Teleports, dashes and pushes are free of it.
- **Slow:** −X Move on the target's next turn only. **Root:** can't walk or dash next turn.
- **Shields:** absorb damage before HP. One at a time (highest wins). Expire after the opponent's next 2 turns.
- **Sigil stacks** (from shards): +10 damage on each damaging ability for the rest of the round, max 3. Not on fire, comets, collisions or chasms.

## Bonuses between rounds

After each round except the last, each player keeps one of three bonuses until the end of the match. The loser picks first. Rulings: [15](15-rules-reference.md) §14.

| For | Bonus | Effect |
|-----|-------|--------|
| All | Light Boots | +1 MP every turn |
| All | Reserve | Keeps up to 3 AP instead of 2 |
| All | Tough Skin | +30 max HP |
| All | Opening Guard | Starts each round with a shield of 40 |
| All | Keen Eye | +10% critical hits |
| All | Shard Hunter | Each shard also heals 30 |
| All | Ember Feet | Fire deals 6–14 instead of 16–24 |
| All | Last Breath | Once per round, starting a turn at 30% HP or less: +2 AP |
| Pyra | Lasting Embers | Her fire burns one more turn |
| Pyra | Shielding Dash | Flame Dash or Blast Jump gives a shield of 20 |
| Kael | Brutal Impact | +5 damage per tile left when he pushes against an obstacle |
| Kael | Long Chain | Chain Hook reaches 5 tiles |
| Warden | Thick Ice | 50 HP per wall tile instead of 30 |
| Warden | Biting Cold | Ice Dart gives 2 Chill instead of 1 |
| Shade | Lasting Shadow | The shadow stays one more turn |
| Shade | Dense Smoke | −30 damage in the smoke instead of −20 |

A bonus about a spell that the style doesn't have is never offered. The numbers are placeholders, like those of the classes.

## Balance check (bots)

`tools/balance/run.sh 40 2000 pyra kael`, planning bots that don't foresee the enemy's answer, so zoning looks weaker than it is:

| Pair | Rounds won | Turns per round (median) | Biggest turn |
|------|------------|--------------------------|--------------|
| Pyra vs Kael | 63 – 37 | 5 | 185 dmg |

Every ability of both classes is used. **To watch:** Pyra is ahead since shards land anywhere. Whoever plays first wins 56% of these rounds (65% with shards at the center). 

First measure of the four classes: 24 matches per pair, 8 on each map (`run.sh 8 3000 all all <map>`). Rounds won, row against column:

| | Pyra | Warden | Shade | Kael |
|---|---|---|---|---|
| **Pyra** | | 46 – 11 | 48 – 5 | 44 – 21 |
| **Warden** | 11 – 46 | | 41 – 17 | 21 – 37 |
| **Shade** | 5 – 48 | 17 – 41 | | 3 – 48 |

Whoever plays first wins 45% of the rounds on the Sunken Temple, 48% on the Frozen Pass, 43% in the Ashen Ruins (about 200 rounds each).
All 12 new abilities are used. These bots don't plan around walls, smoke or the next turn of the shadow, which hurts Warden and Shade most: the full report is M1-11.

## Balance principles
- **4–7 turns of fighting per round**, 1 or 2 ultimates per hero per round, no kill from full HP in one turn.
- Target: every matchup between **45% and 55%** win-rate with humans.
- New classes follow the checklist above and the same 6-ability layout. **Tune numbers, not rules.**
