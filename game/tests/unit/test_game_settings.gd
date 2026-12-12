extends GutTest

const PATH: String = "user://test_settings.cfg"

var _path: String = GameSettings.path


func before_each() -> void:
	GameSettings.path = PATH
	GameSettings.quality = GameSettings.Quality.MEDIUM
	GameSettings.tactical = false
	GameSettings.column_right = false
	GameSettings.column_wide = false


func after_each() -> void:
	DirAccess.remove_absolute(PATH)
	before_each()
	GameSettings.path = _path


func test_choices_are_kept() -> void:
	GameSettings.quality = GameSettings.Quality.HIGH
	GameSettings.tactical = true
	GameSettings.column_right = true
	GameSettings.reduce_motion = true
	GameSettings.column_wide = true
	GameSettings.write()
	GameSettings.reduce_motion = false
	GameSettings.column_right = false
	GameSettings.column_wide = false
	GameSettings.quality = GameSettings.Quality.LOW
	GameSettings.tactical = false
	GameSettings.read()
	assert_eq(GameSettings.quality, GameSettings.Quality.HIGH)
	assert_true(GameSettings.tactical)
	assert_true(GameSettings.column_right and GameSettings.column_wide)
	assert_true(GameSettings.reduce_motion)
	GameSettings.reduce_motion = false


func test_a_missing_or_wrong_file_is_harmless() -> void:
	GameSettings.read()
	assert_eq(GameSettings.quality, GameSettings.Quality.MEDIUM)
	var file: ConfigFile = ConfigFile.new()
	file.set_value("view", "quality", 99)
	file.save(PATH)
	GameSettings.read()
	assert_eq(GameSettings.quality, GameSettings.Quality.HIGH)


func test_tactical_mode_keeps_the_match_and_changes_only_the_map() -> void:
	Strings.install()
	var options: MatchOptions = MatchOptions.new()
	options.use_timer = false
	options.save_replay = false
	var screen: MatchScreen = MatchScreen.new()
	screen.size = Vector2(1280, 720)
	add_child_autofree(screen)
	screen.start(options, Fixture.data(), 5)
	var before: int = screen.controller.state.state_hash()
	var world: BoardWorld = screen.board as BoardWorld
	assert_true(world._map is TempleMap)
	screen.toggle_tactical()
	assert_true(world._map is TacticalMap)
	screen.set_view(MatchOptions.View.TOP)
	screen.toggle_tactical()
	world = screen.board as BoardWorld
	assert_true(world._map is TacticalMap, "from a graybox view, T opens the tactical board")
	screen.toggle_tactical()
	assert_true(world._map is TempleMap)
	assert_eq(screen.controller.state.state_hash(), before)
	for map: WorldMap in [TempleMap.new(), TacticalMap.new()]:
		map.setup(world.shown.board.map)
		for tile: Vector2i in map.map.all_tiles():
			assert_eq(map._obstacles.has(tile), map.map.at(tile) == MapDef.WALL)
		map.free()


func test_the_temple_kit_respects_its_budgets() -> void:
	var kit: Dictionary = PropKit.load_kit(TempleMap.KIT)
	for piece: StringName in kit:
		assert_lte((kit[piece] as Mesh).get_faces().size() / 3, 2000, piece)
