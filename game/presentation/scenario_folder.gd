class_name ScenarioFolder
extends RefCounted
## Where saved situations live: bug_reports/ next to game/ when running from the project.

const SAVED: String = "bug_reports"
const TESTS: String = "res://tests/scenarios"


static func saved_path() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join("..").path_join(SAVED).simplify_path()
	return "user://".path_join(SAVED)


## Returns the file path, or an empty text if it can't be written.
static func save(scenario: Scenario, folder: String = saved_path()) -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var stamp: String = Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	var path: String = folder.path_join("%s.json" % stamp)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Can't write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return ""
	file.store_string(JSON.stringify(scenario.to_dict(), "\t"))
	return path


## Saved situations, newest first, then the ones used as tests.
static func list() -> Array[String]:
	var paths: Array[String] = []
	for folder: String in [saved_path(), TESTS]:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		var names: Array = Array(DirAccess.get_files_at(folder)).filter(
			func(file_name: String) -> bool: return file_name.ends_with(".json"))
		names.sort()
		names.reverse()
		for file_name: String in names:
			paths.append(folder.path_join(file_name))
	return paths


static func read(path: String, data: GameData, errors: Array[String]) -> Scenario:
	if not FileAccess.file_exists(path):
		errors.append("%s: file not found" % path)
		return null
	return Scenario.parse(FileAccess.get_file_as_string(path), path.get_file(), data, errors)
