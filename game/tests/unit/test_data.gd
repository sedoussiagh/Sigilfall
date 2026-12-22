extends GutTest

const MAP_PATH: String = "res://data/maps/graybox_01.map.json"


func _map_source() -> Dictionary:
	var errors: Array[String] = []
	return JsonReader.read(MAP_PATH, errors)


func _errors_of(source: Dictionary) -> String:
	var errors: Array[String] = []
	MapDef.from_dict(source, Fixture.data().rules, errors)
	return "\n".join(errors)


func test_all_files_load_without_error() -> void:
	var data: GameData = GameData.load_all()
	assert_eq(data.errors, [] as Array[String])
	assert_eq(data.classes.size(), 8)
	assert_eq(data.classes[&"pyra"].hp, 300)
	assert_eq(data.shards.size(), 5)
	assert_eq(data.rules.spawn_distance_max, 20)


func test_every_class_has_six_abilities_and_one_ultimate() -> void:
	for def: ClassDef in Fixture.data().classes.values():
		assert_eq(def.abilities.size(), Hud.ABILITY_KEYS.size(), def.id)
		var costs: Array = def.abilities.map(func(ability: AbilityDef) -> int: return ability.cost)
		assert_eq(def.abilities.back().kind, &"ultimate", def.id)
		assert_eq(costs.max(), def.abilities.back().cost, "the ultimate is the most expensive")
		assert_eq(costs.count(costs.max()), 1, def.id)


func test_every_number_is_int() -> void:
	var errors: Array[String] = []
	for file: String in ["rules", "shards", "classes/pyra", "classes/kael", "ai/personalities", "maps/graybox_01.map"]:
		var content: Variant = JsonReader.read("res://data/%s.json" % file, errors)
		assert_false(_has_float(content), file)
	assert_eq(errors, [] as Array[String])


func test_fraction_is_rejected() -> void:
	var errors: Array[String] = []
	JsonReader.parse('{"hp": 1.5}', "x", errors)
	assert_string_contains("\n".join(errors), "not a whole number")


func test_valid_map_passes() -> void:
	assert_eq(_errors_of(_map_source()), "")


func test_even_size_is_rejected() -> void:
	var source: Dictionary = _map_source()
	source["size"] = [16, 13]
	assert_string_contains(_errors_of(source), "must be odd")


func test_second_center_is_rejected() -> void:
	var source: Dictionary = _map_source()
	source["tiles"][0] = "C.#...........#.."
	assert_string_contains(_errors_of(source), "exactly one C")


func test_broken_symmetry_is_rejected() -> void:
	var source: Dictionary = _map_source()
	source["tiles"][0] = "#.#...........#.."
	assert_string_contains(_errors_of(source), "not symmetric")


func test_wrong_spawn_distance_is_rejected() -> void:
	var source: Dictionary = _map_source()
	source["tiles"][6] = "...1....C....2..."
	assert_string_contains(_errors_of(source), "spawn distance")


func test_unreachable_tile_is_rejected() -> void:
	var source: Dictionary = _map_source()
	source["tiles"][0] = ".##...........#.."
	source["tiles"][1] = "#.......#....S..."
	source["tiles"][2] = "#S..........#...."
	source["tiles"][0] = ".#............#.."
	assert_string_contains(_errors_of(source), "can't be reached")


func _has_float(value: Variant) -> bool:
	if value is Array:
		return value.any(_has_float)
	if value is Dictionary:
		return value.values().any(_has_float)
	return value is float


## The balance of rules 0.13.0 had left old numbers in the help of seven spells.
func test_the_text_of_each_spell_gives_its_damage() -> void:
	var texts: Dictionary = JsonReader.read("res://ui/strings.json", [] as Array[String])
	for def: ClassDef in Fixture.data().heroes.values():
		for ability: AbilityDef in def.abilities:
			for effect: Dictionary in ability.effects:
				for key: String in ["amount", "execute_amount", "amount_without_spear", "amount_at_range", "damage"]:
					if not effect.get(key) is Array and key != "damage":
						continue
					for number: Variant in effect[key] if effect.get(key) is Array else [effect.get(key)]:
						for text: String in texts["DETAIL_%s_%s" % [def.id, ability.id]].values():
							assert_true(number == null or text.contains(str(int(number))), "%s %s" % [ability.id, text])
