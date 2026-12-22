# Changelog

All notable changes to Sigilfall (code **and** design docs) are recorded here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versioning: [SemVer](https://semver.org/).

Until the first playable build, versions track the **design docs** (`docs-vX.Y.Z` tags).
From M0 on, the game gets its own tags (`vX.Y.Z`), see [`docs/README.md`](docs/README.md).

## [Unreleased]

## [game 0.1.0-alpha.11] — 2026-12-22

### Added
- **Two new heroes**: Aëla the archer (290 HP; every Shot gives her 2 more steps; styles Scout, Volley, Sentinel) and Ren the ronin (330 HP; Crossing dashes through the enemy and lands behind; Dance of Three Blades; styles Ronin, Whirlwind, Iaido).
- **Looks of their own for Aëla and Ren**: Aëla is a falcon (hood with a golden beak, mantle and cape of feathers, recurved bow, quiver), Ren a cherry tree in the wind (straw hat in bloom, white kimono off one shoulder, black lacquer arm, hakama dyed pink, katana and sheath). Their own faces, way of standing, attacks, ultimates and gestures.
- **Effects of their own for the spells of Aëla and Ren**: a rain of real arrows, a net that opens on the enemy, a falcon of light, iron jaws for the wolf trap; flying crescents, petals, one cut per hit of the Dance of Three Blades, a stroke then a burst for Crossing and Last Breath. Ren has his own Whirlwind move.
- **A third style for every hero**: Pyra Ash (Ember Rain, Fire Wall), Kael Colossus (Maul, Ground Slam), Warden Glacier (Ice Prison, Frost Step), Shade Blades (Knife Fan, Quickstep), Nyra Tide (Tidal Wave, Surf), Morgrave Jailer (Chains, Bloodletting). Rules 0.19.0, rulings in doc 15 §9.
- **The style is chosen in the match**: before each round, with the start tile, once the enemy hero is seen. Hidden like the tile until both are ready, then shown in the log; the default is the style of the last round (the launch screen gives the first one). Bonuses for a spell of any style of the hero can be offered; one for a spell the current style lacks is kept and marked "not in this style". The computer tries another style after a lost round.
- **Balance of the new spells** with the bots (about 2,000 matches): every new style between 41% and 59% of wins against all 24 heroes and styles, Morgrave Jailer at 59–65%. Main changes from the first numbers: Ember Rain 34–44 → 20–26, Arrow Rain 28–36 → 22–28 (cooldown 3), Wolf Trap 50 → 40, Fire Arrow 26–34 → 22–28, Heavy Arrow 40–50 → 46–58, Ren 310 → 330 HP, Crossing 20–26 → 28–36, Whirlwind 36–46 → 44–56, Flying Slash 34–42 → 40–50, Focus 20 → 30, Knife Fan 28–36 → 34–42 and slow 2, Quickstep +3 MP.
- **Hero pictures**: `tools/shot.sh <name> figure stage=1` shows a hero on a stone pedestal over a dark backdrop with a cold rim light; `heroes=pyra,warden,…` lines them up, one front view each.
- **Chat**: on the plaza, press Enter to write; the line shows as a bubble over your hero and in the chat box at the bottom left, with who came and who left. "Hide their messages" on a player's card. During a match with a friend, the same box and bubbles over the heroes, and the lines in the match log. 120 letters at most, one line per second; the relay must be published again.

### Changed
- **The six heroes, better drawn** (details kept): real fists with fingers and knuckle guards. Pyra: maroon and charcoal robes with ember trim, bronze bracers, a staff with an iron solar cage around a floating core. Warden: clearer face in a darker hood, three braids with silver rings, blue-grey fur, bronze and silver accents, an asymmetric ice spear with runes and floating shards. Shade: obsidian leather, burgundy scarf, curved dark blades with a magenta edge. Kael: clean visor slits and amber eyes, a sun-hammer with a pick, a shield with layered rays and bronze rivets. Nyra: crystal spearhead, winged guard and pommel, brown leather, pleated skirt, gold pauldrons. Morgrave: notched dark greatsword with a crimson edge and runes, a red runic crest, spiked gauntlets, shoulders that differ, mail.
- **Sanctuary of Sigils** (M2-23): the plaza becomes the first place of the game, now modeled: grass in patches, a cliff in strata down to the sea, flagstone paths, a crystal that turns over the rune ring, a gate of stone blocks with banners and braziers, stone statues with the colors of their class, reeds and lilies on the pond, flowers in the grass; soft shade in the corners and warm light round the braziers; fire, motes rising from the runes, the spray of the fountain, fireflies, falling leaves, butterflies, birds and clouds (fewer in low quality, none with "Less motion"): an island above the sea with the Great Sigil in the middle, the Gate of Duels, the six hero statues, a fountain, a pond, the training dummy (a match against the computer) and the lectern (tutorial, how to play, last match), all in one view; the mouse wheel zooms in on your hero and the view follows them. Heroes run when they go more than 3 steps away; the ring on the ground shows only where you clicked. The game opens there once you have a name; "Heroes and menu" leads to the old screen. Without internet you stay on the plaza alone, and the dummy and the lectern still work.
- **Plaza without tiles**: the plaza is one painted ground (meadow, worn paths, flagstones in the middle, round ponds, ruins set freely), with no squares; heroes walk in 8 directions, never across the corner of a ruin or a pond; rings on the ground show where the mouse points, where the hero goes and who is selected.
- **Each map its own grade**: cold shadows and warm lights on the temple, blue on the frozen pass, violet shadows in the ashen ruins; the water foams around the rocks standing in it.

## [game 0.1.0-alpha.10] — 2026-12-21

### Added
- **The plaza** (M2-21): "Online world" on the launch screen puts your hero on a shared map. Click a tile and the hero walks there; everyone online is shown with their name and in a list. Click a player, Challenge: they have 30 s to accept, then the match starts by itself through the relay, with no code to send. Players in a match show ⚔; after the match both come back where they stood. "With a code" stays under the button. The relay has a new `Plaza` object: publish it before testers can use it.

### Changed
- **Clearer board**: heroes' rims take their team's color (blue or red), so they stand out from the stones; heroes, obstacles, barrels and pillars sit on a soft dark patch instead of floating over the floor; the floor of the decorated maps is a little darker.
- **Picture**: AgX tonemapping in place of Filmic (bright floor no longer burnt out), and a haze past the far edge of the board that melts the surroundings into the sky.
- **Livelier board**: each floor stone is a little lighter or warmer than the next; tall grass bends away from the hero standing in it.
- **Smoother**: medium quality smooths edges with FXAA instead of MSAA 2x (about 1 ms less per picture at 1080p); the patches under barrels and pillars are drawn in one go.
- **No more stutter while a turn plays**: the beam of the coming shard made new materials at every step shown, 10 to 20 ms each time; frames over 33 ms went from about 25 to 5 in 30 s of play, the longest from 360 to 50 ms.
- **Spells no longer make new materials when cast**: plain colors are shared, so a cast no longer pays for new ones.
- **Heroes lit by what is around them**: warm light back from the sunlit floor on their sides, cold from the sky on top; the board itself is unchanged.
- **Lighter plaza**: its ground is painted once when it opens, not at every frame (about 2 ms less of graphics work).
- **Smoother in medium quality**: shadows with hard edges, about 1.3 ms less per picture; high quality keeps them soft.

## [game 0.1.0-alpha.9] — 2026-12-17

### Added
- **Mac build for testers**: `tools/export.sh` also makes `Sigilfall-<version>-macos.zip`, a universal app (Apple Silicon and Intel), ad-hoc signed but not notarized, with a French and English LISEZ-MOI on opening it past Gatekeeper. Mac and Windows players can play each other online.
- **Enemy card lists the statuses**: hovering the other hero shows its Power, Haste, Energy, Slow, Chill or Root and the bonus of its next basic attack, under its bonuses.

- **Winner celebration**: the winner of a round cheers under the banner; the winner of the match jumps, a column of its light rises and fireworks of its color and gold go off around it.
- **Pushed and pulled heroes are thrown**: the body lags behind the feet, dust where they leave, then a skid on landing.

### Changed
- **No MP counter over a walking hero** (the HUD still shows the MP left).
- **Tactical mode**: tall grass is a tuft of blades instead of a green box; a cracked slab is a floor tile (same grey-blue), a little smaller, with branching cracks.
- **Dashes take the shards they cross** (Flame Dash, Bull Rush, Glide and the Morgrave dash), in order, before the landing tile. The shard under the enemy stays theirs. Docs 15 §9 and 03.

### Fixed
- **Icons missing after an update**: `play.cmd` imports the new pictures and models before it starts the game, only when some have come.
- **Effects of Aëla and Ren**: the enemy no longer sees where a Wolf Trap is laid; Crossing and Last Breath cut the enemy once Ren is behind them, not the landing tile before he moves; the Falcon Arrow and the other lines strike the enemy, not the tile clicked; no more ball flying ahead of a leap, a trap, a rain or a wave.
- **The spell card goes when the mouse leaves the spell**, also while aiming (the line under the board stays), and no longer sticks when the buttons are rebuilt under the mouse.
- **Both heroes face each other** when they are put on the board, at the start of every round.
- **A hero no longer turns its back** for the rest of the match after teetering on the edge of a chasm.

## [game 0.1.0-alpha.8] — 2026-12-16

### Changed
- **Shards look better and explain themselves**: a colored glow on the floor, a bigger crystal, three sparks going round, light when one lands, and a dashed ring where the next one will fall. The mouse over a shard says what it gives and how to take it. The beam of the next shard comes down from the sky and breathes, sparks fall along it, the ghost of the shard turns in it, a wave goes out where it lands, and every shard has its full name over it (not one letter).
- **A hero who starts their turn on a shard takes it at once** (rules 0.18.5): haste and energy count for that turn. Before, it was taken at the end of the turn.
- **Comet leaves fire, Sentence always feeds** (rules 0.18.5): the Comet sets its 3×3 tiles on fire after its damage; a dodged Sentence still gives Morgrave 1 Thirst. Bots dodged both almost always (Comet hit 0.3% of the time), so dodging now costs something. Measured: Pyra 46 → 44%, Pyra Explosive 52%, Headsman 53 → 56%, within the noise.
- **Morgrave's Tyrant's Fall is a real leap**: he crouches, flies 3 m high, hangs a moment with the sword up, then crashes down on the target tile, marked by a red rune from the start. 1.4 s instead of 0.9, the camera sees the whole way, a harder shake on landing.
- **Cracked slabs in the tactical mode**: a sand tile with cracks, level with the floor. Before, the thin ice or stone of the scenery hardly showed on the black chasm under it, and a slab looked like a hole. They change with the mode (T).
- **Kept AP are shown**: at the start of a turn with AP kept from the last one, "+2 AP kept from the last turn" rises over the hero ("+2 AP: round lost" for the loser's bonus), and in the column the stars of those points pop one after the other with a ring of light ("+2 kept" under them in the wide column). `TurnReady` now says how many points were kept (`saved`).
- **Jumps and Ice Lance**: Nyra's Vault and Pyra's Blast Jump go higher the farther they go (up to 2.8 m), take a little longer and land with an effect and a small shake (an explosion for Pyra). Warden's Ice Lance is longer, gathers frost first and shatters on the target. tools/spell_movies.sh films every spell and makes one sheet per hero.

## [game 0.1.0-alpha.7] — 2026-12-15

### Added
- **Nyra looks like Nyra**: folded wings and ribbons on the spear; her spells throw lightning and a sea wave.
- **Rematch with other heroes**: the drop-down lists of the result panel are gone. "Change hero" goes back to the launch screen while the friend stays connected; there "Rematch against <friend>" starts once both asked, "Leave the friend" ends it. Playing against the computer also leaves the friend.
- **Pyra Explosive: Detonation 54 to 66** (was 49 to 61, rules 0.18.2): the weakest style, 38% of wins against the 11 others.
- **Fire deals 16 to 24** (was 20), drawn at each burn, rules 0.18.4: same average, less predictable. Ember Feet: 6 to 14. Kael's Shield Bash through fire: +16 to 24 per tile.
- **Shade: Backstab 36 to 44** (was 40 to 50) and **Morgrave: 335 HP** (was 350), rules 0.18.3: Shade won 64% and Morgrave Headsman 60% against the others; now 55% and 53%.
- **Nyra: Thrust reaches 1 more tile** (rules 0.18.1): 1 to 3 with the spear, 1 to 2 without. Measured against the 11 other styles (264 duels, Master against Master): Nyra 41% → 51%; Warden suffers against her (about 1 win in 5).
- **Tackle** (rules 0.18.0): a step that leaves a tile next to the enemy costs 1 more MP (`tackle_cost` in rules.json). Teleports, dashes and pushes are free of it. The green zone and the path count it, and the path says "tackle +1 MP". Docs 15 §2, 02 and 03.
- **Tutorial**: a "Tutorial" button on the launch screen opens 5 short lessons (move and attack, spells and cooldowns, AP and combos, line of sight, shards), one goal at a time in a band at the top right, with Restart and Skip. The spell to cast glows. Lessons live in `game/data/lessons.json`; the target is a dummy that only ends its turn, the last lesson is against the Apprentice.
- **A spell's range under the mouse**: hovering a spell button shows where it reaches, without choosing it. The range is now blue as in Dofus: the old orange vanished on sand.
- **What a status does**: the mouse over a hero's HP bar or status shapes says what each one does ("Power +30: added to the next damage of a spell").
- **AP left on End turn**: while a spell can still be cast, the button reads "End turn / 6 AP left".
- **For new players**: Kael, rated easiest, carries a "Beginner" tag and is chosen first; the computer starts at Apprentice. Saved choices are kept.
- **Ready and End turn call you**: once the start tile is shown, or nothing is left to play, the button breathes and a short note says so after 3 seconds. The Tab shortcut moved from the button to its tooltip.
- **The path in a darker green**: the tiles the hero will walk, instead of dots.
- **Out of sight, seen while aiming**: with a spell that needs a line of sight, the tiles in range but hidden are dark and crossed out, apart from the ones it can reach (like Dofus).
- **Why a click does nothing**: a spell aimed at a tile it can't reach says why on that tile: too far or too close (with the range), only in a straight line, hidden in the tall grass, or what blocks the view (smoke, tall grass, wall, pillar, ice wall).

## [game 0.1.0-alpha.6] — 2026-12-14

### Added
- **Buffs and slow seen on the board**: a shape each beside the HP bar (power ▲, haste », energy ◆, slow ▼); before, only the HUD listed them.
- **Chill seen on the board**: one ice crystal at the feet per point of chill, all three when rooted; before, only the HUD showed it.

### Fixed
- **Rising text over the name, not on it**: the cost or damage starts just above the name and grows upward (seen on Earthbreaker).
- **Names that stay apart in melee**: two heroes side by side have their name and health stacked, not on top of each other, and a damage number rises above both.

## [game 0.1.0-alpha.5] — 2026-12-14

### Added
- **AP and MP you can read at a glance**: AP are yellow stars, MP green tilted squares like the tiles, in the column, on the enemy card and on the cost of each spell. Casting floats "−3 AP" over the hero, walking "−2 MP", and a shield gained "+35 shield".
- **Blows you see**: a critical hit flashes gold on the target with a star of sparks, its number pops (bigger, then settles) and the edges of the screen glow gold. A hero pushed into an obstacle throws stone bits and dust and cracks the ground, and the camera jolts; pushed to the edge of a chasm, it sways over the void while pebbles fall. A shard taken rises in a column of its color, and each Sigil stack is a violet glow turning around the hero ("+1 Sigil"). "Reduce motion" keeps the flashes, without the pop or the sway, and dims the glow.
- **Cracks in the ground** come alive in every effect that has them: they race out from the point, bend and fork in a new pattern each time, glow with the color of the spell while they open (ember, gold, blood), then go dark and close before they fade.
- **Spells with more craft**: a magic circle draws itself under the hero while a spell is prepared (circles, runes, a turning star), tightens and flares when it goes. A light grows in the hand, and what flies leaves from it with a flash, glows white in the color of the spell, lights the board on its way and points where it goes. After the blow, embers, frost or motes float up and go out. A hit hero is flattened an instant, and a fallen hero raises dust, then a column of its color.
- **Clearer blows**: the enemy card hides while a spell plays, a hit hero flashes briefly in the color of the spell instead of turning all white, the fire trail is finer with a thin smoke, and what shines has a halo in Medium quality too.
- **A livelier board**: dust under the feet (sparks when dashing, grit when pushed), golden dust, snow or embers and ash floating over each map, burnt and frozen ground that stays 3 turns and fades, damage numbers that grow and pop with the blow, a short blur out from a hard blow and the air trembling over fire.
- **Board and heroes easier to read**: the tiles you can reach or aim at are light in the middle with a bright rounded edge and breathe gently, a dashed ring turns under the hero whose turn it is, and each hero has its own aura (embers, frost, smoke, blood, gold, foam).
- **Auras you can see**: bigger, there from the start of the match and following the hero; blue frost for Warden and violet motes for Shade, that were lost on white and dark. The air over fire trembles a little more. The blur of a hard blow is a smooth streak, a third weaker, instead of copies in steps.
- **Aim at a hero by its head**: while a spell can hit a hero, its whole body, head to feet, picks its tile; before, only the feet did and a click on the chest aimed at the tile behind.
- **Tile marks with a dark contour**: reach and range read on the light tactical ground too (seen in a real match).
- **A clean stage while a spell plays**: the spell card and "click the board" go as soon as the spell is cast, not after its animation.
- **Warmer flames**: a red rim, orange and a yellow heart instead of white spots that looked like holes, on spells and burning tiles. Lightning Rod's flash no longer veils half the board.
- **Hits you can still read**: the flash and the light of a blow no longer burn the heroes white (Shield Bash on Kael), the enemy card hides while you aim too, and floating numbers start above the hero's name.
- **End of the match**: how close it was ("You were 14 HP short"), your report (damage per spell, damage given, best turn, shards) against your averages with this hero, and the rematch can change hero or style, with a friend too.

### Changed
- **Spell card in combat**: the key moves from the icon to the card, which stays while the spell is aimed (chosen with a key too); cost, range and wait as tags, numbers in color (damage red, shield blue, healing green), the critical chance on its own line. A line under the board recalls the spell and how to cancel.
- **Pushes hurt by the tiles left** (rules 0.17.0), like Dofus: stopped by an obstacle or at a chasm, 13–17 damage per tile the push still had to go, the blocked one included, for every spell (before: 20 to 40 by spell, 30 at a chasm). Brutal Impact: +5 per tile left instead of +15.
- **Shields drawn** (rules 0.17.0): Iron Skin, Earthbreaker, Ember Shield and Frost Ward give 25–45 instead of 40, High Guard 35–55 with the spear and 25–45 without, never doubled by a critical hit. Bonuses and shards keep their fixed shields.
- **Decor in front of a hero** is less see-through: more than half of it stays drawn, its sides stay whole so its shape shows, and a pale cold light marks it.
- **A shield for each hero**: gold plates with a glint for Kael, rising flames for Pyra, ice facets and frost for Warden, ripples for Nyra, turning shadow for Shade, beating veins for Morgrave. It grows in with a flash and bursts in its own colour when it breaks.

## [game 0.1.0-alpha.4] — 2026-12-13

### Changed
- **Pyra** (rules 0.16.0): Fireball 28–36, and Fire Bolt +10 to 20 on an enemy in fire (drawn, never doubled by a critical hit).
- **Shade**: her Dagger reaches 3 tiles (26–34 next to her, 18–26 further), her shadow stays 3 turns, and the Illusionist's Trap reaches 4 tiles.

## [game 0.1.0-alpha.3] — 2026-12-13

### Changed
- **Balance of the 6 heroes, second pass**: Nyra hits harder (Thrust 30–38, 20–26 without the spear; Throw 44–56; Recall 48–60 and allowed in the turn of the Throw; Vault 1 AP; High Guard 50, 40 without the spear). Pyra: Fireball 26–32, +10 in fire. Kael: Shockwave 40–50, War Cry +30. Shade: Backstab 40–50, Exploding Shadow 60–76. Morgrave: 350 HP, Steel Bite 34–42, Red Waltz 40–50, Quench 30–38 +18 per Thirst, Crimson Harvest 30–38 healing 15 per Thirst, Sentence 74–92.
- **Balance** (rules 0.13.0), measured on 672 matches between bots: heroes win 40 to 62% of theirs, against 4 to 88% before. Fire Bolt 20–26 at range 2–4, Fireball 31–39, Detonation 49–61; Shade 300 HP, Trap 60, Exploding Shadow 52–68 with cooldown 2; Shockwave 35–45; Ice Lance 26–34, +10 on Chill.

### Added
- **Three levels for the computer** (M1-10): Apprentice plans only its own turn, misjudges it (±30%) and plays a worse plan 15% of the time, without wasting its ultimate; Duelist foresees your answer, ±10% and 5%; Master foresees it without mistakes. Chosen under PLAY on the launch screen, kept for next time; the computer's name shows its level.
- **Balance tournament** `tools/balance/tournament.sh` (or `tournament.cmd`, double-click): every hero and style against the others, at the 3 levels against themselves and each other, then one report page: duels out of 40–60%, wins by duel and by level, first player, length of the rounds, damage and spells of each hero, maps.
- **Morgrave, the cursed knight**, sixth hero (M1-27, first version): his sword Redmaw drinks with each blow that lands, up to 3 Thirst, then lets it all out. No shield. Two styles: Bloodbound gives his blood to strike harder, Headsman announces his blow one turn ahead and heals. Simple model. Rules 0.15.0.
- **Nyra, the lancer**, fifth hero (M1-25, first version): her spear stays planted where she throws it, then comes back through whoever stands on its way, or she leaps to it. Simple model with a face of her own (narrow sea-green eyes, straight brows, marks of gold, tanned skin). Two styles: Skylancer calls the spear back; Tempest leaves it planted as a lightning rod (Lightning Rod, Arc). Rules 0.14.0.
- **Kael, Warden and Shade in detail**: same look and colors, with engraved and riveted plates, feathered wings and a sun on the cape for Kael; locks of fur, a long braided beard and a snowflake on the cape for Warden; a scarf with two flying tails, a moon on the cape, knives and buckles for Shade. Capes, scarf and beard follow their moves; each has two gestures while waiting.
- **Pyra in detail**: same colors, a softer face with amber eyes, a crown of curved flames, long hair made of many locks, and a coat with gold braid, sewn flames, buckles, straps and a pouch. Her hair and coat follow her moves; while waiting she plays with a flame or spins her staff (not with "reduce motion").
- **Developer tools**: `tools/shot.sh` (a picture of any screen or spell), `tools/fps.sh` (speed, compared with another commit), `tools/online.sh` (a whole match through the relay), `tools/balance/styles.sh` (the 8 heroes against each other, with a bot that foresees the enemy's answer).

## [game 0.1.0-alpha.2] — 2026-12-12

### Added
- **Smoother game** (M2-20): the same picture for less work, and a 3D picture that shrinks a little by itself when the graphics chip is too hot to follow.
- **Hero choice redesigned** (M2-19): a row of eight places (four heroes to come), styles and spells with their icons, and a scene that takes the color of the hero.
- **Two styles per hero** (M1-21): the second one changes two spells. Explosive Pyra, Frost Warden, Illusionist Shade with traps the enemy can't see, Breaker Kael. Chosen under the hero on the launch screen. Rules 0.12.0.
- **Start tiles chosen at the same time** (M1-23): nobody waits for the other one, and the two tiles are shown together. Nine tiles per player instead of three, different on each map. Rules 0.11.0.
- **Entrance and victory** (M2-18): each hero is presented before the first turn (any key skips it); at the end, the winner raises their weapon next to a table of what both players did.
- **Living scenery** (M1-20): barrels that blow up, cracked pillars that fall on whoever is behind, cracked slabs and thin ice that give way. They set each other off, and the board shows who will be hit before the click. Rules 0.10.0.
- **Staged ultimates** (M2-17): the world gets dark, the camera comes near, the name of the spell appears, each hero has its own gesture.
- **New spell effects** (M2-17): flames, smoke, sparks, blade strokes, shock waves and burnt ground for the 24 spells, the burning tiles, the smoke and the comet.
- **Light and horizon** (M2-16): low warm sun, long shadows, mist, and far rocks around the three maps.
- **Camera that frames the duel** (M2-16): the two heroes and every tile to click. The wheel still shows the whole board.
- The mouse over the enemy shows on the board where it can walk.
- **Final models of the four heroes** (M2-05, M3-01, M3-02): a face for Pyra, flames, antlers, scarf, winged helmet, new weapons, and a way of standing for each.

### Changed
- The tiles a hero can walk to are green, like the MP.

## [game 0.1.0-alpha.1] — 2026-12-12

### Added
- **Play with a friend anywhere** (M2-15): one creates the match and gets a 5-letter code, the other types it. A small relay on Cloudflare passes the messages.
- **Frozen Pass and Ashen Ruins in 3D** (M3-04, M3-05): each map has its own floor, obstacles, tall grass, holes, border, scenery and light. The holes of the Pass are now one lake.
- **Top bar and column in relief**: carved stone, metal rims, glass gems for points and rounds won, a glass tube for HP, a medallion for the time.
- **Bonus between rounds**: after each round except the last, keep one of three bonuses until the end of the match, the loser first. 8 for all heroes, 2 more for each.
- **Blows you can feel**: an effect for each of the 24 spells, a short stop and a recoil when a blow lands, camera shake on strong and critical hits, a close-up in slow motion on the final blow. "Reduce motion" setting.
- `tools/export.sh` builds the Windows game to share. The version shows on the launch screen.
- **Warden**, the control hero: Chill that adds up until the enemy can't walk, ice walls to raise in two clicks then blow up, a slide, a blizzard.
- **Shade**, the assassin: a shadow to swap with, a teleport, smoke that hides and protects, a finishing blow.
- Placeholder 3D outfits and effects for both, and their walls, smoke and shadow in every view.
- **Two maps**, Frozen Pass and Ashen Ruins, with a test of the map design rules on every map.
- **Map choice** on the launch screen, with a small preview, or random. With a friend, the host's choice counts.
- Godot MCP server in `.mcp.json` (needs Node.js and the `GODOT` variable): the agent can run the game and read its errors.
- Blender MCP server in `.mcp.json` (needs uv and the MCP for Blender add-on 2.3.1), for art from milestone M2.
- [18 — Backlog](docs/18-backlog.md): every open task with steps, priority, size and acceptance, same text as the board cards. `tools/backlog.mjs` creates and updates the cards; `/next-task` builds the top card of the Ready column.
- **Launch screen**: animated hero portraits, the chosen hero in 3D to turn around, description, strengths and spells, player name, settings (language, animation speed, quality, full screen, board, timer).
- **One player per window**: against the computer, or against a friend in another window, on the same PC or network.
- Player names above the heroes, in the panels and in the log.
- `tools/board.sh`: moves cards on the project board.
- Rules engine in `game/core/` for Pyra and Kael: data loading, movement, line of sight, abilities, shards, rounds, replays.
- Playable match: spawn pick, movement, exact damage preview, timer, log, replay of the last match, English and French. Start it with `play.cmd`.
- Isometric graybox board with simple volumes; `V` switches to the view from above.
- Debug panel (`F3`): seed, state, line of sight, and saving or loading a situation. Files in `game/tests/scenarios/` are replayed by the tests.
- Playable 3D view (default): toon shading, shadows, camera with 4 angles (`A`/`D`) and 3 zoom levels (wheel), animated placeholder heroes. `V` switches to the graybox views.
- 3D quality setting, and the Mobile renderer ([ADR-0015](docs/decisions/ADR-0015-mobile-renderer.md)): 67 fps at 1080p on an Intel UHD 620 instead of 26.
- Sunken Temple map made in Blender from scripts (`tools/blender/`): floor, obstacles, chasms, grass, columns, water, shards.
- Tactical mode (`T`): the board without decoration.
- Shared humanoid skeleton, placeholder body, outfits for Pyra and Kael, and 10 animations, also built from a Blender script. Walking is slower (0.24 s per tile) and heroes fall before they fade.
- [17 — M2 tasks](docs/17-m2-tasks.md) and [ADR-0014](docs/decisions/ADR-0014-start-m2-early.md): M2 starts before the M0 playtest.

### Changed
- **Match interface**: one column with the animated portrait, HP (red), AP (yellow), MP (green) and an icon per spell. Thin or wide (`C`), left or right (`X`). The enemy's HP, shield, AP and MP show under the mouse. Log (`L`) and controls (`H`) are hidden at first.
- **Damage ranges and critical hits**: a spell deals between two numbers (26 to 34 for example), with a 5 to 15% chance of ×1.5 damage ([ADR-0018](docs/decisions/ADR-0018-damage-ranges-and-critical-hits.md)).
- Heroes start each round on a default tile; the player can pick another one, then confirms with "Ready".
- **Bigger numbers**: everything about health is multiplied by 10 (HP, damage, shields, heals, Sigil stacks, Sigil Burn).
- **Shards** land on any tile away from both heroes, and are taken by walking over them ([ADR-0017](docs/decisions/ADR-0017-shards-anywhere.md)).
- **Action points** replace "one action and one Swift": 6 per turn for any combo of spells, up to 2 kept for the next turn. The ultimate is a spell like the others at 6 AP, without its own gauge ([ADR-0016](docs/decisions/ADR-0016-action-points.md)).
- **New kits.** Pyra: burning ground, Comet that lands on her next turn. Kael: Chain Hook, harder pushes, Iron Skin that rewards him when an attack breaks it. Warden and Shade redesigned on paper. More HP for everyone.
- The turn change is a short message: no more click to start. 45 s per turn instead of 30.
- The Charge shard is now Energy (+AP next turn). The round loser starts with 2 AP kept.
- `tools/balance/run.sh` plays bots on the real engine and replaces `DuelSim.java`.

### Removed
- Two players sharing one window.
- Taking back a move.

## [docs-0.4.0] — 2026-12-12
Precise enough to start coding. First version pushed to Git.

### Added
- [15 — Rules reference](docs/15-rules-reference.md): turn order, line of sight algorithm, damage order, edge cases, test values.
- [16 — M0 tasks](docs/16-m0-tasks.md): ordered tasks with files and acceptance tests.
- Game data in `game/data/`: rules, shards, the 4 classes, AI personalities, one graybox map.
- **Sigil Burn** from round-turn 13: every round is guaranteed to end ([ADR-0010](docs/decisions/ADR-0010-sigil-burn.md)).
- AI developer agent: `CLAUDE.md`, `.claude/agents/`, `.claude/skills/` ([ADR-0013](docs/decisions/ADR-0013-ai-dev-agent.md)).
- `tools/test.sh` (short test output) and `tools/balance/DuelSim.java` (bot-vs-bot simulator).

### Changed
- Shards are collected by **ending your turn** on them, and the first one lands on round-turn 2 instead of 1 ([ADR-0009](docs/decisions/ADR-0009-shard-pickup-and-timing.md)).
- Shards land before the second player's turn, and the round loser now plays second (was first), still with +2 ult charge.
- Haste shard: +3 Move next turn (was +2 this turn and next).
- Map sizes are odd × odd: standard 17×13 (was 16×12), compact 13×11, epic up to 21×15 ([ADR-0011](docs/decisions/ADR-0011-odd-grids.md)).
- Spawn distance (11–14) is the Manhattan distance between any P1 and any P2 spawn.
- A unit pushed into a chasm stays on the last floor tile (was: nearest free tile).
- Smaller launch scope: 14 creator meshes, live online and mobile after launch ([ADR-0012](docs/decisions/ADR-0012-launch-scope.md)).
- Online: the seed stays on the server; shard rolls are sent when the beam appears.

### Fixed
- Example map now follows the size, symmetry, spawn and obstacle rules.
- Default camera zoom fits the whole map and the HUD at 1080p.

### Removed
- `tools/balance/ttk_sim.py`, replaced by the duel simulator.

### Known issues
- Class numbers are unchanged placeholders. Simulations show Kael is much too strong and Shade much too weak ([14](docs/14-assessment.md) §1).

## [docs-0.3.0] — 2026-12-12
Design overhaul, full documentation set ready to start development.

### Added
- **Swift abilities**: each class has exactly one ability that does not use the action ([ADR-0002](docs/decisions/ADR-0002-swift-abilities.md)).
- **Sigil stacks**: every shard gives +1 damage for the rest of the round, max 3 ([ADR-0003](docs/decisions/ADR-0003-sigil-stacks.md)).
- **Greater Shards** from round-turn 9 (double effect).
- Terrain types: chasm/water (blocks movement, not LoS) and tall grass (blocks LoS).
- Comeback rule: round loser moves first with +2 ult charge.
- Turn timer reserve: 30 s per turn + 60 s per round.
- Kael is an official launch class (4 classes).
- Docs 03–14, ADRs 0001–0008, doc templates, versioning policy.
- Balance tool `tools/balance/ttk_sim.py`.

### Changed
- Basic attacks 2 → 3 damage; HP: Pyra 18, Warden 20, Shade 16, Kael 22.
- Shields are weaker and **expire** after the opponent's next 2 turns.
- Ultimate ready at **6** charges (was 5); damage charge max once per turn.
- Inferno ignores walls/smoke and destroys Frozen Walls.
- Standard map 16×12 (was 20×14); first shard at the center on turn 1.
- Mend shard heals 3 (was Life, 6); Charge shard +2 (was +3).
- Roadmap: 2D graybox first, async online before live ([ADR-0005](docs/decisions/ADR-0005-graybox-first.md), [ADR-0006](docs/decisions/ADR-0006-async-before-live.md)).
- Target match length 15–25 min (was 15–30).

### Removed
- Persistent shields ("persists until used").

## [docs-0.2.0] — 2026-12
Snapshot: [`docs/archive/v0.2/`](docs/archive/v0.2/sigilfall-design-doc.md).
- Character personalization, Dofus-scale maps, 3D presentation, Sigil Shards.

## [docs-0.1.0]
- Core concept: 8×8 grid, 3 classes, flat 2D.
