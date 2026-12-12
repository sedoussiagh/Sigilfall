extends SceneTree
## Takes one picture of the game. Run with tools/shot.sh, which lists the options.

var _given: Dictionary[String, String] = {}


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_given[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	GameSettings.path = "user://tools.cfg"
	Strings.install()
	TranslationServer.set_locale(_text("lang", "fr"))
	var data: GameData = GameData.load_all()
	if _given.has("launch"):
		await _launch(data)
	else:
		await _match(data)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if _given.has("crop"):
		var area: PackedStringArray = _given["crop"].split(",")
		image = image.get_region(Rect2i(int(area[0]), int(area[1]), int(area[2]), int(area[3])))
	var width: int = mini(int(_text("width", "900")), image.get_width())
	image.resize(width, image.get_height() * width / image.get_width(), Image.INTERPOLATE_LANCZOS)
	image.save_png(_given["out"])
	quit()


func _launch(data: GameData) -> void:
	GameSettings.player_name = _text("name", "Alice")
	var screen: LaunchScreen = LaunchScreen.new()
	screen.size = Vector2(1280, 720)
	root.add_child(screen)
	screen.setup(data)
	var hero: StringName = StringName(_text("hero", "pyra"))
	screen._choose(data.heroes[hero].id)
	screen.choose_style(hero)
	await create_timer(float(_text("wait", "1.5"))).timeout


func _match(data: GameData) -> void:
	var options: MatchOptions = MatchOptions.new()
	options.class_ids = [StringName(_text("hero", "pyra")), StringName(_text("foe", "kael"))]
	options.map_id = StringName(_text("map", "graybox_01"))
	options.local_player = 0
	options.use_timer = false
	options.save_replay = false
	var screen: MatchScreen = MatchScreen.new()
	screen.size = Vector2(1280, 720)
	root.add_child(screen)
	screen.start(options, data, int(_text("seed", "5")))
	# Without these, the picture shows the choice of the start tile.
	if _given.has("from") or _given.has("spell"):
		_place(screen)
	await create_timer(0.8).timeout
	if _given.has("spell"):
		var at: Vector2i = _tile("at", screen.controller.state.units[1].pos)
		screen.select(StringName(_given["spell"]))
		screen.board.hovered = at
		screen._refresh_highlights()
		await create_timer(0.3).timeout
		if _given.has("cast"):
			screen.click_tile(at)
			await create_timer(float(_text("cast", "0.6"))).timeout
	else:
		await create_timer(float(_text("wait", "0.7"))).timeout


## First turn of the first player, with the heroes where they are asked to be.
func _place(screen: MatchScreen) -> void:
	var state: MatchState = screen.controller.state
	state.phase = MatchState.Phase.TURN
	state.active_player = 0
	state.ap = int(_text("ap", "6"))
	state.move_left = 4
	state.units[0].pos = _tile("from", Vector2i(5, 6))
	state.units[1].pos = _tile("to", Vector2i(8, 6))
	if _given.has("shadow"):
		state.units[0].shadow = _tile("shadow", Vector2i(7, 6))
		state.units[0].shadow_timer = 2
	for id: StringName in state.units[0].cooldowns:
		state.units[0].cooldowns[id] = 0
	screen.board.show_state(state)
	screen._turn_owner = 0
	screen._refresh()
	if _given.has("zoom"):
		(screen.board as BoardWorld).zoom_camera(int(_given["zoom"]))


func _text(key: String, other: String) -> String:
	return _given.get(key, other)


func _tile(key: String, other: Vector2i) -> Vector2i:
	return Vector2i(int(_given[key].get_slice(",", 0)), int(_given[key].get_slice(",", 1))) if _given.has(key) else other
