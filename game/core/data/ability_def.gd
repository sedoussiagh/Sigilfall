class_name AbilityDef
extends RefCounted
## One ability: targeting and effects stay as data, see docs/07 section 6.

const KINDS: Array[String] = ["spell", "ultimate"]
const TARGETINGS: Array[String] = [
	"unit", "self", "tile", "line_tile", "direction", "enemy_within", "free_tile", "tile_pair", "own_wall", "own_shadow",
]
const OPS: Array[String] = [
	"damage", "damage_line", "shield", "heal", "push", "pull", "dash_to_target", "apply_status",
	"ignite", "mark_strike", "teleport", "swap_shadow", "slide", "raise_wall", "shatter_wall", "create_smoke",
]

var id: StringName
var kind: StringName
## Action points.
var cost: int
var cooldown: int
## Cooldown at the start of a round.
var start_cooldown: int
## Uses allowed in one turn, 0 = no limit but the cooldown.
var per_turn: int
var targeting: Dictionary
var effects: Array[Dictionary] = []


static func from_dict(source: Dictionary, label: String, errors: Array[String]) -> AbilityDef:
	var def: AbilityDef = AbilityDef.new()
	if not JsonReader.require(source, ["id", "kind", "cost", "targeting", "effects"], label, errors):
		return def
	def.id = StringName(source["id"])
	def.kind = StringName(source["kind"])
	def.cost = source["cost"]
	def.cooldown = source.get("cooldown", 0)
	def.start_cooldown = source.get("start_cooldown", 0)
	def.per_turn = source.get("per_turn", 0)
	def.targeting = source["targeting"]
	var name: String = "%s.%s" % [label, def.id]
	if not String(def.kind) in KINDS:
		errors.append("%s: unknown kind \"%s\"" % [name, def.kind])
	if not def.targeting.get("type", "") in TARGETINGS:
		errors.append("%s: unknown targeting \"%s\"" % [name, def.targeting.get("type", "")])
	for effect: Dictionary in source["effects"]:
		if not effect.get("op", "") in OPS:
			errors.append("%s: unknown op \"%s\"" % [name, effect.get("op", "")])
		def.effects.append(effect)
	return def


func targeting_type() -> String:
	return targeting["type"]


func min_range() -> int:
	return targeting["range"][0]


func max_range() -> int:
	return targeting["range"][1]


func has_op(op: String) -> bool:
	return effects.any(func(effect: Dictionary) -> bool: return effect["op"] == op)
