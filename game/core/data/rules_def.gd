class_name RulesDef
extends RefCounted
## Global numbers from game/data/rules.json.

const KEYS: Array[String] = [
	"eliminations_to_win", "ap_per_turn", "ap_saved_max", "tackle_cost", "loser_bonus_ap", "max_sigil_stacks", "sigil_stack_damage",
	"shield_duration_enemy_turns", "critical_damage_pct", "chill_to_root", "thirst_max", "push_damage_per_tile", "fire_damage", "fire_duration_enemy_turns",
	"barrel_damage", "barrel_radius", "pillar_hp", "pillar_damage", "pillar_length",
	"first_shard_round_turn",
	"shard_interval_round_turns", "greater_shard_from_round_turn", "max_shards_on_board",
	"shard_distance_to_units",
	"sigil_burn_from_round_turn", "sigil_burn_step", "turn_seconds", "reserve_seconds_per_round",
]

var rules_version: String
var eliminations_to_win: int
## Action points at the start of a turn, and how many unused ones stay for the next.
var ap_per_turn: int
var ap_saved_max: int
## Extra Move for a step that leaves a tile next to the enemy (docs/15 section 2).
var tackle_cost: int
var loser_bonus_ap: int
var max_sigil_stacks: int
## Extra damage per stack.
var sigil_stack_damage: int
var shield_duration_enemy_turns: int
## Damage of a critical hit, in percent of the damage drawn.
var critical_damage_pct: int
## Marks of Chill that keep a unit from walking on its next turn.
var chill_to_root: int
## Most Thirst the sword of Morgrave holds.
var thirst_max: int
## [lowest, highest] per tile the push had left, against an obstacle or at a chasm.
var push_damage_per_tile: Array
var fire_damage: Array
var fire_duration_enemy_turns: int
var barrel_damage: int
## Tiles around the barrel, diagonals included.
var barrel_radius: int
var pillar_hp: int
var pillar_damage: int
## Tiles a pillar covers when it falls.
var pillar_length: int
var first_shard_round_turn: int
var shard_interval_round_turns: int
var greater_shard_from_round_turn: int
var max_shards_on_board: int
## A beam appears at least this far from both units.
var shard_distance_to_units: int
var sigil_burn_from_round_turn: int
## HP lost on the first burning round-turn, and added on each of the next ones.
var sigil_burn_step: int
var turn_seconds: int
var reserve_seconds_per_round: int
var spawn_distance_min: int
var spawn_distance_max: int


static func from_dict(source: Dictionary, errors: Array[String]) -> RulesDef:
	var def: RulesDef = RulesDef.new()
	if not JsonReader.require(source, KEYS + (["rules_version", "spawn_distance"] as Array[String]), "rules", errors):
		return def
	for key: String in KEYS:
		def.set(key, source[key])
	def.rules_version = source["rules_version"]
	def.spawn_distance_min = source["spawn_distance"][0]
	def.spawn_distance_max = source["spawn_distance"][1]
	return def
