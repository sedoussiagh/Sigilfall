class_name AbilityDef
extends RefCounted
## One ability: targeting and effects stay as data, see docs/07 section 6.

const KINDS: Array[String] = ["spell", "ultimate"]
const TARGETINGS: Array[String] = [
	"unit", "self", "tile", "line_tile", "direction", "enemy_within", "free_tile", "tile_pair", "own_wall", "own_shadow", "own_spear",
]
## Ops whose damage is drawn between two numbers.
const DAMAGE_OPS: Array[String] = ["damage", "damage_line", "mark_strike", "shatter_wall", "damage_around", "recall_spear", "mark_line", "strike_crossed"]
const OPS: Array[String] = [
	"damage", "damage_line", "shield", "heal", "push", "pull", "dash_to_target", "apply_status",
	"ignite", "mark_strike", "teleport", "swap_shadow", "slide", "raise_wall", "shatter_wall", "create_smoke",
	"jump", "damage_around", "set_trap", "clear_shadow", "self_status", "gain_move",
	"plant_spear", "recall_spear", "mark_line", "gain_thirst", "spend_thirst", "strike_crossed",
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
## Chance of a critical hit, in percent.
var crit: int
## Only with the spear in hand.
var needs_spear: bool
## Not in the turn this other ability was used.
var not_after: StringName
## Gives 1 Thirst when it hurts the enemy.
var feeds: bool
## HP it costs, whatever the shield.
var life: int
var targeting: Dictionary
var effects: Array[Dictionary] = []
## Boost that makes it reach farther (see BoonDef).
var range_boost: StringName


static func from_dict(source: Dictionary, label: String, errors: Array[String]) -> AbilityDef:
	var def: AbilityDef = AbilityDef.new()
	if not JsonReader.require(source, ["id", "kind", "cost", "targeting", "effects"], label, errors):
		return def
	def.id = StringName(source["id"])
	def.range_boost = StringName("%s_range" % def.id)
	def.kind = StringName(source["kind"])
	def.cost = source["cost"]
	def.cooldown = source.get("cooldown", 0)
	def.start_cooldown = source.get("start_cooldown", 0)
	def.per_turn = source.get("per_turn", 0)
	def.crit = source.get("crit", 0)
	def.needs_spear = source.get("needs_spear", false)
	def.not_after = StringName(source.get("not_after", ""))
	def.feeds = source.get("feeds", false)
	def.life = source.get("life", 0)
	def.targeting = source["targeting"]
	var name: String = "%s.%s" % [label, def.id]
	if not String(def.kind) in KINDS:
		errors.append("%s: unknown kind \"%s\"" % [name, def.kind])
	if not def.targeting.get("type", "") in TARGETINGS:
		errors.append("%s: unknown targeting \"%s\"" % [name, def.targeting.get("type", "")])
	for effect: Dictionary in source["effects"]:
		if not effect.get("op", "") in OPS:
			errors.append("%s: unknown op \"%s\"" % [name, effect.get("op", "")])
		for key: String in ["amount", "execute_amount", "amount_without_spear", "amount_at_range", "bonus_on_fire"]:
			var ranged: bool = effect.get("op", "") in DAMAGE_OPS or effect.get("op", "") == "shield"
			if ranged and (key == "amount" or effect.has(key)) and not _is_range(effect.get(key)):
				errors.append("%s: \"%s\" must be [lowest, highest]" % [name, key])
		def.effects.append(effect)
	if def.crit < 0 or def.crit > 100:
		errors.append("%s: crit is a percentage" % name)
	return def


static func _is_range(value: Variant) -> bool:
	return value is Array and value.size() == 2 and value[0] > 0 and value[0] <= value[1]


## [lowest, highest] damage drawn, before any bonus. Empty if the ability draws none.
func damage_range() -> Array:
	for effect: Dictionary in effects:
		if effect["op"] in DAMAGE_OPS:
			return effect["amount"]
	return []


func targeting_type() -> String:
	return targeting["type"]


func min_range() -> int:
	return targeting["range"][0]


func max_range() -> int:
	return targeting["range"][1]


func has_op(op: String) -> bool:
	return effects.any(func(effect: Dictionary) -> bool: return effect["op"] == op)
