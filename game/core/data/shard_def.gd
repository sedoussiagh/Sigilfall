class_name ShardDef
extends RefCounted

var id: StringName
var weight: int
var effect: Dictionary


static func from_dict(source: Dictionary, errors: Array[String]) -> ShardDef:
	var def: ShardDef = ShardDef.new()
	if JsonReader.require(source, ["id", "weight", "effect"], "shards", errors):
		def.id = StringName(source["id"])
		def.weight = source["weight"]
		def.effect = source["effect"]
	return def


func amount(greater: bool) -> int:
	return effect["greater_amount"] if greater else effect["amount"]
