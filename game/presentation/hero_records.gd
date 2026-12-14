class_name HeroRecords
extends RefCounted
## What the player did, match after match, with each hero: for the averages of the last screen.
## Kept on this computer only. Never changes the rules.

## Counted per match, then summed.
const KEYS: Array[String] = ["dealt", "best_turn", "shards"]

## Tests use another file.
static var path: String = "user://records.cfg"


## Averages of the matches played with this hero (class id), and "matches". Empty before the first one.
static func averages(class_id: StringName) -> Dictionary:
	var file: ConfigFile = _load()
	var section: String = String(class_id)
	var matches: int = int(file.get_value(section, "matches", 0))
	if matches <= 0:
		return {}
	var result: Dictionary = {"matches": matches}
	for key: String in KEYS:
		result[key] = float(file.get_value(section, key, 0)) / matches
	return result


## Adds one match. `row` holds every one of KEYS.
static func add(class_id: StringName, row: Dictionary) -> void:
	var file: ConfigFile = _load()
	var section: String = String(class_id)
	file.set_value(section, "matches", int(file.get_value(section, "matches", 0)) + 1)
	for key: String in KEYS:
		file.set_value(section, key, int(file.get_value(section, key, 0)) + int(row[key]))
	var error: Error = file.save(path)
	if error != OK:
		push_error("Can't write %s: %s" % [path, error_string(error)])


static func _load() -> ConfigFile:
	var file: ConfigFile = ConfigFile.new()
	file.load(path)
	return file
