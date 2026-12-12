extends GutTest

const PATH: String = "user://test_settings.cfg"


func after_each() -> void:
	ViewSettings.quality = ViewSettings.Quality.MEDIUM
	DirAccess.remove_absolute(PATH)


func test_quality_is_kept() -> void:
	ViewSettings.quality = ViewSettings.Quality.HIGH
	ViewSettings.write(PATH)
	ViewSettings.quality = ViewSettings.Quality.LOW
	ViewSettings.read(PATH)
	assert_eq(ViewSettings.quality, ViewSettings.Quality.HIGH)


func test_a_missing_or_wrong_file_is_harmless() -> void:
	ViewSettings.read(PATH)
	assert_eq(ViewSettings.quality, ViewSettings.Quality.MEDIUM)
	var file: ConfigFile = ConfigFile.new()
	file.set_value("view", "quality", 99)
	file.save(PATH)
	ViewSettings.read(PATH)
	assert_eq(ViewSettings.quality, ViewSettings.Quality.HIGH)
