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
	assert_eq(data.classes.size(), 4)
	assert_eq(data.classes[&"pyra"].hp, 18)
	assert_eq(data.shards.size(), 5)
	assert_eq(data.rules.spawn_distance_max, 14)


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
	source["tiles"][6] = "1.......C.......2"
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
