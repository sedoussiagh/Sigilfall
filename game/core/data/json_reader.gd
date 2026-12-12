class_name JsonReader
extends RefCounted
## Reads JSON files. Godot parses every number as float: they are converted to int here, once.


## Returns null and adds a message to `errors` if the file can't be used.
static func read(path: String, errors: Array[String]) -> Variant:
	if not FileAccess.file_exists(path):
		errors.append("%s: file not found" % path)
		return null
	return parse(FileAccess.get_file_as_string(path), path, errors)


static func parse(text: String, label: String, errors: Array[String]) -> Variant:
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		errors.append("%s:%d: %s" % [label, json.get_error_line(), json.get_error_message()])
		return null
	return to_ints(json.data, label, errors)


static func to_ints(value: Variant, label: String, errors: Array[String]) -> Variant:
	if value is float:
		var number: int = int(value)
		if not is_equal_approx(value, number):
			errors.append("%s: %s is not a whole number" % [label, value])
		return number
	if value is Array:
		var list: Array = []
		for item: Variant in value:
			list.append(to_ints(item, label, errors))
		return list
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value:
			result[key] = to_ints(value[key], "%s.%s" % [label, key], errors)
		return result
	return value


static func require(source: Dictionary, keys: Array[String], label: String, errors: Array[String]) -> bool:
	var ok: bool = true
	for key: String in keys:
		if not source.has(key):
			errors.append("%s: missing \"%s\"" % [label, key])
			ok = false
	return ok
