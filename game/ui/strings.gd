class_name Strings
extends RefCounted
## Registers the texts of strings.json: {"KEY": {"en": "...", "fr": "..."}}.

const PATH: String = "res://ui/strings.json"
const LOCALES: Array[String] = ["en", "fr"]

static var _installed: bool = false


static func install() -> void:
	if _installed:
		return
	_installed = true
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for locale: String in LOCALES:
		var translation: Translation = Translation.new()
		translation.locale = locale
		for key: String in table:
			translation.add_message(key, table[key][locale])
		TranslationServer.add_translation(translation)
	TranslationServer.set_locale("fr" if OS.get_locale_language() == "fr" else "en")
