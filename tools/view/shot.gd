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
	elif _given.has("figure"):
		await _figure()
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


## The hero alone, from several sides in one picture.
func _figure() -> void:
	var views: Dictionary[String, Vector3] = {"front": Vector3(0.9, 1.5, 4.6), "back": Vector3(-1.2, 1.6, -4.5), "side": Vector3(4.6, 1.5, 0.5), "bust": Vector3(0.6, 1.7, 2.5)}
	var row: HBoxContainer = HBoxContainer.new()
	row.size = Vector2(1280, 720)
	row.add_theme_constant_override("separation", 0)
	root.add_child(row)
	for view: String in _text("views", "front,bust,back").split(","):
		var holder: SubViewportContainer = SubViewportContainer.new()
		holder.stretch = true
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(holder)
		var port: SubViewport = SubViewport.new()
		port.own_world_3d = true
		port.msaa_3d = Viewport.MSAA_4X
		holder.add_child(port)
		var air: WorldEnvironment = WorldEnvironment.new()
		air.environment = Environment.new()
		air.environment.background_mode = Environment.BG_COLOR
		air.environment.background_color = Color("3b5a5a")
		air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.environment.ambient_light_color = Color("6f9fb8")
		air.environment.ambient_light_energy = 0.55
		port.add_child(air)
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(24.0), 0.0)
		sun.light_color = Color("fff0d8")
		port.add_child(sun)
		var figure: HeroFigure = HeroFigure.create(StringName(_text("hero", "pyra")))
		port.add_child(figure)
		if _given.has("clip"):
			figure.play(StringName(_given["clip"]))
		var camera: Camera3D = Camera3D.new()
		camera.fov = 28.0
		port.add_child(camera)
		camera.look_at_from_position(views[view], Vector3(0, 1.45 if view == "bust" else 1.0, 0))
	await create_timer(float(_text("wait", "1.0"))).timeout


func _match(data: GameData) -> void:
	var options: MatchOptions = MatchOptions.new()
	options.class_ids = [StringName(_text("hero", "pyra")), StringName(_text("foe", "kael"))]
	options.map_id = StringName(_text("map", "graybox_01"))
	options.local_player = 0
	options.names = ["Alice", _text("foe_name", "")]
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
	if _given.has("spear"):
		state.units[0].spear = _tile("spear", Vector2i(9, 6))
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
