class_name ClassDef
extends RefCounted

var id: StringName
var display_name: String
var hp: int
var move: int
var abilities: Array[AbilityDef] = []


static func from_dict(source: Dictionary, label: String, errors: Array[String]) -> ClassDef:
	var def: ClassDef = ClassDef.new()
	if not JsonReader.require(source, ["id", "name", "hp", "move", "abilities"], label, errors):
		return def
	def.id = StringName(source["id"])
	def.display_name = source["name"]
	def.hp = source["hp"]
	def.move = source["move"]
	for ability: Dictionary in source["abilities"]:
		def.abilities.append(AbilityDef.from_dict(ability, String(def.id), errors))
	return def


## Null if this class has no such ability.
func ability(ability_id: StringName) -> AbilityDef:
	for def: AbilityDef in abilities:
		if def.id == ability_id:
			return def
	return null
