extends SceneTree
## Adds files to an existing zip without touching what is in it (the macOS app keeps its executable bits).
## Usage: godot --headless -s tools/export/add_to_zip.gd -- <zip> <file>...


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var zip := ZIPPacker.new()
	if zip.open(args[0], ZIPPacker.APPEND_ADDINZIP) != OK:
		quit(1)
		return
	for i: int in range(1, args.size()):
		zip.start_file(args[i].get_file())
		zip.write_file(FileAccess.get_file_as_bytes(args[i]))
		zip.close_file()
	zip.close()
	quit()
