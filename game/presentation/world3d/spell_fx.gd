class_name SpellFx
extends Node3D
## What each spell draws: while the hero prepares it, then when it hits (docs/05 section 7).
## Everything lives a short time and removes itself. The durations follow the speed of the animations.

const FX: Shader = preload("res://assets/shaders/fx.gdshader")
const EMBER: Color = Color("ff7a1e")
const YOLK: Color = Color("ffc861")
const GOLD: Color = Color("f5bd42")
const STONE: Color = Color("a39a8a")
const DUST: Color = Color("cdbf9f")
const SOOT: Color = Color("4a3a38")
const FROST: Color = Color("dff6ff")
const ICE: Color = Color("5cbcf2")
const VIOLET: Color = Color("8a5be0")
const DARK: Color = Color("3a2466")
const BLOOD: Color = Color("ff2f55")
const SEA: Color = Color("35d0c0")
const FOAM: Color = Color("c9fff5")
const SEA_DEEP: Color = Color("1d5f68")
const LEAF: Color = Color("9ed35a")
const PETAL: Color = Color("ffb3c8")
const FEATHER: Color = Color("d8f0a0")
const THORN: Color = Color("4f7a34")
const ROPE: Color = Color("eadbab")
const STEEL: Color = Color("8d97a8")

enum Bit { SPARK, SHARD, PUFF, FLAME, FLAKE, EMBER, PETAL, FEATHER }
## Shapes of the shader.
enum Shape { HALO, PUFF, FLAME, STREAK, STAR, WAVE, CUT, STAIN, COLUMN, SIGIL, PETAL, FEATHER }

## How much each one hides what is behind: 0 = only adds light, 1 = matter.
const SOLID: Dictionary[Shape, float] = {Shape.HALO: 0.0, Shape.PUFF: 1.0, Shape.FLAME: 1.0, Shape.STREAK: 0.6, Shape.STAR: 0.3,
	Shape.WAVE: 0.75, Shape.CUT: 0.75, Shape.STAIN: 1.0, Shape.COLUMN: 0.4, Shape.SIGIL: 0.0,
	Shape.PETAL: 1.0, Shape.FEATHER: 1.0}

## Height of the middle of a hero, where most hits land.
const CHEST: float = 1.0
## Burnt, frozen or bloody ground stays this many turns, fading a little at each, and no more than this many at once.
const MARK_TURNS: int = 3
const MARKS_MAX: int = 24
## Heat over fire bends the picture: at most this many places at once (the shader of the picture has as many).
const HEAT_PLACES: int = 4
## Sigil under a hero who prepares a spell that has no bigger one.
const SMALL_SIGIL: float = 0.75
## Strength of a flash of light where a spell hits.
const FLASH_STRENGTH: float = 0.6
## Cracks reach their tips in x + radius × y seconds, then their light goes in this time.
const CRACK_SPREAD: Vector2 = Vector2(0.14, 0.05)
const CRACK_GLOW: float = 0.4
## Two for each of the nine tiles.
const RAIN_ARROWS: int = 18

## Per spell ("class_ability"): steps while it is prepared, then when it hits. First the kind of effect, then
## where: "self", "target" or "line" (from the hero to the last tile), then its color, size and number of bits.
const PREPARE: Dictionary[StringName, Array] = {
	&"pyra_basic": [["gather", "self", EMBER, 0.5, 8]],
	&"aela_arrow_rain": [["volley", "self", LEAF, 1.0]],
	&"aela_hawk_arrow": [["rune", "self", LEAF, 1.7], ["gather", "self", YOLK, 2.0, 40]],
	&"ren_flying_slash": [["air_slash", "self", FROST, 1.0]],
	&"ren_last_breath": [["rune", "self", PETAL, 1.7], ["petals", "self", PETAL, 1.2, 16]],
	&"ren_focus": [["gather", "self", PETAL, 1.2, 24]],
	&"pyra_fireball": [["gather", "self", EMBER, 0.9, 14]],
	&"pyra_comet": [["rune", "self", EMBER, 1.2], ["gather", "self", YOLK, 1.0, 14]],
	&"pyra_inferno": [["rune", "self", EMBER, 1.7], ["gather", "self", EMBER, 2.2, 46], ["flames", "self", EMBER, 1.2, 16]],
	&"kael_earthbreaker": [["rune", "self", GOLD, 1.5], ["gather", "self", GOLD, 1.8, 30], ["dust", "self", DUST, 1.1, 10]],
	&"warden_frozen_wall": [["rune", "self", ICE, 0.9]],
	&"warden_ice_lance": [["gather", "self", FROST, 1.0, 16], ["flakes", "self", FROST, 0.8, 8]],
	&"warden_blizzard": [["rune", "self", ICE, 1.7], ["gather", "self", FROST, 2.6, 46], ["flakes", "self", FROST, 2.2, 40]],
	&"shade_backstab": [["gather", "self", VIOLET, 0.6, 8]],
	&"shade_assassinate": [["rune", "self", BLOOD, 1.2], ["gather", "target", DARK, 1.6, 26], ["dust", "self", DARK, 1.2, 14]],
	&"nyra_basic": [["gather", "self", SEA, 0.5, 8]],
	&"nyra_spear_throw": [["gather", "self", SEA, 0.8, 14], ["flakes", "self", FOAM, 0.7, 6]],
	&"nyra_recall": [["gather", "target", SEA, 0.8, 12]],
	&"nyra_vault": [["dust", "self", DUST, 0.7, 6], ["gather", "target", FOAM, 0.6, 8]],
	&"nyra_high_guard": [["gather", "self", GOLD, 1.0, 14]],
	&"nyra_lightning_rod": [["gather", "target", YOLK, 1.2, 18], ["smoke", "target", SOOT, 0.9, 6]],
	&"nyra_arc": [["gather", "self", YOLK, 0.8, 12], ["gather", "target", YOLK, 0.7, 10]],
	&"morgrave_red_waltz": [["gather", "self", BLOOD, 0.9, 12]],
	&"morgrave_quench": [["gather", "self", BLOOD, 1.1, 18]],
	&"morgrave_sentence": [["rune", "self", BLOOD, 1.0]],
	&"morgrave_tyrants_fall": [["rune", "target", BLOOD, 1.6], ["gather", "self", BLOOD, 2.2, 40], ["dust", "self", DARK, 1.2, 12]],
	&"nyra_skylance": [["rune", "self", GOLD, 1.6], ["gather", "self", SEA, 2.2, 40], ["pillar", "self", FOAM, 0.6], ["flakes", "self", FOAM, 1.6, 20]],
}
const HIT: Dictionary[StringName, Array] = {
	&"pyra_basic": [["flash", "target", EMBER, 0.8], ["flames", "target", EMBER, 0.7, 8], ["sparks", "target", YOLK, 1.0, 14]],
	&"pyra_fireball": [["flash", "target", EMBER, 1.7], ["flames", "target", EMBER, 1.4, 18], ["sparks", "target", YOLK, 1.7, 26], ["ring", "target", EMBER, 1.8],
		["smoke", "target", SOOT, 1.1, 8], ["scorch", "target", SOOT, 1.5]],
	&"pyra_comet": [["sparks", "self", EMBER, 1.6, 20], ["pillar", "self", YOLK, 0.5], ["flames", "self", EMBER, 0.9, 10]],
	&"pyra_ember_shield": [["ring", "self", EMBER, 1.2], ["flames", "self", EMBER, 1.0, 14], ["sparks", "self", YOLK, 0.9, 16]],
	&"pyra_flame_dash": [["flash", "self", EMBER, 1.0], ["flames", "self", EMBER, 1.1, 14], ["sparks", "self", EMBER, 1.2, 16], ["scorch", "self", SOOT, 0.9]],
	&"pyra_inferno": [["inferno", "line", EMBER, 1.0]],
	&"kael_basic": [["cut", "target", YOLK, 1.0], ["flash", "target", YOLK, 0.7], ["star", "target", YOLK, 0.9], ["sparks", "target", GOLD, 0.9, 10]],
	&"kael_shield_bash": [["flash", "target", YOLK, 1.0], ["star", "target", YOLK, 1.4], ["ring", "target", GOLD, 1.3], ["dust", "target", DUST, 1.0, 10],
		["sparks", "target", GOLD, 1.1, 14]],
	&"kael_chain_hook": [["star", "target", FROST, 1.0], ["sparks", "target", FROST, 1.0, 12], ["dust", "target", DUST, 0.8, 6]],
	&"kael_iron_skin": [["ring", "self", GOLD, 1.2], ["pillar", "self", GOLD, 0.55], ["sparks", "self", GOLD, 0.9, 16], ["flash", "self", GOLD, 1.2]],
	&"kael_bull_rush": [["dust", "self", DUST, 1.3, 14], ["cracks", "self", STONE, 0.8]],
	&"kael_earthbreaker": [["earthbreaker", "self", GOLD, 1.0]],
	&"warden_basic": [["flash", "target", ICE, 0.7], ["shards", "target", FROST, 0.9, 12], ["flakes", "target", FROST, 0.7, 8]],
	&"warden_frozen_wall": [["flakes", "target", FROST, 1.2, 14], ["shards", "target", ICE, 0.9, 10], ["scorch", "target", FROST, 1.1]],
	&"warden_shatter": [["flash", "target", FROST, 1.5], ["star", "target", FROST, 1.5], ["shards", "target", ICE, 1.9, 34], ["ring", "target", FROST, 1.9],
		["flakes", "target", FROST, 1.5, 18]],
	&"warden_frost_ward": [["ring", "self", ICE, 1.2], ["pillar", "self", ICE, 0.5], ["flakes", "self", FROST, 1.0, 18]],
	&"warden_glide": [["flakes", "self", FROST, 1.1, 14], ["dust", "self", FROST, 0.8, 8]],
	&"warden_blizzard": [["blizzard", "self", FROST, 1.0]],
	&"shade_basic": [["cut", "target", BLOOD, 0.9], ["sparks", "target", BLOOD, 0.8, 8]],
	&"shade_backstab": [["cut", "target", BLOOD, 1.2], ["cut_back", "target", VIOLET, 1.2], ["flash", "target", VIOLET, 0.9], ["sparks", "target", BLOOD, 1.1, 16]],
	&"shade_shadow_swap": [["dust", "self", DARK, 1.2, 14], ["dust", "target", DARK, 1.2, 14], ["beam", "line", VIOLET, 0.2]],
	&"shade_smoke_bomb": [["dust", "self", DARK, 2.0, 26], ["ring", "self", VIOLET, 1.9], ["flash", "self", VIOLET, 1.1]],
	&"shade_shadow_step": [["dust", "self", DARK, 1.2, 16], ["dust", "target", DARK, 1.0, 10], ["sparks", "target", VIOLET, 0.9, 10]],
	&"shade_assassinate": [["assassinate", "target", BLOOD, 1.0]],
	&"pyra_detonation": [["flash", "target", EMBER, 2.1], ["star", "target", YOLK, 1.9], ["ring", "target", EMBER, 1.6], ["sparks", "target", YOLK, 2.0, 34],
		["smoke", "target", SOOT, 1.3, 12], ["scorch", "target", SOOT, 1.2]],
	&"pyra_blast_jump": [["flash", "self", EMBER, 1.3], ["flames", "self", EMBER, 1.2, 16], ["smoke", "self", SOOT, 1.0, 8], ["dust", "self", DUST, 1.2, 10],
		["scorch", "self", SOOT, 0.9]],
	&"pyra_blast_jump_lands": [["flash", "self", EMBER, 1.8], ["star", "self", YOLK, 1.5], ["ring", "self", EMBER, 2.0], ["flames", "self", EMBER, 1.4, 18],
		["sparks", "self", YOLK, 1.7, 26], ["cracks", "self", STONE, 1.0, EMBER], ["scorch", "self", SOOT, 1.4]],
	&"warden_nova": [["ring", "self", FROST, 2.9], ["ring", "self", ICE, 2.2], ["flakes", "self", FROST, 2.4, 40], ["scorch", "self", FROST, 2.4],
		["shards", "target", ICE, 1.0, 12], ["flash", "target", ICE, 1.0]],
	&"warden_ice_lance": [["flash", "target", FROST, 1.7], ["star", "target", ICE, 2.0], ["shards", "target", ICE, 2.0, 40], ["ring", "target", FROST, 1.6],
		["cracks", "target", STONE, 0.9, ICE], ["flakes", "target", FROST, 1.4, 18], ["scorch", "target", FROST, 1.1]],
	&"shade_trap": [["dust", "self", DARK, 0.9, 8], ["dust", "target", DARK, 0.6, 6]],
	&"shade_shadow_burst": [["flash", "target", VIOLET, 2.3], ["ring", "target", VIOLET, 2.0], ["dust", "target", DARK, 2.0, 24], ["sparks", "target", VIOLET, 1.9, 28],
		["scorch", "target", DARK, 1.6]],
	&"kael_war_cry": [["ring", "self", GOLD, 1.9], ["ring", "self", YOLK, 1.2], ["pillar", "self", GOLD, 0.5], ["sparks", "self", YOLK, 1.4, 24]],
	&"kael_shockwave": [["shockwave", "line", GOLD, 1.0]],
	&"morgrave_basic": [["cut", "target", BLOOD, 1.4], ["flash", "target", BLOOD, 0.9], ["sparks", "target", FROST, 1.0, 14]],
	&"morgrave_red_waltz": [["ring", "self", BLOOD, 2.1], ["ring", "self", FROST, 1.6], ["sparks", "self", BLOOD, 2.0, 34], ["dust", "self", DUST, 1.5, 14]],
	&"morgrave_black_rush": [["dust", "self", DARK, 1.3, 16], ["sparks", "target", BLOOD, 0.9, 10]],
	&"morgrave_blood_tithe": [["pillar", "self", BLOOD, 0.5], ["ring", "self", BLOOD, 1.1], ["sparks", "self", BLOOD, 1.1, 22]],
	&"morgrave_quench": [["shockwave", "line", BLOOD, 1.0], ["flash", "target", BLOOD, 1.6], ["cut", "target", FROST, 1.7]],
	&"morgrave_sentence": [["pillar", "self", BLOOD, 0.4], ["sparks", "self", BLOOD, 1.0, 14]],
	&"morgrave_crimson_harvest": [["cut", "target", BLOOD, 1.4], ["cut_back", "target", BLOOD, 1.4], ["sparks", "target", BLOOD, 1.2, 18], ["ring", "self", BLOOD, 1.1]],
	&"morgrave_tyrants_fall": [["dust", "self", DARK, 1.5, 18], ["flash", "target", BLOOD, 2.4], ["star", "target", FROST, 2.0], ["ring", "target", BLOOD, 2.6], ["cracks", "target", STONE, 1.6, BLOOD],
		["sparks", "target", BLOOD, 2.2, 40], ["dust", "target", DUST, 1.8, 20]],
	&"sentence_lands": [["shockwave", "line", BLOOD, 1.0], ["flash", "target", BLOOD, 2.0], ["star", "target", FROST, 1.8], ["cracks", "target", STONE, 1.2, BLOOD], ["dust", "target", DUST, 1.4, 14]],
	&"nyra_basic": [["star", "target", FOAM, 1.0], ["flash", "target", SEA, 0.8], ["ring", "target", SEA, 0.7], ["sparks", "target", GOLD, 1.0, 12]],
	&"nyra_spear_throw": [["flash", "target", SEA, 1.3], ["star", "target", FOAM, 1.6], ["sparks", "target", GOLD, 1.4, 20], ["ring", "target", SEA, 1.3],
		["cracks", "target", STONE, 0.8, SEA], ["dust", "target", DUST, 0.9, 10], ["flakes", "target", FOAM, 0.9, 8]],
	&"nyra_recall": [["beam", "line", SEA, 0.35], ["flash", "self", FOAM, 0.9], ["ring", "self", SEA, 1.0], ["sparks", "self", FOAM, 1.0, 14], ["sparks", "target", SEA, 0.9, 10]],
	&"nyra_vault": [["dust", "self", DUST, 1.1, 10], ["flakes", "self", FOAM, 0.8, 8]],
	&"nyra_vault_lands": [["ring", "self", SEA, 1.5], ["ring", "self", GOLD, 0.9], ["flash", "self", SEA, 1.0], ["flakes", "self", FOAM, 1.3, 16],
		["sparks", "self", FOAM, 1.1, 16], ["dust", "self", DUST, 1.1, 10]],
	&"nyra_lightning_rod": [["lightning_rod", "target", YOLK, 1.0]],
	&"nyra_arc": [["lightning", "line", YOLK, 0.26], ["flash", "target", YOLK, 1.0], ["sparks", "target", YOLK, 1.2, 18], ["flash", "self", FOAM, 1.0], ["sparks", "self", YOLK, 0.9, 12]],
	&"nyra_high_guard": [["ring", "self", SEA, 1.3], ["ring", "self", GOLD, 0.8], ["pillar", "self", GOLD, 0.5], ["flash", "self", SEA, 1.0], ["flakes", "self", FOAM, 1.3, 18], ["sparks", "self", GOLD, 1.0, 14]],
	&"nyra_skylance": [["skylance", "line", FOAM, 1.0]],
	&"aela_basic": [["flash", "target", LEAF, 0.9], ["sparks", "target", LEAF, 1.0, 12]],
	&"aela_heavy_arrow": [["flash", "target", LEAF, 1.5], ["star", "target", GOLD, 1.5], ["sparks", "target", LEAF, 1.5, 22], ["dust", "target", DUST, 1.0, 10]],
	&"aela_hobbling_arrow": [["flash", "target", LEAF, 1.0], ["thorns", "target", THORN, 0.4], ["ring", "target", LEAF, 0.9], ["sparks", "target", LEAF, 1.0, 12]],
	&"aela_hawk_eye": [["falcon_watch", "self", YOLK, 1.0], ["ring", "self", LEAF, 1.4], ["pillar", "self", LEAF, 0.4], ["feathers", "self", FEATHER, 1.0, 8]],
	&"aela_leap": [["dust", "self", DUST, 1.0, 10], ["ring", "self", LEAF, 1.0], ["feathers", "self", FEATHER, 1.2, 12]],
	&"aela_leap_lands": [["dust", "self", DUST, 0.9, 8], ["feathers", "self", FEATHER, 0.8, 6]],
	&"aela_hawk_arrow": [["falcon_dive", "line", LEAF, 1.0], ["flash", "target", YOLK, 1.8], ["star", "target", LEAF, 2.0], ["feathers", "target", FEATHER, 1.8, 16], ["sparks", "target", YOLK, 2.0, 30]],
	&"aela_arrow_rain": [["arrow_rain", "target", LEAF, 1.0], ["ring", "target", LEAF, 1.6]],
	&"aela_net_arrow": [["net", "target", ROPE, 1.0], ["flash", "target", LEAF, 0.8], ["sparks", "target", LEAF, 0.8, 8]],
	&"aela_fire_arrow": [["flash", "target", EMBER, 1.4], ["flames", "target", EMBER, 1.2, 16], ["sparks", "target", YOLK, 1.2, 18], ["scorch", "target", SOOT, 1.0]],
	&"aela_wolf_trap": [["dust", "self", DUST, 0.8, 8], ["dust", "target", DUST, 0.6, 6]],
	&"ren_basic": [["cut", "target", FROST, 1.3], ["flash", "target", PETAL, 0.7], ["petals", "target", PETAL, 1.0, 7], ["sparks", "target", FROST, 1.0, 8]],
	&"ren_wind_blade": [["wind_blade", "line", FROST, 1.0]],
	&"ren_blade_dance": [["three_blades", "target", PETAL, 1.4]],
	&"ren_sheath_guard": [["petal_guard", "self", PETAL, 1.3], ["ring", "self", PETAL, 1.3], ["pillar", "self", FROST, 0.5]],
	&"ren_crossing": [["beam", "line", FROST, 0.25], ["petal_wake", "line", PETAL, 1.0]],
	&"ren_crossing_cuts": [["cut_through", "target", PETAL, 1.0]],
	&"ren_last_breath": [["beam", "line", FROST, 0.4], ["petal_wake", "line", PETAL, 1.0]],
	&"ren_last_breath_cuts": [["cut_through", "target", PETAL, 2.0]],
	&"ren_whirlwind": [["whirlwind", "self", PETAL, 1.6]],
	&"ren_gale_step": [["petal_guard", "self", PETAL, 1.0], ["ring", "self", FROST, 1.4], ["dust", "self", DUST, 1.0, 10]],
	&"ren_flying_slash": [["cut", "target", FROST, 1.7], ["flash", "target", PETAL, 1.0], ["petals", "target", PETAL, 1.4, 14], ["sparks", "target", FROST, 1.3, 12]],
	&"ren_focus": [["pillar", "self", PETAL, 0.5], ["star", "self", FROST, 1.2], ["ring", "self", PETAL, 1.0], ["petals", "self", PETAL, 1.0, 10]],
	&"pyra_ember_rain": [["flash", "target", EMBER, 2.0], ["ring", "target", EMBER, 2.0], ["flames", "target", EMBER, 1.6, 24], ["sparks", "target", YOLK, 1.8, 30],
		["scorch", "target", SOOT, 1.6]],
	&"pyra_fire_wall": [["shockwave", "line", EMBER, 1.0], ["flames", "self", EMBER, 1.0, 12]],
	&"kael_maul": [["flash", "target", GOLD, 1.5], ["star", "target", YOLK, 1.5], ["cracks", "target", STONE, 1.0, GOLD], ["dust", "target", DUST, 1.2, 14]],
	&"kael_ground_slam": [["flash", "self", GOLD, 1.8], ["ring", "self", GOLD, 2.0], ["cracks", "self", STONE, 1.2, GOLD], ["dust", "self", DUST, 1.6, 20]],
	&"warden_ice_prison": [["flash", "target", ICE, 1.3], ["shards", "target", ICE, 1.4, 24], ["flakes", "target", FROST, 1.2, 16], ["scorch", "target", FROST, 1.0]],
	&"warden_frost_step": [["flakes", "self", FROST, 1.1, 14], ["ring", "self", ICE, 1.0]],
	&"shade_knife_fan": [["cut", "target", VIOLET, 1.2], ["flash", "target", VIOLET, 0.9], ["sparks", "target", VIOLET, 1.1, 16]],
	&"shade_quickstep": [["dust", "self", DARK, 1.0, 12], ["sparks", "self", VIOLET, 0.9, 10]],
	&"nyra_tidal_wave": [["shockwave", "line", SEA, 1.0], ["flakes", "target", FOAM, 1.4, 20], ["flash", "target", SEA, 1.2]],
	&"nyra_surf": [["flakes", "self", FOAM, 1.2, 16], ["ring", "self", SEA, 1.1]],
	&"morgrave_chains": [["beam", "line", STONE, 0.3], ["flash", "target", BLOOD, 1.1], ["sparks", "target", BLOOD, 1.0, 14]],
	&"morgrave_bloodletting": [["cut", "target", BLOOD, 1.4], ["sparks", "target", BLOOD, 1.2, 18], ["pillar", "self", BLOOD, 0.4]],
}
## Size of what flies to the target, height of its curve, color of its trail, and what the trail is made of.
## The others fly straight, small.
## What flies, when it isn't a ball: radius at the back, at the front, length.
const POINTED: Dictionary[StringName, Vector3] = {&"warden_ice_lance": Vector3(0.28, 0.0, 2.1), &"warden_basic": Vector3(0.11, 0.0, 0.62), &"shade_basic": Vector3(0.06, 0.0, 0.5),
	&"nyra_spear_throw": Vector3(0.07, 0.0, 1.7), &"nyra_basic": Vector3(0.06, 0.0, 1.2),
	&"aela_basic": Vector3(0.04, 0.0, 0.9), &"aela_heavy_arrow": Vector3(0.07, 0.0, 1.2), &"aela_hobbling_arrow": Vector3(0.04, 0.0, 0.9),
	&"aela_net_arrow": Vector3(0.04, 0.0, 0.9), &"aela_fire_arrow": Vector3(0.05, 0.0, 1.0), &"shade_knife_fan": Vector3(0.06, 0.0, 0.5)}
const BOLTS: Dictionary[StringName, Array] = {
	&"pyra_basic": [1.1, 0.15, EMBER, Bit.FLAME], &"pyra_fireball": [2.0, 1.5, EMBER, Bit.FLAME],
	&"pyra_detonation": [1.6, 0.4, YOLK, Bit.FLAME], &"warden_ice_lance": [1.4, 0.0, FROST, Bit.SHARD],
	&"kael_chain_hook": [1.0, 0.0, STONE, Bit.SPARK], &"warden_basic": [1.0, 0.1, FROST, Bit.FLAKE],
	&"nyra_spear_throw": [1.0, 0.25, SEA, Bit.SPARK], &"nyra_basic": [1.0, 0.0, SEA, Bit.SPARK],
	&"aela_basic": [0.9, 0.3, LEAF, Bit.SPARK], &"aela_heavy_arrow": [1.2, 0.2, LEAF, Bit.SPARK], &"aela_hobbling_arrow": [0.9, 0.3, LEAF, Bit.SPARK],
	&"aela_net_arrow": [0.9, 0.3, ROPE, Bit.SPARK], &"aela_fire_arrow": [1.0, 0.6, EMBER, Bit.FLAME], &"shade_knife_fan": [0.8, 0.0, VIOLET, Bit.SPARK],
	&"morgrave_chains": [1.0, 0.0, STONE, Bit.SPARK]}

static var _looks: Dictionary[Shape, ShaderMaterial] = {}
static var _quad: QuadMesh
static var _floor: PlaneMesh

## Bits still flying. They slow down with the final blow.
var _bits: Array[CPUParticles3D] = []
static var _box: BoxMesh
## Meshes drawn once: arrow, net, jaw, crescent, wing, falcon.
static var _shapes: Dictionary[StringName, ArrayMesh] = {}
## Lit colors of these, made once: a new material costs 1 to 3 ms.
static var _paints: Dictionary[Color, ShaderMaterial] = {}
## One light for all the spells: the last one to strike has it.
var _light: OmniLight3D
var _fading: Tween
## Marks on the ground, oldest first.
var _marks: Array[MeshInstance3D] = []
## What lasts beyond one effect: the marks and the air of the map. Next to this node, like the light.
var lasting: Node3D = Node3D.new()
## Hot places: [where, radius, strength, start, end] in seconds of `_clock`.
var _heat: Array[Array] = []
var _clock: float = 0.0


func _ready() -> void:
	lasting.name = "Lasting"
	add_sibling.call_deferred(lasting)
	tree_exiting.connect(lasting.queue_free)
	if GameSettings.quality == GameSettings.Quality.LOW:
		return
	_light = OmniLight3D.new()
	_light.omni_range = 4.5
	_light.light_energy = 0.0
	_light.hide()
	# Next to this node, not in it: what is in it is an effect that ends.
	add_sibling.call_deferred(_light)
	tree_exiting.connect(_light.queue_free)


func _process(delta: float) -> void:
	_clock += delta
	if not _heat.is_empty():
		_heat = _heat.filter(func(place: Array) -> bool: return place[4] > _clock)


## Air that trembles over something hot, for `duration` seconds.
func heat(at: Vector3, radius: float, duration: float, strength: float = 1.0) -> void:
	if duration > 0.0 and GameSettings.quality != GameSettings.Quality.LOW:
		_heat.append([at, radius, strength, _clock, _clock + duration])


## The hottest places now: [where, radius, strength]. It rises fast, then dies down.
func hot_places() -> Array[Array]:
	var result: Array[Array] = []
	for place: Array in _heat:
		var weight: float = inverse_lerp(place[3], place[4], _clock)
		var strength: float = place[2] * minf(1.0, weight * 8.0) * (1.0 - weight * weight)
		result.append([place[0], place[1], strength])
	result.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return result.slice(0, HEAT_PLACES)


## A turn ends: the marks on the ground fade a step, the oldest go.
func age_marks() -> void:
	for mark: MeshInstance3D in _marks.duplicate():
		if not is_instance_valid(mark):
			_marks.erase(mark)
			continue
		var turns: int = mark.get_meta(&"turns", 0) + 1
		mark.set_meta(&"turns", turns)
		_fade_mark(mark, 0.6 + 0.4 * float(turns) / MARK_TURNS)


func _fade_mark(mark: MeshInstance3D, life: float) -> void:
	var from: float = mark.get_instance_shader_parameter("life")
	var tween: Tween = mark.create_tween()
	tween.tween_method(func(value: float) -> void: mark.set_instance_shader_parameter("life", value), from, minf(life, 1.0), 0.6)
	if life >= 1.0:
		_marks.erase(mark)
		tween.tween_callback(mark.queue_free)


## What floats in the air of a map all the time: golden dust, snow, or embers and ash.
func ambient(map_id: StringName, half: Vector2) -> void:
	if GameSettings.quality == GameSettings.Quality.LOW:
		return
	var layers: Array = {
		&"frozen_pass": [[Color("f4fbff"), Bit.FLAKE, 140, 7.0, Vector3.DOWN * 0.35, 3.2], [Color(FROST, 0.5), Bit.EMBER, 24, 8.0, Vector3.ZERO, 1.2]],
		&"ashen_ruins": [[EMBER, Bit.EMBER, 46, 6.0, Vector3.UP * 0.25, 0.4], [Color("8a807a"), Bit.FLAKE, 50, 9.0, Vector3.DOWN * 0.12, 3.0]],
	}.get(map_id, [[Color(YOLK, 0.8), Bit.EMBER, 50, 8.0, Vector3.UP * 0.04, 1.2]])
	for layer: Array in layers:
		var bits: CPUParticles3D = _make_bits(layer[0], layer[1], 0.8, layer[2], layer[3])
		bits.one_shot = false
		bits.explosiveness = 0.0
		bits.lifetime_randomness = 0.3
		bits.preprocess = layer[3]
		bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		bits.emission_box_extents = Vector3(half.x + 1.5, 1.2, half.y + 1.5)
		bits.position = Vector3.UP * (layer[5] + 1.2)
		bits.direction = Vector3(1.0, 0.0, 0.3)
		bits.spread = 40.0
		bits.initial_velocity_min = 0.1
		bits.initial_velocity_max = 0.35
		bits.gravity = layer[4]
		bits.damping_min = 0.0
		bits.damping_max = 0.0
		bits.tangential_accel_min = 0.0
		bits.tangential_accel_max = 0.0
		if map_id == &"frozen_pass" and layer[1] == Bit.FLAKE:
			# Snow over a white board: bigger, so it reads.
			bits.scale_amount_min *= 1.3
			bits.scale_amount_max *= 1.6
		elif layer[1] == Bit.FLAKE:
			bits.scale_amount_min *= 0.6
			bits.scale_amount_max *= 0.7
		lasting.add_child(bits)
		bits.emitting = true


## Material of a shape, shared by everything that uses it.
static func look(shape: Shape) -> ShaderMaterial:
	if not _looks.has(shape):
		var result: ShaderMaterial = ShaderMaterial.new()
		result.shader = FX
		result.set_shader_parameter("shape", int(shape))
		result.set_shader_parameter("solid", SOLID[shape])
		result.set_shader_parameter("energy", lerpf(1.3, 1.0, SOLID[shape]))
		# Over the marks of the board, that are see-through too. What lies on the ground comes first.
		result.render_priority = 1 if shape in [Shape.STAIN, Shape.WAVE, Shape.SIGIL] else 2
		_looks[shape] = result
	return _looks[shape]


## `path` goes from the hero to the last tile of the spell. `duration` is the time before the hit.
func prepare(key: StringName, path: Array[Vector3], target: Vector3, duration: float) -> void:
	var steps: Array = PREPARE.get(key, [])
	_run(steps, path, target, duration)
	if duration > 0.0 and not key.ends_with("_basic") and not steps.any(func(step: Array) -> bool: return step[0] == "rune"):
		rune(path[0], color_of(key), SMALL_SIGIL, duration)


func hit(key: StringName, path: Array[Vector3], target: Vector3, duration: float) -> void:
	var steps: Array = HIT.get(key, [])
	_run(steps, path, target, duration)
	if duration <= 0.0 or steps.is_empty():
		return
	# What stays in the air a moment after the blow: embers, frost, motes of shadow or blood.
	var biggest: float = 0.0
	var on_target: bool = false
	for step: Array in steps:
		biggest = maxf(biggest, step[3])
		on_target = on_target or step[1] == "target"
	var at: Vector3 = target if on_target else path[0]
	var glow: Color = color_of(key, true)
	if glow in [DUST, STONE, SOOT, DARK]:
		return
	embers(at + Vector3.UP * 0.6, glow, clampf(biggest, 0.6, 2.2), 4 + roundi(biggest * 6.0), duration * 4.0)


## Main color of a spell, or its light one (the color of what flies and what stays in the air).
static func color_of(key: StringName, light: bool = false) -> Color:
	var colors: Array[Color] = []
	for steps: Array in [PREPARE.get(key, []), HIT.get(key, [])]:
		for step: Array in steps:
			colors.append(step[2])
	if colors.is_empty():
		return GOLD
	var main: Color = colors[0]
	if light:
		for color: Color in colors:
			if color.get_luminance() > main.get_luminance() and color != DUST and color != STONE:
				main = color
	return main


## Light where a spell leaves the hand: a flash, a few sparks.
func launch(at: Vector3, color: Color, duration: float) -> void:
	_grow(_piece(Shape.HALO, color, at), Vector3.ONE * 0.4, Vector3.ONE * 1.3, duration * 0.6)
	_grow(_piece(Shape.STAR, Color.WHITE.lerp(color, 0.4), at), Vector3.ONE * 0.5, Vector3.ONE * 1.0, duration * 0.4)
	burst(at, color, Bit.SPARK, 0.5, 8, duration)


## The light goes with what flies, then stays a moment where it lands.
func carry_light(bolt: Node3D, color: Color, strength: float, duration: float) -> void:
	if _light == null or not _light.is_inside_tree():
		return
	if _fading != null:
		_fading.kill()
	_light.light_color = color
	_light.light_energy = strength
	_light.show()
	_fading = _light.create_tween()
	_fading.tween_method(func(_weight: float) -> void:
		if is_instance_valid(bolt):
			_light.global_position = bolt.global_position, 0.0, 1.0, duration)
	_fading.tween_property(_light, "light_energy", 0.0, duration * 0.8).set_ease(Tween.EASE_IN)
	_fading.tween_callback(_light.hide)


## Little lights that float up slowly and go out, long after the blow.
func embers(at: Vector3, color: Color, size: float, count: int, duration: float) -> void:
	var bits: CPUParticles3D = _make_bits(color, Bit.EMBER, size, count, duration)
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.3 + size * 0.3
	_release(bits, at)


func comet_lands(at: Vector3, radius: float, duration: float) -> void:
	flash(at, YOLK, 3.4, duration * 1.6)
	ring(at, YOLK, radius + 1.6, duration * 1.8)
	ring(at, EMBER, radius + 0.8, duration * 2.6)
	stain(at, SOOT, radius + 1.1, duration * 9.0)
	cracks(at, STONE, radius + 0.4, duration * 5.0, EMBER)
	pillar(at, YOLK, 1.2, duration * 2.0)
	burst(at, EMBER, Bit.FLAME, 2.4, 34, duration * 2.6)
	burst(at, YOLK, Bit.SPARK, 2.8, 40, duration * 3.0)
	burst(at, STONE, Bit.SHARD, 1.8, 18, duration * 3.0)
	burst(at, SOOT, Bit.PUFF, 2.0, 16, duration * 4.5)
	heat(at + Vector3.UP * 0.6, radius + 1.4, duration * 5.0, 1.4)


func barrel_blows(at: Vector3, duration: float) -> void:
	flash(at + Vector3.UP * 0.3, YOLK, 2.6, duration * 1.5)
	light_up(at, EMBER, 6.0, duration * 3.0)
	ring(at, YOLK, 2.0, duration * 1.6)
	stain(at, SOOT, 1.7, duration * 12.0)
	burst(at + Vector3.UP * 0.4, EMBER, Bit.FLAME, 2.2, 26, duration * 2.6)
	burst(at + Vector3.UP * 0.4, YOLK, Bit.SPARK, 2.6, 28, duration * 3.0)
	burst(at + Vector3.UP * 0.3, Color("6b2a1e"), Bit.SHARD, 1.7, 14, duration * 3.4)
	burst(at + Vector3.UP * 0.5, SOOT, Bit.PUFF, 1.8, 14, duration * 4.5)
	heat(at + Vector3.UP * 0.6, 1.6, duration * 4.0, 1.2)


## Sparks around the winner.
func celebrate(at: Vector3, color: Color, duration: float) -> void:
	ring(at, color, 1.5, duration * 0.6)
	burst(at + Vector3.UP * 0.2, color, Bit.SPARK, 1.8, 26, duration)
	burst(at + Vector3.UP * 1.2, GOLD, Bit.SPARK, 1.5, 18, duration)


## A hero falls: dust when the body hits the ground, then its light leaves it in a slow column.
func fall(at: Vector3, color: Color, duration: float) -> void:
	_later(duration * 0.55, func() -> void:
		ring(at, DUST, 1.4, duration * 0.8)
		burst(at + Vector3.UP * 0.2, DUST, Bit.PUFF, 1.5, 14, duration * 1.6)
		cracks(at, STONE, 0.8, duration * 2.5))
	_later(duration * 0.7, func() -> void:
		pillar(at, color, 0.45, duration * 2.2)
		light_up(at, color, 3.0, duration * 2.0)
		embers(at + Vector3.UP * 0.5, color, 1.4, 22, duration * 3.0))


## Under the feet of a hero on the move: a little dust, sparks of its color when it dashes, more dust and grit when pushed.
func footstep(at: Vector3, kind: HeroModel.Move, color: Color) -> void:
	match kind:
		HeroModel.Move.WALK:
			burst(at + Vector3.UP * 0.08, DUST, Bit.PUFF, 0.3, 3, 0.7)
		HeroModel.Move.DASH:
			burst(at + Vector3.UP * 0.1, DUST, Bit.PUFF, 0.45, 5, 0.8)
			burst(at + Vector3.UP * 0.6, color, Bit.SPARK, 0.5, 6, 0.45)
		HeroModel.Move.PUSH:
			burst(at + Vector3.UP * 0.1, DUST, Bit.PUFF, 0.6, 6, 0.9)
			burst(at + Vector3.UP * 0.1, STONE, Bit.SHARD, 0.35, 2, 0.6)


## Stones and dust where a pillar lands.
func rubble(at: Vector3, duration: float) -> void:
	ring(at, DUST, 1.1, duration)
	cracks(at, STONE, 0.7, duration * 5.0)
	burst(at + Vector3.UP * 0.2, STONE, Bit.SHARD, 1.2, 12, duration * 1.8)
	burst(at + Vector3.UP * 0.2, DUST, Bit.PUFF, 1.4, 10, duration * 2.6)


func crumble(at: Vector3, duration: float) -> void:
	burst(at, STONE, Bit.SHARD, 0.7, 8, duration * 1.8)
	burst(at, DUST, Bit.PUFF, 0.9, 6, duration * 2.2)


## Small burst where a hero gets hurt, whatever the cause.
func blood(at: Vector3, power: float, duration: float) -> void:
	burst(at + Vector3.UP * CHEST, BLOOD, Bit.SPARK, 0.6 + power * 0.7, 5 + roundi(power * 14.0), duration)


## Flames left behind by a comet, for as long as it exists.
static func burning_tail(color: Color) -> CPUParticles3D:
	var bits: CPUParticles3D = _make_bits(color, Bit.FLAME, 1.0, 16, 0.6)
	bits.explosiveness = 0.0
	bits.spread = 20.0
	bits.gravity = Vector3.UP * 2.0
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.16
	return bits


## What a hero plays with while waiting: a small flame, or snow. It rises whatever way the hand turns.
static func in_hand(snow: bool) -> CPUParticles3D:
	var bits: CPUParticles3D = _make_bits(FROST, Bit.FLAKE, 1.0, 14, 1.0) if snow else burning_tail(YOLK)
	bits.emitting = false
	bits.top_level = true
	bits.local_coords = false
	bits.explosiveness = 0.0
	bits.scale_amount_min = 0.12 if snow else 0.25
	bits.scale_amount_max = 0.24 if snow else 0.42
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.12 if snow else 0.03
	bits.initial_velocity_min = 0.1
	bits.initial_velocity_max = 0.3
	bits.gravity = Vector3.UP * (0.1 if snow else 0.6)
	return bits


## Trail behind what flies. Follows `bolt` until it is removed.
func trail(bolt: Node3D, color: Color, size: float, duration: float, kind: Bit = Bit.SPARK) -> void:
	var fire: bool = kind == Bit.FLAME
	# Fire: many small tongues and a thin smoke, not a few big blobs.
	var bits: CPUParticles3D = _make_bits(color, kind, size * 0.55, 44 if fire else 20, duration * (0.6 if fire else 1.0))
	bits.one_shot = false
	bits.explosiveness = 0.0
	bits.initial_velocity_min = 0.1
	bits.initial_velocity_max = 0.5
	bits.gravity = Vector3.UP * 0.8 if fire else Vector3.ZERO
	if fire:
		bits.scale_amount_min *= 0.45
		bits.scale_amount_max *= 0.5
		bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		bits.emission_sphere_radius = 0.08 * size
		var smoke: CPUParticles3D = _make_bits(SOOT, Bit.PUFF, size * 0.4, 14, duration * 1.4)
		smoke.one_shot = false
		smoke.explosiveness = 0.0
		smoke.initial_velocity_min = 0.05
		smoke.initial_velocity_max = 0.2
		smoke.color = Color(SOOT, 0.45)
		smoke.scale_amount_min *= 0.5
		smoke.scale_amount_max *= 0.6
		bolt.add_child(smoke)
		smoke.emitting = true
		smoke.create_tween().tween_interval(duration).finished.connect(smoke.queue_free)
	bolt.add_child(bits)
	bits.emitting = true
	var halo: MeshInstance3D = _new_piece(Shape.HALO, color)
	halo.scale = Vector3.ONE * size * 1.3
	bolt.add_child(halo)
	var heart: MeshInstance3D = _new_piece(Shape.HALO, Color.WHITE.lerp(color, 0.25))
	heart.scale = Vector3.ONE * size * 0.55
	bolt.add_child(heart)
	var tween: Tween = bits.create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(halo.queue_free)
	tween.tween_callback(heart.queue_free)
	tween.tween_callback(bits.queue_free)


func slow_down(factor: float) -> void:
	for bits: CPUParticles3D in _bits:
		if is_instance_valid(bits):
			bits.speed_scale = factor


func _run(steps: Array, path: Array[Vector3], target: Vector3, duration: float) -> void:
	if duration <= 0.0:
		return
	for step: Array in steps:
		var color: Color = step[2]
		var size: float = step[3]
		var at: Vector3 = path[0] if step[1] == "self" else target
		var middle: Vector3 = at + Vector3.UP * CHEST
		match step[0]:
			"beam": beam(path[0], path.back(), color, size, duration)
			"flash": flash(middle, color, size, duration)
			"star": star(middle, color, size, duration)
			"cut": cut(middle, color, size, -0.7, duration)
			"cut_back": _later(duration * 0.22, cut.bind(middle, color, size, 2.3, duration))
			"ring": ring(at, color, size, duration)
			"rune": rune(at, color, size, duration)
			"pillar": pillar(at, color, size, duration * 1.6)
			"cracks": cracks(at, color, size, duration * 4.0, step[4] if step.size() > 4 else DUST)
			"scorch": stain(at, color, size, duration * 7.0)
			"gather": gather(middle, color, size, step[4], duration)
			"sparks": burst(middle, color, Bit.SPARK, size, step[4], duration * 1.5)
			"flames":
				burst(at + Vector3.UP * 0.35, color, Bit.FLAME, size, step[4], duration * 1.6)
				heat(at + Vector3.UP * 0.7, 0.6 + size * 0.5, duration * 2.6)
			"flakes": burst(at + Vector3.UP * 0.5, color, Bit.FLAKE, size, step[4], duration * 2.6)
			"shards": burst(middle + Vector3.DOWN * 0.2, color, Bit.SHARD, size, step[4], duration * 2.0)
			"dust": burst(at + Vector3.UP * 0.25, color, Bit.PUFF, size, step[4], duration * 2.0)
			"smoke": burst(at + Vector3.UP * 0.5, color, Bit.PUFF, size, step[4], duration * 3.0)
			"petals": burst(middle, color, Bit.PETAL, size, step[4], duration * 3.5)
			"feathers": burst(middle, color, Bit.FEATHER, size, step[4], duration * 3.5)
			"thorns": spikes(at, color, size, duration * 3.0, 7)
			"volley": _volley(at, target, duration)
			"arrow_rain": _arrow_rain(at, duration)
			"net": _throw_net(at, duration)
			"falcon_dive": _falcon_dive(path, duration)
			"falcon_watch": _falcon_watch(at, duration)
			"air_slash": _later(duration * 0.6, _air_slash.bind(path[0], target, 0.95, 0.9, duration * 0.42))
			"wind_blade": _wind_blade(path, duration)
			"three_blades": _three_blades(at, duration)
			"cut_through": _cut_through(path[0], at, size, duration)
			"petal_wake": _petal_wake(path, duration)
			"petal_guard": _orbit(at + Vector3.UP * 0.9, Bit.PETAL, color, 0.75, 1.3, roundi(22 * size), 1.25, duration * 4.0)
			"whirlwind": _whirlwind(at, duration)
			"inferno": _inferno(path, duration)
			"shockwave": _shockwave(path, duration)
			"earthbreaker": _earthbreaker(at, duration)
			"blizzard": _blizzard(at, target, duration)
			"assassinate": _assassinate(at, duration)
			"skylance": _skylance(path, duration)
			"lightning_rod": _lightning_rod(at, duration)
			"lightning": lightning(target + Vector3.UP * 1.3, path[0] + Vector3.UP * CHEST, color, size, duration)


# --- ultimates -------------------------------------------------------------------

## The fire runs along the line: one burst per tile, one after the other.
func _inferno(path: Array[Vector3], duration: float) -> void:
	flash(path[0] + Vector3.UP * CHEST, YOLK, 1.8, duration)
	beam(path[0], path.back(), YOLK, 1.0, duration * 1.6)
	for i: int in range(1, path.size()):
		_later(duration * 0.14 * (i - 1), func() -> void:
			var at: Vector3 = path[i]
			light_up(at, EMBER, 5.0, duration * 2.5)
			heat(at + Vector3.UP * 0.8, 1.0, duration * 3.0, 1.2)
			pillar(at, EMBER, 0.9, duration * 1.6)
			ring(at, YOLK, 1.1, duration)
			stain(at, SOOT, 1.0, duration * 9.0)
			burst(at + Vector3.UP * 0.2, EMBER, Bit.FLAME, 1.9, 9, duration * 2.2)
			burst(at + Vector3.UP * 0.4, YOLK, Bit.SPARK, 1.9, 8, duration * 2.4)
			burst(at + Vector3.UP * 0.6, SOOT, Bit.PUFF, 1.1, 4, duration * 3.6))


## The ground rises tile after tile, away from the shield.
func _shockwave(path: Array[Vector3], duration: float) -> void:
	for i: int in range(1, path.size()):
		_later(duration * 0.14 * (i - 1), func() -> void:
			ring(path[i], GOLD, 0.9, duration)
			cracks(path[i], STONE, 0.8, duration * 4.0, GOLD)
			spikes(path[i], STONE, 0.3, duration * 1.6, 5)
			burst(path[i] + Vector3.UP * 0.3, DUST, Bit.PUFF, 1.0, 8, duration * 2.2)
			burst(path[i] + Vector3.UP * 0.4, GOLD, Bit.SPARK, 1.0, 8, duration * 1.6))


## Violet jaws close on whoever walks on the trap.
func trap_springs(at: Vector3, duration: float) -> void:
	flash(at + Vector3.UP * 0.4, VIOLET, 1.4, duration)
	ring(at, VIOLET, 1.1, duration * 1.4)
	spikes(at, DARK, 0.42, duration * 3.0, 7)
	burst(at + Vector3.UP * 0.4, VIOLET, Bit.SPARK, 1.2, 16, duration * 2.0)


## The ground gives way: a crater, slabs that stand up, a wave of dust.
func _earthbreaker(at: Vector3, duration: float) -> void:
	flash(at + Vector3.UP * 0.4, YOLK, 2.8, duration)
	star(at + Vector3.UP * 0.6, YOLK, 2.6, duration * 0.8)
	ring(at, GOLD, 3.2, duration * 1.6)
	_later(duration * 0.2, ring.bind(at, DUST, 2.6, duration * 1.6))
	stain(at, SOOT, 2.3, duration * 10.0)
	cracks(at, STONE, 2.7, duration * 6.0, GOLD)
	spikes(at, STONE, 1.15, duration * 2.6, 8)
	_later(duration * 0.12, spikes.bind(at, STONE.darkened(0.15), 2.05, duration * 2.4, 13))
	burst(at + Vector3.UP * 0.3, STONE, Bit.SHARD, 2.4, 34, duration * 2.6)
	burst(at + Vector3.UP * 0.3, DUST, Bit.PUFF, 2.8, 30, duration * 3.4)
	burst(at + Vector3.UP * 0.5, GOLD, Bit.SPARK, 2.4, 22, duration * 2.2)


## Snow turns around Warden, icicles fall on the enemy.
func _blizzard(at: Vector3, target: Vector3, duration: float) -> void:
	flash(at + Vector3.UP * CHEST, ICE, 3.0, duration)
	ring(at, FROST, 3.9, duration * 1.8)
	_later(duration * 0.25, ring.bind(at, ICE, 3.2, duration * 1.8))
	stain(at, FROST, 3.6, duration * 8.0)
	for layer: int in 2:
		var storm: CPUParticles3D = _make_bits(FROST, Bit.FLAKE if layer == 0 else Bit.PUFF, 2.6, 70 if layer == 0 else 14, duration * 3.2)
		storm.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		storm.emission_ring_axis = Vector3.UP
		storm.emission_ring_radius = 3.4
		storm.emission_ring_inner_radius = 0.8
		storm.emission_ring_height = 1.6
		storm.gravity = Vector3.ZERO
		storm.initial_velocity_max = 0.3
		storm.orbit_velocity_min = 0.0
		storm.tangential_accel_min = 9.0
		storm.tangential_accel_max = 14.0
		storm.radial_accel_min = -9.0
		storm.radial_accel_max = -6.0
		storm.explosiveness = 0.5
		_release(storm, at + Vector3.UP * 0.9)
	for i: int in 7:
		var angle: float = i * 2.4
		var spot: Vector3 = target + Vector3(cos(angle), 0.0, sin(angle)) * (0.16 + 0.1 * i) if i > 0 else target
		_later(duration * 0.07 * i, icicle.bind(spot, ICE, 0.9 + 0.15 * (i % 3), duration))


## Three cuts out of the dark, then one last that opens.
func _assassinate(at: Vector3, duration: float) -> void:
	var middle: Vector3 = at + Vector3.UP * CHEST
	burst(at + Vector3.UP * 0.6, DARK, Bit.PUFF, 2.0, 22, duration * 3.0)
	for i: int in 3:
		_later(duration * 0.13 * i, func() -> void:
			cut(middle, BLOOD if i != 1 else VIOLET, 1.5, [-0.7, 2.3, 0.6][i], duration * 0.9)
			burst(middle, BLOOD, Bit.SPARK, 1.3, 8, duration * 1.4))
	_later(duration * 0.45, func() -> void:
		light_up(middle, BLOOD, 6.0, duration * 2.0)
		flash(middle, BLOOD, 2.6, duration * 1.2)
		star(middle, BLOOD, 3.2, duration)
		cut(middle, BLOOD, 2.2, -1.5, duration * 1.3)
		ring(at, BLOOD, 2.2, duration * 1.4)
		stain(at, BLOOD.darkened(0.6), 1.3, duration * 7.0)
		burst(middle, BLOOD, Bit.SPARK, 2.4, 30, duration * 2.2))


## A spear of light rushes down the line, and the sea rises behind it, tile after tile.
func _skylance(path: Array[Vector3], duration: float) -> void:
	var lift: Vector3 = Vector3.UP * CHEST
	flash(path[0] + lift, FOAM, 1.8, duration)
	_streak(path[0] + lift, path.back() + lift, SEA, 1.4, 0.2, duration * 1.1)
	_streak(path[0] + lift, path.back() + lift, FOAM, 0.5, 0.1, duration * 0.8)
	for i: int in range(1, path.size()):
		_later(duration * 0.09 * (i - 1), func() -> void:
			var at: Vector3 = path[i]
			light_up(at, SEA, 4.0, duration * 2.0)
			ring(at, SEA, 1.0, duration)
			ring(at, FOAM, 0.6, duration * 0.8)
			pillar(at, FOAM, 0.35, duration * 1.2)
			stain(at, SEA_DEEP, 0.8, duration * 6.0)
			burst(at + Vector3.UP * 0.2, FOAM, Bit.PUFF, 1.3, 7, duration * 2.2)
			burst(at + Vector3.UP * 0.5, SEA, Bit.SPARK, 1.4, 9, duration * 1.6)
			burst(at + Vector3.UP * 0.6, FOAM, Bit.FLAKE, 1.0, 5, duration * 2.4))
	_later(duration * 0.09 * (path.size() - 1), func() -> void:
		star(path.back() + lift, FOAM, 2.0, duration)
		burst(path.back() + lift, GOLD, Bit.SPARK, 1.8, 18, duration * 1.8))


## Bolts fall from a dark sky on the spear, then the lightning runs out on the ground all around.
func _lightning_rod(at: Vector3, duration: float) -> void:
	var tip: Vector3 = at + Vector3.UP * 1.3
	for i: int in 3:
		_later(duration * [0.0, 0.1, 0.24][i], func() -> void:
			var sky: Vector3 = tip + Vector3(sin(i * 2.3) * 1.2, 7.0, cos(i * 2.3) * 1.2)
			lightning(sky, tip, YOLK if i != 1 else FOAM, 0.34 - i * 0.06, duration * 0.7)
			flash(tip, FOAM, 1.0 + i * 0.3, duration * 0.6))
	_later(duration * 0.24, func() -> void:
		light_up(tip, YOLK, 6.0, duration * 2.0)
		flash(at + Vector3.UP * CHEST, YOLK, 2.0, duration)
		star(tip, FOAM, 1.8, duration)
		ring(at, YOLK, 2.0, duration)
		cracks(at, STONE, 1.2, duration * 4.0, YOLK)
		stain(at, SOOT, 1.1, duration * 6.0)
		burst(tip, YOLK, Bit.SPARK, 2.0, 30, duration * 1.8)
		for k: int in 8:
			var angle: float = TAU * k / 8.0 + 0.3
			var away: Vector3 = Vector3(sin(angle), 0.0, cos(angle)) * (1.0 + 0.35 * (k % 2))
			lightning(at + Vector3.UP * 0.25, at + away + Vector3.UP * 0.1, YOLK, 0.16, duration * 0.6))


# --- Aëla and Ren ----------------------------------------------------------------

## Arrows fall from the sky on the 3×3 tiles the spell strikes, two on each, stay planted a moment, then go.
func _arrow_rain(at: Vector3, duration: float) -> void:
	for i: int in RAIN_ARROWS:
		# The middle first, then the tiles around in no clear order.
		var tile: int = (i * 5 + 4) % 9
		var spot: Vector3 = at + Vector3(tile % 3 - 1.0 + 0.3 * sin(i * 2.4), 0.0, floorf(tile / 3.0) - 1.0 + 0.3 * cos(i * 3.1))
		_later(duration * 0.05 * i, _falling_arrow.bind(spot, 0.1 + 0.12 * sin(i * 1.7), duration))


func _falling_arrow(at: Vector3, lean: float, duration: float) -> void:
	var way: Vector3 = Vector3(lean, -1.0, lean * 0.6).normalized()
	var shaft: MeshInstance3D = _simple(arrow(), Toon.flat(LEAF.lerp(Color.WHITE, 0.35)), at - way * 6.0)
	shaft.basis = Basis(Quaternion(Vector3.UP, way))
	_streak(at - way * 5.0, at, LEAF, 0.16, 0.02, duration * 0.8)
	var tween: Tween = shaft.create_tween()
	tween.tween_property(shaft, "position", at - way * 0.42, duration * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(burst.bind(at + Vector3.UP * 0.1, DUST, Bit.PUFF, 0.4, 3, duration * 1.6))
	tween.tween_callback(burst.bind(at + Vector3.UP * 0.2, LEAF, Bit.SPARK, 0.6, 4, duration))
	tween.tween_interval(duration * 2.5)
	tween.tween_property(shaft, "scale", Vector3.ONE * 0.01, duration * 0.5)
	tween.tween_callback(shaft.queue_free)


## Arrows that leave towards the sky just before the rain.
func _volley(at: Vector3, target: Vector3, duration: float) -> void:
	var flat: Vector3 = (target - at) * Vector3(1.0, 0.0, 1.0)
	for i: int in 3:
		_later(duration * (0.66 + 0.08 * i), func() -> void:
			var from: Vector3 = at + Vector3.UP * 1.4
			_streak(from, from + flat * 0.35 + Vector3(0.25 * (i - 1), 6.0, 0.0), LEAF, 0.3, 0.05, duration * 0.4))


## The net opens over the enemy, falls on him and holds him to the ground.
func _throw_net(at: Vector3, duration: float) -> void:
	var net: MeshInstance3D = _simple(_net_mesh(), _paint(ROPE), at + Vector3.UP * 1.2)
	net.scale = Vector3.ONE * 0.1
	var tween: Tween = net.create_tween()
	tween.tween_property(net, "scale", Vector3(1.25, 0.8, 1.25), duration * 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(net, "position", at + Vector3.UP * 0.5, duration * 0.35)
	tween.tween_property(net, "scale", Vector3.ONE, duration * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(net, "position", at, duration * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(ring.bind(at, DUST, 1.0, duration))
	tween.tween_callback(burst.bind(at + Vector3.UP * 0.1, DUST, Bit.PUFF, 0.9, 8, duration * 2.0))
	tween.tween_interval(duration * 3.0)
	tween.tween_property(net, "scale", Vector3(1.15, 0.02, 1.15), duration * 0.6)
	tween.tween_callback(net.queue_free)


## A falcon of light rushes down the line and leaves feathers on every tile.
func _falcon_dive(path: Array[Vector3], duration: float) -> void:
	var from: Vector3 = path[0] + Vector3.UP * CHEST
	var to: Vector3 = path.back() + Vector3.UP * CHEST
	if from.distance_to(to) < 0.1:
		return
	flash(from, LEAF, 1.6, duration)
	_streak(from, to, LEAF, 0.7, 0.1, duration * 1.6)
	_streak(from, to, YOLK, 0.22, 0.05, duration * 1.2)
	var bird: Node3D = _falcon(2.1)
	bird.position = from
	bird.basis = Basis.looking_at(to - from)
	var tween: Tween = bird.create_tween()
	tween.tween_method(func(weight: float) -> void:
		bird.position = from.lerp(to, weight)
		_flap(bird, 0.25 + sin(weight * 9.0) * 0.4), 0.0, 1.0, duration * 1.1)
	tween.tween_property(bird, "scale", Vector3.ONE * 0.01, duration * 0.3)
	tween.tween_callback(bird.queue_free)
	for i: int in range(1, path.size()):
		_later(duration * 1.1 * i / path.size(), func() -> void:
			ring(path[i], LEAF, 0.7, duration)
			burst(path[i] + Vector3.UP * CHEST, FEATHER, Bit.FEATHER, 1.1, 5, duration * 3.5)
			burst(path[i] + Vector3.UP * CHEST, YOLK, Bit.SPARK, 1.0, 5, duration * 1.4))


## A small falcon turns above her head, then goes up.
func _falcon_watch(at: Vector3, duration: float) -> void:
	var bird: Node3D = _falcon(0.7)
	var fly: Callable = func(weight: float) -> void:
		var angle: float = weight * TAU * 1.5
		bird.position = at + Vector3(sin(angle) * 0.8, 2.1 + weight * weight * 0.9, cos(angle) * 0.8)
		bird.basis = Basis(Vector3.UP, angle - PI * 0.5) * Basis(Vector3.BACK, 0.35)
		bird.scale = Vector3.ONE * 0.7 * minf(1.0, minf(weight * 8.0, (1.0 - weight) * 5.0) + 0.01)
		_flap(bird, sin(weight * 26.0) * 0.5)
	fly.call(0.0)
	var tween: Tween = bird.create_tween()
	tween.tween_method(fly, 0.0, 1.0, duration * 4.0)
	tween.tween_callback(bird.queue_free)


## Iron jaws that close on whoever walks on the wolf trap.
func jaws_close(at: Vector3, duration: float) -> void:
	for side: float in [0.0, PI]:
		var jaw: MeshInstance3D = _simple(_jaw_mesh(), _paint(STEEL), at + Vector3.UP * 0.06)
		var turn: Basis = Basis(Vector3.UP, side)
		jaw.basis = turn
		var tween: Tween = jaw.create_tween()
		tween.tween_method(func(angle: float) -> void: jaw.basis = turn * Basis(Vector3.RIGHT, -angle), 0.0, 0.85, duration * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(duration * 2.5)
		tween.tween_property(jaw, "position:y", at.y - 1.0, duration * 0.8)
		tween.tween_callback(jaw.queue_free)
	flash(at + Vector3.UP * 0.4, LEAF, 1.0, duration)
	star(at + Vector3.UP * 0.6, FROST, 1.4, duration)
	burst(at + Vector3.UP * 0.4, YOLK, Bit.SPARK, 1.2, 16, duration * 1.6)
	burst(at + Vector3.UP * 0.1, DUST, Bit.PUFF, 0.9, 8, duration * 2.2)


## A crescent of wind that flies from one place to the other, a pink one in its wake.
func _air_slash(from: Vector3, to: Vector3, size: float, tilt: float, duration: float) -> void:
	var gap: Vector3 = (to - from) * Vector3(1.0, 0.0, 1.0)
	if gap.length() < 0.1:
		return
	var ahead: Vector3 = gap.normalized()
	var side: Vector3 = ahead.cross(Vector3.UP).normalized().rotated(ahead, tilt)
	for i: int in 2:
		var blade: MeshInstance3D = _simple(_crescent_mesh(), Toon.flat(Color.WHITE.lerp(FROST, 0.4) if i == 0 else PETAL), from)
		var turn: Basis = Basis(side, ahead, side.cross(ahead))
		var wide: float = size * (1.0 - 0.18 * i)
		var fly: Callable = func(weight: float) -> void:
			# Opens at once, thins out at the end.
			var open: float = minf(1.0, 0.35 + weight * 3.0)
			blade.position = from.lerp(to, weight) + Vector3.UP * CHEST * 0.9 - ahead * 0.3 * i
			blade.basis = turn * Basis.from_scale(Vector3(wide * open, wide * minf(open, (1.0 - weight) * 4.0 + 0.02), 1.0))
		fly.call(0.0)
		var tween: Tween = blade.create_tween()
		tween.tween_method(fly, 0.0, 1.0, duration)
		tween.tween_callback(blade.queue_free)


## The slash crosses the tiles and lifts petals and dust off each.
func _wind_blade(path: Array[Vector3], duration: float) -> void:
	_air_slash(path[0], path.back() + (path.back() - path[0]).normalized() * 0.4, 1.15, 0.35, duration * 0.9)
	flash(path[0] + Vector3.UP * CHEST, FROST, 1.0, duration)
	for i: int in range(1, path.size()):
		_later(duration * 0.8 * i / path.size(), func() -> void:
			ring(path[i], FROST, 0.8, duration)
			burst(path[i] + Vector3.UP * 0.5, PETAL, Bit.PETAL, 1.3, 7, duration * 3.5)
			burst(path[i] + Vector3.UP * 0.2, DUST, Bit.PUFF, 0.7, 5, duration * 2.0))


## Down, back up, across: one cut for each hit of the dance, with the sword of the clip.
func _three_blades(at: Vector3, duration: float) -> void:
	var middle: Vector3 = at + Vector3.UP * CHEST
	for i: int in 3:
		_later(duration * 0.42 * i, func() -> void:
			cut(middle, [FROST, PETAL, FROST][i], 1.3 + 0.2 * i, [-0.7, 2.3, -1.5][i], duration)
			burst(middle, PETAL, Bit.PETAL, 1.1 + 0.3 * i, 6 + 3 * i, duration * 3.0)
			burst(middle, FROST, Bit.SPARK, 1.0 + 0.2 * i, 8, duration * 1.3)
			flash(middle, PETAL, 0.6 + 0.3 * i, duration * 0.7))


## A stroke of light through the enemy; nothing moves; then everything opens at once.
func _cut_through(from: Vector3, at: Vector3, power: float, duration: float) -> void:
	var middle: Vector3 = at + Vector3.UP * CHEST
	var way: Vector3 = ((at - from) * Vector3(1.0, 0.0, 1.0)).normalized() * (0.9 + power * 0.7)
	_streak(middle - way, middle + way, Color.WHITE, 0.12 + 0.08 * power, 0.03, duration * (0.6 + power * 0.4))
	_later(duration * 0.3 * power, func() -> void:
		cut(middle, FROST, 1.1 + 0.6 * power, -0.7, duration)
		cut(middle, PETAL, 1.1 + 0.6 * power, 2.3, duration)
		flash(middle, PETAL, 0.7 + 0.8 * power, duration)
		burst(middle, PETAL, Bit.PETAL, 1.2 + 0.7 * power, roundi(12 + 18 * power), duration * 4.0)
		burst(middle, FROST, Bit.SPARK, 1.1 + 0.6 * power, roundi(10 + 12 * power), duration * 1.5)
		if power > 1.0:
			star(middle, FROST, 2.4, duration)
			ring(at, PETAL, 2.2, duration * 1.4)
			stain(at, PETAL.darkened(0.25), 1.2, duration * 7.0))


## Petals lifted all along a dash.
func _petal_wake(path: Array[Vector3], duration: float) -> void:
	var count: int = maxi(1, roundi(path[0].distance_to(path.back()) / 0.6))
	for i: int in count + 1:
		burst(path[0].lerp(path.back(), float(i) / count) + Vector3.UP * 0.6, PETAL, Bit.PETAL, 0.7, 4, duration * 3.5)


## The sword draws a full circle and the petals turn with it.
func _whirlwind(at: Vector3, duration: float) -> void:
	for i: int in 3:
		_later(duration * 0.3 * i, func() -> void:
			var circle: MeshInstance3D = _piece(Shape.WAVE, FROST if i != 1 else PETAL, at + Vector3.UP * (1.0 - 0.3 * i))
			_grow(circle, Vector3.ONE * 1.4, Vector3.ONE * 3.2, duration * 1.1))
	ring(at, DUST, 1.7, duration * 1.4)
	flash(at + Vector3.UP * CHEST, PETAL, 1.4, duration)
	_orbit(at + Vector3.UP * 0.7, Bit.PETAL, PETAL, 1.25, 1.2, 34, 1.6, duration * 3.5)
	burst(at + Vector3.UP * 0.2, DUST, Bit.PUFF, 1.5, 12, duration * 2.2)


## Bits that turn together around a point, `turns` times.
func _orbit(at: Vector3, kind: Bit, color: Color, radius: float, height: float, count: int, turns: float, duration: float) -> void:
	var bits: CPUParticles3D = _make_bits(color, kind, 1.0, count, duration)
	bits.local_coords = true
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	bits.emission_ring_axis = Vector3.UP
	bits.emission_ring_radius = radius
	bits.emission_ring_inner_radius = radius * 0.75
	bits.emission_ring_height = height
	bits.gravity = Vector3.UP * 0.4
	bits.initial_velocity_min = 0.0
	bits.initial_velocity_max = 0.15
	bits.explosiveness = 0.8
	_release(bits, at)
	bits.create_tween().tween_property(bits, "rotation:y", -TAU * turns, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## What flies for a spell of POINTED: an arrow for Aëla, a plain point for the others.
static func pointed(key: StringName) -> Mesh:
	if key.begins_with("aela_"):
		return arrow()
	var point: Vector3 = POINTED[key]
	return Toon.cylinder(point.x, point.y, point.z, 5)


## Arrow with its head and feathers, pointing up, 1 long.
static func arrow() -> ArrayMesh:
	if not _shapes.has(&"arrow"):
		var tool: SurfaceTool = _drawing()
		_put(tool, Toon.cylinder(0.022, 0.022, 0.8, 5).get_faces(), Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.05))
		_put(tool, Toon.cylinder(0.075, 0.0, 0.2, 4).get_faces(), Transform3D(Basis.IDENTITY, Vector3.UP * 0.42))
		var fin: PackedVector3Array = Toon.box(Vector3(0.11, 0.2, 0.012)).get_faces()
		for i: int in 3:
			var turn: Basis = Basis(Vector3.UP, TAU * i / 3.0)
			_put(tool, fin, Transform3D(turn, turn * Vector3(0.05, -0.38, 0.0)))
		_shapes[&"arrow"] = _drawn(tool)
	return _shapes[&"arrow"]


## Dome of rope: eight spokes, three rings, a weight at the end of each spoke.
static func _net_mesh() -> ArrayMesh:
	if not _shapes.has(&"net"):
		var tool: SurfaceTool = _drawing()
		var knot: Callable = func(spoke: int, step: int) -> Vector3:
			var out: float = step / 4.0
			var angle: float = TAU * spoke / 8.0
			return Vector3(cos(angle) * out * 0.78, 2.05 * pow(1.0 - out * out, 0.6) + 0.05, sin(angle) * out * 0.78)
		var bar: PackedVector3Array = _unit_box().get_faces()
		var weight: PackedVector3Array = Toon.sphere(0.07, 6).get_faces()
		for spoke: int in 8:
			for step: int in 4:
				_rope(tool, bar, knot.call(spoke, step), knot.call(spoke, step + 1))
				_rope(tool, bar, knot.call(spoke, step + 1), knot.call(spoke + 1, step + 1))
			_put(tool, weight, Transform3D(Basis.IDENTITY, knot.call(spoke, 4)))
		_shapes[&"net"] = _drawn(tool)
	return _shapes[&"net"]


static func _rope(tool: SurfaceTool, bar: PackedVector3Array, from: Vector3, to: Vector3) -> void:
	var gap: Vector3 = to - from
	var turn: Basis = Basis(Quaternion(Vector3.UP, gap.normalized())) * Basis.from_scale(Vector3(0.028, gap.length(), 0.028))
	_put(tool, bar, Transform3D(turn, (from + to) * 0.5))


## Half a circle of iron lying on the ground, its teeth pointing out: it closes by turning around its hinge.
static func _jaw_mesh() -> ArrayMesh:
	if not _shapes.has(&"jaw"):
		var tool: SurfaceTool = _drawing()
		var last: Vector3 = Vector3(0.6, 0.0, 0.0)
		var iron: PackedVector3Array = _unit_box().get_faces()
		var tooth: PackedVector3Array = Toon.cylinder(0.075, 0.0, 0.36, 4).get_faces()
		for i: int in range(1, 9):
			var angle: float = PI * i / 8.0
			var next: Vector3 = Vector3(cos(angle) * 0.6, 0.0, sin(angle) * 0.8)
			var gap: Vector3 = next - last
			var bar: Basis = Basis(Quaternion(Vector3.UP, gap.normalized())) * Basis.from_scale(Vector3(0.08, gap.length() * 1.1, 0.08))
			_put(tool, iron, Transform3D(bar, (last + next) * 0.5))
			if i < 8:
				_put(tool, tooth, Transform3D(Basis.IDENTITY, next + Vector3.UP * 0.2))
			last = next
		_shapes[&"jaw"] = _drawn(tool)
	return _shapes[&"jaw"]


## Blade of wind, its back towards +Y, 2 wide.
static func _crescent_mesh() -> ArrayMesh:
	if not _shapes.has(&"crescent"):
		var tool: SurfaceTool = _drawing()
		var points: Array[Vector3] = []
		for i: int in 17:
			var angle: float = lerpf(-1.35, 1.35, i / 16.0)
			var thick: float = 0.34 * cos(angle * 1.16)
			points.append(Vector3(sin(angle), cos(angle) - 0.6, 0.0))
			points.append(Vector3(sin(angle) * (1.0 - thick * 0.4), cos(angle) - 0.6 - thick, 0.0))
		for i: int in range(0, 32, 2):
			for corner: int in [0, 1, 2, 2, 1, 3]:
				tool.add_vertex(points[i + corner])
		_shapes[&"crescent"] = _drawn(tool)
	return _shapes[&"crescent"]


## Builds what the spells of this hero throw before the match starts: 45 ms for Aëla, too long in the middle of a shot.
static func make_shapes(hero: StringName) -> void:
	match hero:
		&"aela":
			arrow()
			_net_mesh()
			_jaw_mesh()
			_falcon_meshes()
		&"ren":
			_crescent_mesh()


static func _falcon_meshes() -> void:
	if not _shapes.has(&"wing"):
		var rim: PackedVector3Array = [Vector3(0, 0, -0.15), Vector3(0.45, 0, -0.32), Vector3(0.8, 0, -0.2), Vector3(1.15, 0, 0.2), Vector3(0.88, 0, 0.12),
			Vector3(0.9, 0, 0.38), Vector3(0.66, 0, 0.18), Vector3(0.62, 0, 0.44), Vector3(0.42, 0, 0.2), Vector3(0.34, 0, 0.42), Vector3(0.16, 0, 0.2), Vector3(0, 0, 0.3)]
		var tool: SurfaceTool = _drawing()
		for i: int in rim.size():
			for point: Vector3 in [Vector3(0.4, 0.04, -0.02), rim[i], rim[(i + 1) % rim.size()]]:
				tool.add_vertex(point)
		_shapes[&"wing"] = _drawn(tool)
		tool = _drawing()
		var along: Basis = Basis(Vector3.RIGHT, -PI * 0.5)
		_put(tool, Toon.cylinder(0.04, 0.13, 0.55, 6).get_faces(), Transform3D(along, Vector3(0, 0, 0.05)))
		_put(tool, Toon.cylinder(0.13, 0.0, 0.32, 6).get_faces(), Transform3D(along, Vector3(0, 0, -0.38)))
		var tail: PackedVector3Array = Toon.cylinder(0.07, 0.02, 0.5, 4).get_faces()
		for side: float in [-0.35, 0.0, 0.35]:
			_put(tool, tail, Transform3D(Basis(Vector3.UP, side) * along, Vector3(side * 0.4, 0, 0.5)))
		_shapes[&"falcon"] = _drawn(tool)


## Falcon that flies towards -Z. Its first two children are its wings.
func _falcon(size: float) -> Node3D:
	_falcon_meshes()
	var bird: Node3D = Node3D.new()
	for side: float in [1.0, -1.0]:
		var wing: MeshInstance3D = Toon.instance(_shapes[&"wing"], Toon.flat(Color("f7e39a")))
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing.scale.x = side
		bird.add_child(wing)
	var body: MeshInstance3D = Toon.instance(_shapes[&"falcon"], Toon.flat(Color("fff6d8")))
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bird.add_child(body)
	bird.scale = Vector3.ONE * size
	add_child(bird)
	return bird


static func _flap(bird: Node3D, angle: float) -> void:
	for i: int in 2:
		var side: float = 1.0 if i == 0 else -1.0
		(bird.get_child(i) as Node3D).basis = Basis(Vector3.BACK, angle * side) * Basis.from_scale(Vector3(side, 1.0, 1.0))


static func _paint(color: Color) -> ShaderMaterial:
	if not _paints.has(color):
		_paints[color] = Toon.material(color, 0.3, false)
	return _paints[color]


static func _drawing() -> SurfaceTool:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	return tool


## Adds a shape, given by its triangles: reading them from the mesh each time took 4 ms, 215 for the net.
static func _put(tool: SurfaceTool, faces: PackedVector3Array, where: Transform3D) -> void:
	for point: Vector3 in where * faces:
		tool.add_vertex(point)


static func _drawn(tool: SurfaceTool) -> ArrayMesh:
	tool.generate_normals()
	return tool.commit()


# --- pieces ------------------------------------------------------------------------

## Jagged bolt between two points, never twice the same: a wide glow and a white core, that flicker once.
func lightning(from: Vector3, to: Vector3, color: Color, width: float, duration: float) -> void:
	var gap: Vector3 = to - from
	var long: float = gap.length()
	if long < 0.1:
		return
	var side: Vector3 = gap.cross(Vector3.UP if absf(gap.normalized().y) < 0.9 else Vector3.RIGHT).normalized()
	var other: Vector3 = side.cross(gap.normalized())
	var count: int = clampi(roundi(long / 0.45), 3, 14)
	var points: Array[Vector3] = [from]
	for i: int in range(1, count):
		var t: float = float(i) / count
		var swing: float = long * 0.09 * sin(t * PI) + 0.06
		points.append(from.lerp(to, t) + side * randf_range(-swing, swing) + other * randf_range(-swing, swing))
	points.append(to)
	for i: int in points.size() - 1:
		_streak(points[i], points[i + 1], color, width, width * 0.5, duration)
		_streak(points[i], points[i + 1], Color.WHITE, width * 0.4, width * 0.2, duration * 0.7)
	light_up(to, color, 2.0 + width * 2.0, duration * 1.5)


## Stretched light between two points, thinner as it ages.
func _streak(from: Vector3, to: Vector3, color: Color, width: float, last: float, duration: float) -> void:
	var gap: Vector3 = to - from
	if gap.length() < 0.01:
		return
	var ray: MeshInstance3D = _piece(Shape.STREAK, color, (from + to) * 0.5)
	var turn: Basis = Basis(Quaternion(Vector3.UP, gap.normalized()))
	var long: float = gap.length() * 1.25
	ray.basis = turn * Basis.from_scale(Vector3(width, long, 1.0))
	var tween: Tween = ray.create_tween()
	tween.tween_method(func(weight: float) -> void:
		ray.basis = turn * Basis.from_scale(Vector3(lerpf(width, last, weight), long, 1.0))
		ray.set_instance_shader_parameter("life", weight), 0.0, 1.0, duration)
	tween.tween_callback(ray.queue_free)


func _later(delay: float, action: Callable) -> void:
	if delay <= 0.0:
		action.call()
		return
	var tween: Tween = create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(action)


## Colors the ground and the heroes around a point for a moment.
func light_up(at: Vector3, color: Color, strength: float, duration: float) -> void:
	if _light == null or not _light.is_inside_tree() or _light.light_energy > strength * 1.2:
		return
	if _fading != null:
		_fading.kill()
	# Above what it lights: close to a hero it would burn it white.
	_light.position = at + Vector3.UP * 1.4
	_light.light_color = color
	_light.light_energy = strength
	_light.show()
	_fading = _light.create_tween()
	_fading.tween_property(_light, "light_energy", 0.0, duration).set_ease(Tween.EASE_IN)
	_fading.tween_callback(_light.hide)


## Bits thrown all around, that fall or fade.
func burst(at: Vector3, color: Color, kind: Bit, size: float, count: int, duration: float) -> void:
	_release(_make_bits(color, kind, size, count, duration), at)


## Bits that come together towards a point, while a spell is prepared.
func gather(at: Vector3, color: Color, size: float, count: int, duration: float) -> void:
	var bits: CPUParticles3D = _make_bits(color, Bit.SPARK, size, count, duration)
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	bits.emission_sphere_radius = size * 1.2
	bits.gravity = Vector3.ZERO
	bits.initial_velocity_min = 0.0
	bits.initial_velocity_max = 0.1
	var pull: float = size * 1.2 * 2.0 / maxf(0.01, duration * duration)
	bits.radial_accel_min = -pull * 1.1
	bits.radial_accel_max = -pull * 0.8
	bits.explosiveness = 0.35
	_release(bits, at)


func _release(bits: CPUParticles3D, at: Vector3) -> void:
	bits.position = at
	bits.one_shot = true
	add_child(bits)
	bits.emitting = true
	_bits.append(bits)
	bits.finished.connect(func() -> void:
		_bits.erase(bits)
		bits.queue_free())


static func _make_bits(color: Color, kind: Bit, size: float, count: int, duration: float) -> CPUParticles3D:
	var bits: CPUParticles3D = CPUParticles3D.new()
	bits.amount = maxi(1, count)
	bits.lifetime = maxf(0.05, duration)
	bits.lifetime_randomness = 0.4
	bits.explosiveness = 0.95
	bits.direction = Vector3.UP
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.angle_min = -180.0
	bits.angle_max = 180.0
	bits.color = color
	bits.mesh = _square()
	var speed: float = size * 1.8 / bits.lifetime
	bits.initial_velocity_min = speed * 0.4
	bits.initial_velocity_max = speed * 1.25
	# Grows or shrinks over its life: start, middle, end.
	var sizes: Vector3 = Vector3(1.0, 0.85, 0.0)
	var big: float = 0.2 + size * 0.16
	match kind:
		Bit.SPARK:
			bits.material_override = look(Shape.STREAK)
			bits.particle_flag_align_y = true
			bits.angle_min = 0.0
			bits.angle_max = 0.0
			bits.mesh = _thin()
			bits.spread = 85.0
			bits.gravity = Vector3.DOWN * speed * 1.2
			big = 0.8 + size * 0.25
		Bit.SHARD:
			bits.mesh = Toon.cylinder(0.07, 0.0, 0.3, 4)
			bits.material_override = Toon.material(color, 0.35, false)
			bits.color = Color.WHITE
			bits.spread = 75.0
			bits.gravity = Vector3.DOWN * speed * 2.4
			big = 1.0
		Bit.PUFF:
			bits.material_override = look(Shape.PUFF)
			bits.color = Color(color, 0.85)
			bits.spread = 88.0
			bits.gravity = Vector3.UP * speed * 0.2
			bits.damping_min = speed
			bits.damping_max = speed * 1.5
			sizes = Vector3(0.45, 1.0, 1.25)
			big *= 1.9
		Bit.FLAME:
			bits.material_override = look(Shape.FLAME)
			bits.spread = 60.0
			bits.gravity = Vector3.UP * speed * 0.5
			bits.damping_min = speed * 0.8
			bits.damping_max = speed * 1.3
			sizes = Vector3(0.45, 1.0, 0.6)
			big *= 2.5
		Bit.EMBER:
			bits.material_override = look(Shape.HALO)
			bits.explosiveness = 0.6
			bits.lifetime_randomness = 0.6
			bits.spread = 180.0
			bits.initial_velocity_min = 0.05
			bits.initial_velocity_max = 0.35
			bits.gravity = Vector3.UP * 0.35
			bits.damping_min = 0.1
			bits.damping_max = 0.3
			bits.tangential_accel_min = -0.6
			bits.tangential_accel_max = 0.6
			sizes = Vector3(0.0, 1.0, 0.0)
			big = 0.24 + size * 0.08
		Bit.FLAKE:
			bits.material_override = look(Shape.STAR)
			bits.spread = 88.0
			bits.gravity = Vector3.DOWN * speed * 0.35
			bits.damping_min = speed * 0.8
			bits.damping_max = speed * 1.2
			big *= 0.7
		Bit.PETAL, Bit.FEATHER:
			bits.material_override = look(Shape.PETAL if kind == Bit.PETAL else Shape.FEATHER)
			bits.spread = 88.0
			bits.gravity = Vector3.DOWN * 0.7
			bits.damping_min = speed * 1.2
			bits.damping_max = speed * 1.8
			bits.initial_velocity_min = speed * 0.8
			bits.initial_velocity_max = speed * 2.2
			bits.angular_velocity_min = -160.0
			bits.angular_velocity_max = 160.0
			sizes = Vector3(0.7, 1.0, 0.7)
			big = (0.3 if kind == Bit.PETAL else 0.46) + size * 0.04
	var curve: Curve = Curve.new()
	curve.max_value = 1.5
	for i: int in 3:
		curve.add_point(Vector2(i * 0.5, sizes[i]))
	bits.scale_amount_curve = curve
	bits.scale_amount_min = big * 0.6
	bits.scale_amount_max = big * 1.3
	return bits


## Light that bursts and fades, on everything around too.
## Softer than the color: on a hero it must not hide the hero, with the halo of the picture on top.
func flash(at: Vector3, color: Color, radius: float, duration: float) -> void:
	_grow(_piece(Shape.HALO, Color(color, FLASH_STRENGTH), at), Vector3.ONE * radius * 1.2, Vector3.ONE * radius * 2.4, duration * 0.6)
	light_up(at, color, 0.5 + radius * 0.9, duration * 1.4)


func star(at: Vector3, color: Color, size: float, duration: float) -> void:
	_grow(_piece(Shape.STAR, color, at), Vector3.ONE * size, Vector3.ONE * size * 2.0, duration * 0.6)


## Curved blade stroke. `lean`: where it goes, in radians.
func cut(at: Vector3, color: Color, size: float, lean: float, duration: float) -> void:
	var blade: MeshInstance3D = _piece(Shape.CUT, color, at)
	# The shader faces the camera: it reads the lean in this corner of the matrix.
	blade.basis = Basis(Vector3(size * 1.7, 0, 0), Vector3(0, size * 1.7, 0), Vector3(0, lean, 1.0))
	_grow(blade, Vector3.ZERO, Vector3.ZERO, duration * 0.75)


func ring(at: Vector3, color: Color, radius: float, duration: float) -> void:
	_grow(_piece(Shape.WAVE, color, at + Vector3.UP * 0.08), Vector3.ONE * radius * 0.5, Vector3.ONE * radius * 2.0, duration * 1.3)


## Burnt, frozen or stained ground that stays a moment.
## It stays `MARK_TURNS` turns, fainter at each.
func stain(at: Vector3, color: Color, radius: float, duration: float) -> void:
	var mark: MeshInstance3D = _new_piece(Shape.STAIN, Color(color, 0.75))
	mark.position = at + Vector3.UP * (0.016 + 0.0004 * (_marks.size() % 8))
	lasting.add_child(mark)
	mark.scale = Vector3.ONE * radius * 1.6
	mark.create_tween().tween_property(mark, "scale", Vector3.ONE * radius * 2.0, minf(duration * 0.1, 0.35)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_marks.append(mark)
	while _marks.size() > MARKS_MAX:
		var oldest: MeshInstance3D = _marks.pop_front()
		if is_instance_valid(oldest):
			_fade_mark(oldest, 1.0)


## Column of light.
func pillar(at: Vector3, color: Color, width: float, duration: float) -> void:
	_grow(_piece(Shape.COLUMN, color, at + Vector3.UP * 2.4), Vector3(width * 2.4, 4.8, 1.0), Vector3(width * 0.7, 5.2, 1.0), duration)


func beam(from: Vector3, to: Vector3, color: Color, width: float, duration: float) -> void:
	if (to - from).length() >= 0.1:
		_streak(from + Vector3.UP * 0.7, to + Vector3.UP * 0.7, color, width * 1.6, width * 0.3, duration * 1.2)


## Circle that turns and tightens under the hero while the spell is prepared.
## Sigil that draws itself, turns and tightens under the hero while the spell is prepared, flares when it goes.
func rune(at: Vector3, color: Color, radius: float, duration: float) -> void:
	var sigil: MeshInstance3D = _piece(Shape.SIGIL, color, at + Vector3.UP * 0.06)
	# The shader draws it until two thirds of its life: the hit comes then.
	_grow(sigil, Vector3.ONE * radius * 2.7, Vector3.ONE * radius * 2.0, duration * 1.5)
	light_up(at, color, 1.0 + radius, duration * 1.5)


## Broken ground: cracks race out from the point and fork, lit from inside by `glow` while they open,
## then go dark, close and fade. Never twice the same.
func cracks(at: Vector3, color: Color, radius: float, duration: float, glow: Color = DUST) -> void:
	if duration <= 0.0:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var holder: Node3D = Node3D.new()
	add_child(holder)
	# Its own copy: its color changes while the cracks open.
	var paint: StandardMaterial3D = Toon.flat(Color(glow, 0.0)).duplicate()
	var lines: Array[Array] = []
	var width: float = clampf(0.07 + radius * 0.025, 0.08, 0.15)
	var count: int = rng.randi_range(7, 9) + roundi(radius * 1.5)
	var turn: float = rng.randf() * TAU
	for i: int in count:
		var angle: float = turn + TAU * (i + rng.randf_range(-0.35, 0.35)) / count
		var start: Vector3 = at + Vector3(sin(angle), 0.0, cos(angle)) * radius * 0.06
		_crack_line(holder, paint, lines, rng, start, angle, radius * rng.randf_range(0.5, 1.0), width, 0.0, radius, true)
	var spread: float = minf(CRACK_SPREAD.x + radius * CRACK_SPREAD.y, duration * 0.3)
	var dark: Color = color.darkened(0.8)
	var tween: Tween = holder.create_tween()
	tween.tween_method(_open_cracks.bind(lines, paint, glow, dark, spread, duration), 0.0, duration, duration)
	tween.tween_callback(holder.queue_free)


## One crack in bends, thinner to its tip; the first one may fork once. Each piece: [mesh, start, way, length, width, when].
func _crack_line(holder: Node3D, paint: Material, lines: Array[Array], rng: RandomNumberGenerator, from: Vector3,
		angle: float, reach: float, width: float, gone: float, radius: float, fork: bool) -> void:
	var parts: int = clampi(roundi(reach / 0.3), 2, 7)
	var step: float = reach / parts
	for part: int in parts:
		angle += rng.randf_range(-0.45, 0.45)
		var way: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		var thin: float = width * lerpf(1.0, 0.3, float(part + 1) / parts)
		var piece: MeshInstance3D = Toon.instance(_unit_box(), paint, from)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.rotation.y = angle
		piece.hide()
		holder.add_child(piece)
		lines.append([piece, from, way, step * 1.06, thin, gone / maxf(radius, 0.1)])
		from += way * step
		gone += step
		if fork and part >= 1 and part < parts - 1 and rng.randf() < 0.3:
			var side: float = rng.randf_range(0.55, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			_crack_line(holder, paint, lines, rng, from, angle + side, step * (parts - part - 1) * 0.7, thin * 0.85, gone, radius, false)


## `time` in seconds. The tips grow while they spread, then only the color and the closing move.
func _open_cracks(time: float, lines: Array[Array], paint: StandardMaterial3D, glow: Color, dark: Color, spread: float, duration: float) -> void:
	var close: float = smoothstep(duration * 0.6, duration, time)
	var heat: float = 1.0 - smoothstep(spread * 0.5, spread + CRACK_GLOW, time)
	if time <= spread + CRACK_GLOW or close > 0.0:
		for line: Array in lines:
			var piece: MeshInstance3D = line[0]
			var grown: float = clampf((time / spread - line[5] * 0.8) * 4.0, 0.0, 1.0)
			grown = 1.0 - (1.0 - grown) * (1.0 - grown)
			piece.visible = grown > 0.0
			if piece.visible:
				var length: float = line[3] * grown
				piece.scale = Vector3(line[4] * lerpf(1.0, 0.35, close) * (1.0 + heat * 0.6), 0.02, length)
				piece.position = line[1] + line[2] * length * 0.5 + Vector3.UP * 0.025
	paint.albedo_color = Color(dark.lerp(glow, heat), 0.92 * (1.0 - close))


static func _unit_box() -> BoxMesh:
	if _box == null:
		_box = Toon.box(Vector3.ONE)
	return _box


## Spikes that jump out of the ground in a circle, then go back.
func spikes(at: Vector3, color: Color, radius: float, duration: float, count: int = 8) -> void:
	var stone: ShaderMaterial = Toon.material(color, 0.08)
	for i: int in count:
		var angle: float = TAU * i / count + 0.2
		var way: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		var height: float = 0.7 + 0.4 * absf(sin(i * 1.9))
		var spike: MeshInstance3D = _simple(Toon.cylinder(0.22, 0.03, height, 5), stone, at + way * radius + Vector3.DOWN * height)
		spike.basis = Basis(way.cross(Vector3.UP).normalized(), -0.45) * Basis(Vector3.UP, i * 1.3)
		var tween: Tween = spike.create_tween()
		tween.tween_property(spike, "position:y", at.y + height * 0.38, duration * 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(duration * 0.5)
		tween.tween_property(spike, "position:y", at.y - height, duration * 0.3)
		tween.tween_callback(spike.queue_free)


## Spear of ice that falls from the sky and breaks.
func icicle(at: Vector3, color: Color, height: float, duration: float) -> void:
	var spear: MeshInstance3D = _simple(Toon.cylinder(0.0, 0.16, height, 5), Toon.material(color, 0.5), at + Vector3.UP * 5.0)
	var tween: Tween = spear.create_tween()
	tween.tween_property(spear, "position:y", at.y + height * 0.45, duration * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(burst.bind(at + Vector3.UP * 0.2, color, Bit.SHARD, 0.9, 5, duration * 1.4))
	tween.tween_callback(burst.bind(at + Vector3.UP * 0.2, FROST, Bit.FLAKE, 0.9, 4, duration * 1.6))
	tween.tween_interval(duration * 1.1)
	tween.tween_property(spear, "scale", Vector3(1.0, 0.02, 1.0), duration * 0.4)
	tween.tween_callback(spear.queue_free)


## A small glow that stays: give it a place and a size, free it when done.
static func mote(color: Color) -> MeshInstance3D:
	var piece: MeshInstance3D = _new_piece(Shape.HALO, color)
	piece.set_instance_shader_parameter("life", 0.0)
	return piece


func _simple(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var piece: MeshInstance3D = Toon.instance(mesh, material, at)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


func _piece(shape: Shape, color: Color, at: Vector3) -> MeshInstance3D:
	var piece: MeshInstance3D = _new_piece(shape, color)
	piece.position = at
	add_child(piece)
	return piece


static func _new_piece(shape: Shape, color: Color) -> MeshInstance3D:
	var on_ground: bool = shape in [Shape.WAVE, Shape.STAIN, Shape.SIGIL]
	var piece: MeshInstance3D = Toon.instance(_ground() if on_ground else _square(), look(shape))
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.set_instance_shader_parameter("tint", color)
	piece.set_instance_shader_parameter("life", 0.0)
	# The shader turns it towards the camera.
	piece.extra_cull_margin = 2.0
	return piece


## Ages from 0 to 1, then goes. Without sizes, it keeps its own.
func _grow(piece: MeshInstance3D, from: Vector3, to: Vector3, duration: float) -> void:
	var tween: Tween = piece.create_tween().set_parallel()
	tween.tween_method(func(life: float) -> void: piece.set_instance_shader_parameter("life", life), 0.0, 1.0, duration)
	if to != Vector3.ZERO:
		piece.scale = from
		tween.tween_property(piece, "scale", to, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(piece.queue_free)


static func _square() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
	return _quad


static func _ground() -> PlaneMesh:
	if _floor == null:
		_floor = PlaneMesh.new()
		_floor.size = Vector2.ONE
	return _floor


static func _thin() -> QuadMesh:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(0.05, 0.42)
	return mesh
