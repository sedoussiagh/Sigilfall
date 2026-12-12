extends SceneTree
## Writes the licenses of Godot and of what it contains. They must go with every copy of the game.


func _initialize() -> void:
	var file: FileAccess = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string("Sigilfall is made with Godot Engine (godotengine.org).\n\n" + Engine.get_license_text() + "\n")
	for part: Dictionary in Engine.get_copyright_info():
		file.store_string("\n== %s ==\n" % part["name"])
		for piece: Dictionary in part["parts"]:
			file.store_string("Copyright: %s\nLicense: %s\n" % ["; ".join(piece["copyright"]), piece["license"]])
	var texts: Dictionary = Engine.get_license_info()
	for license: String in texts:
		file.store_string("\n---- %s ----\n%s\n" % [license, texts[license]])
	file.close()
	quit()
