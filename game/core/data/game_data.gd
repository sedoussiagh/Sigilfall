class_name GameData
extends RefCounted
## Every definition the engine needs. Check `errors` after loading.

const CLASS_IDS: Array[String] = ["pyra", "warden", "shade", "kael"]
const MAP_IDS: Array[String] = ["graybox_01", "frozen_pass", "ashen_ruins"]

var rules: RulesDef
var classes: Dictionary[StringName, ClassDef] = {}
var maps: Dictionary[StringName, MapDef] = {}
var shards: Array[ShardDef] = []
var first_shard_type: StringName
var errors: Array[String] = []


static func load_all(root: String = "res://data") -> GameData:
	var data: GameData = GameData.new()
	data.rules = RulesDef.from_dict(data._read("%s/rules.json" % root), data.errors)
	for class_id: String in CLASS_IDS:
		var source: Dictionary = data._read("%s/classes/%s.json" % [root, class_id])
		data.classes[StringName(class_id)] = ClassDef.from_dict(source, class_id, data.errors)
	for map_id: String in MAP_IDS:
		var source: Dictionary = data._read("%s/maps/%s.map.json" % [root, map_id])
		data.maps[StringName(map_id)] = MapDef.from_dict(source, data.rules, data.errors)
	var shard_file: Dictionary = data._read("%s/shards.json" % root)
	data.first_shard_type = StringName(shard_file.get("first_type", ""))
	for source: Dictionary in shard_file.get("types", []):
		data.shards.append(ShardDef.from_dict(source, data.errors))
	if data.shard(data.first_shard_type) == null:
		data.errors.append("shards: first_type \"%s\" is not in the list" % data.first_shard_type)
	return data


## Null if the type doesn't exist.
func shard(type: StringName) -> ShardDef:
	for def: ShardDef in shards:
		if def.id == type:
			return def
	return null


func _read(path: String) -> Dictionary:
	var content: Variant = JsonReader.read(path, errors)
	return content if content is Dictionary else {}
