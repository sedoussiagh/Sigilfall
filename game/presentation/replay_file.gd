class_name ReplayFile
extends RefCounted
## The last finished match, kept on disk.

const PATH: String = "user://last_replay.json"


static func save(replay: Replay) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_error("Can't write %s: %s" % [PATH, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(replay.to_dict()))


## Null if there is none, or if it was made with other rules.
static func load_last(rules_version: String) -> Replay:
	if not FileAccess.file_exists(PATH):
		return null
	var content: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not content is Dictionary or content.get("rules_version", "") != rules_version:
		return null
	return Replay.from_dict(content)
