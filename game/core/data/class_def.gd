class_name ClassDef
extends RefCounted
## One hero in one of their styles. Each style after the first changes two spells, nothing else. A new hero may have only one.

## The lists of spells of the styles after the first, in the order of "styles".
const STYLE_LISTS: Array[String] = ["second_style", "third_style"]
## Between the class and the style in `key`.
const STYLE_MARK: String = ":"

var id: StringName
## What names this class and this style everywhere: "pyra", or "pyra:explosive" for another style.
var key: StringName
var style: StringName
var display_name: String
var hp: int
var move: int
var abilities: Array[AbilityDef] = []


static func from_dict(source: Dictionary, label: String, errors: Array[String]) -> ClassDef:
	var def: ClassDef = ClassDef.new()
	if not JsonReader.require(source, ["id", "name", "hp", "move", "styles", "abilities"], label, errors):
		return def
	if not JsonReader.require(source, STYLE_LISTS.slice(0, source["styles"].size() - 1), label, errors):
		return def
	def.id = StringName(source["id"])
	def.key = def.id
	def.style = StringName(source["styles"][0])
	def.display_name = source["name"]
	def.hp = source["hp"]
	def.move = source["move"]
	for ability: Dictionary in source["abilities"]:
		def.abilities.append(AbilityDef.from_dict(ability, String(def.id), errors))
	return def


## The same hero with the spells of style `index` (1 or more) in place of the ones they replace.
static func other_style(first: ClassDef, source: Dictionary, index: int, errors: Array[String]) -> ClassDef:
	var def: ClassDef = ClassDef.new()
	def.id = first.id
	def.style = StringName(source["styles"][index])
	def.key = StringName("%s%s%s" % [first.id, STYLE_MARK, def.style])
	def.display_name = first.display_name
	def.hp = first.hp
	def.move = first.move
	def.abilities = first.abilities.duplicate()
	for ability: Dictionary in source[STYLE_LISTS[index - 1]]:
		var old: AbilityDef = first.ability(StringName(ability.get("replaces", "")))
		if old == null:
			errors.append("%s: \"%s\" replaces no spell" % [def.key, ability.get("id", "")])
		else:
			def.abilities[def.abilities.find(old)] = AbilityDef.from_dict(ability, String(def.id), errors)
	return def


## Null if this class has no such ability.
func ability(ability_id: StringName) -> AbilityDef:
	for def: AbilityDef in abilities:
		if def.id == ability_id:
			return def
	return null
