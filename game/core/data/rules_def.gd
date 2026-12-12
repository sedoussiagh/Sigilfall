class_name RulesDef
extends RefCounted
## Global numbers from game/data/rules.json.

const KEYS: Array[String] = [
	"eliminations_to_win", "ult_threshold", "loser_bonus_ult_charge", "max_sigil_stacks",
	"shield_duration_enemy_turns", "chasm_push_damage", "first_shard_round_turn",
	"shard_interval_round_turns", "greater_shard_from_round_turn", "max_shards_on_board",
	"sigil_burn_from_round_turn", "turn_seconds", "reserve_seconds_per_round",
]

var rules_version: String
var eliminations_to_win: int
var ult_threshold: int
var loser_bonus_ult_charge: int
var max_sigil_stacks: int
var shield_duration_enemy_turns: int
var chasm_push_damage: int
var first_shard_round_turn: int
var shard_interval_round_turns: int
var greater_shard_from_round_turn: int
var max_shards_on_board: int
var sigil_burn_from_round_turn: int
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
