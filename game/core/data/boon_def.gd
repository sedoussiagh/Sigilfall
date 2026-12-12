class_name BoonDef
extends RefCounted
## A bonus chosen between two rounds, kept until the end of the match. Docs/15 section 14.

const EFFECTS: Array[String] = [
	"move", "ap_saved", "max_hp", "start_shield", "crit", "shard_heal", "fire_reduction", "last_breath_ap", "last_breath_pct",
	"fire_turns", "dash_shield", "collision", "chain_hook_range", "wall_hp", "basic_chill", "shadow_turns", "smoke_reduction",
]

var id: StringName
## The only class it is offered to, or empty for all.
var class_id: StringName
## A spell the hero must have: not every style has it. Empty = none.
var needs: StringName
## What it adds. UnitState.boost() gives the total.
var effect: Dictionary[StringName, int] = {}


static func from_dict(source: Dictionary, errors: Array[String]) -> BoonDef:
	var def: BoonDef = BoonDef.new()
	if not JsonReader.require(source, ["id", "effect"], "boons", errors):
		return def
	def.id = StringName(source["id"])
	def.class_id = StringName(source.get("class", ""))
	def.needs = StringName(source.get("needs", ""))
	for key: String in source["effect"]:
		if not key in EFFECTS:
			errors.append("boon %s: unknown effect \"%s\"" % [def.id, key])
		def.effect[StringName(key)] = source["effect"][key]
	return def
