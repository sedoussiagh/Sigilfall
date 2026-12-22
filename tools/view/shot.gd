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
	elif _given.has("plaza"):
		await _plaza(data)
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
	if _given.has("friend"):
		var link: MatchLink = MatchLink.new()
		link._friend_name = _given["friend"]
		screen.add_child(link)
		screen.offer_rematch(link)
	await create_timer(float(_text("wait", "1.5"))).timeout


## The plaza with made-up players, no relay. One of them in a match, one selected, a challenge received with ask=1.
func _plaza(data: GameData) -> void:
	var link: PlazaLink = PlazaLink.new()
	root.add_child(link)
	link.state = PlazaLink.State.ENTERING
	var me: PlazaPlayer = PlazaPlayer.create("", _text("name", "Alice"), StringName(_text("hero", "pyra")), Vector2i(25, 25))
	link._me = me
	var screen: PlazaScreen = PlazaScreen.new()
	screen.size = Vector2(1280, 720)
	root.add_child(screen)
	screen.setup(data, link, me)
	link.handle({"type": "welcome", "id": "ME", "players": [
		{"id": "B", "name": "Bastien", "hero": "kael", "x": 16, "y": 21, "busy": false},
		{"id": "C", "name": "Chloe", "hero": "shade", "x": 20, "y": 16, "busy": true},
		{"id": "D", "name": "Dimitri", "hero": "warden", "x": 24, "y": 20, "busy": false},
		{"id": "E", "name": "Elise", "hero": "nyra", "x": 13, "y": 24, "busy": false}]})
	screen.select("B")
	if _given.has("place"):
		screen.world.hovered_place = _text("place", "dummy")
		screen.world.walk("ME", screen.world.near_place(_text("place", "dummy")))
		screen.world._process(30.0)
		screen.use_place(_text("place", "dummy"))
	if _given.has("walk"):
		screen.world.walk("ME", _tile("walk", Vector2i(20, 20)))
		screen.world._process(0.25)
	if _given.has("zoom"):
		screen.world.zoom_by(int(_text("zoom", "1")), false)
	if _given.has("offline"):
		link.closed.emit("PLAZA_LOST")
	if _given.has("ask"):
		link.handle({"type": "challenge", "from": "D"})
	if _given.has("say"):
		link.handle({"type": "came", "player": {"id": "F", "name": "Fanny", "hero": "morgrave", "x": 20, "y": 22}})
		screen.say("Quelqu'un pour un duel ?")
		link.handle({"type": "said", "id": "B", "text": "Moi ! Je t'attends au centre, prépare-toi."})
		link.handle({"type": "said", "id": "E", "text": "gg pour tout à l'heure"})
	await create_timer(float(_text("wait", "1.5"))).timeout


## The hero alone, from several sides in one picture.
func _figure() -> void:
	var views: Dictionary[String, Vector3] = {"front": Vector3(0.9, 1.5, 4.6), "back": Vector3(-1.2, 1.6, -4.5), "side": Vector3(4.6, 1.5, 0.5), "bust": Vector3(0.6, 1.7, 2.5)}
	var row: HBoxContainer = HBoxContainer.new()
	row.size = Vector2(1280, 720)
	row.add_theme_constant_override("separation", 0)
	root.add_child(row)
	var panels: Array[PackedStringArray] = []
	if _given.has("heroes"):
		for one: String in _text("heroes", "").split(","):
			panels.append(PackedStringArray([one, "front"]))
	else:
		for one: String in _text("views", "front,bust,back").split(","):
			panels.append(PackedStringArray([_text("hero", "pyra"), one]))
	for panel: PackedStringArray in panels:
		var view: String = panel[1]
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
		var stage: bool = _given.has("stage")
		air.environment.background_color = Color("16191e") if stage else Color("3b5a5a")
		air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.environment.ambient_light_color = Color("6f9fb8")
		air.environment.ambient_light_energy = 0.55
		port.add_child(air)
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(24.0), 0.0)
		sun.light_color = Color("fff0d8")
		port.add_child(sun)
		if stage:
			sun.light_energy = 0.8
			var rim: DirectionalLight3D = DirectionalLight3D.new()
			rim.rotation = Vector3(deg_to_rad(-12.0), deg_to_rad(125.0), 0.0)
			rim.light_color = Color("9fd6ff")
			rim.light_energy = 1.6
			port.add_child(rim)
			var stone: MeshInstance3D = MeshInstance3D.new()
			var block: CylinderMesh = CylinderMesh.new()
			block.top_radius = 0.62
			block.bottom_radius = 0.7
			block.height = 0.3
			block.radial_segments = 8
			var rock: StandardMaterial3D = StandardMaterial3D.new()
			rock.albedo_color = Color("4a4c50")
			rock.roughness = 0.95
			block.material = rock
			stone.mesh = block
			stone.position.y = -0.15
			port.add_child(stone)
		var figure: HeroFigure = HeroFigure.create(StringName(panel[0]))
		port.add_child(figure)
		if _given.has("clip"):
			figure.play(StringName(_given["clip"]))
		var camera: Camera3D = Camera3D.new()
		camera.fov = 28.0
		port.add_child(camera)
		camera.look_at_from_position(views[view] * (1.75 if _given.has("heroes") else 1.0), Vector3(0, 1.45 if view == "bust" else 1.0, 0))
	await create_timer(float(_text("wait", "1.0"))).timeout


func _match(data: GameData) -> void:
	var options: MatchOptions = MatchOptions.new()
	options.class_ids = [StringName(_text("hero", "pyra")), StringName(_text("foe", "kael"))]
	options.map_id = StringName(_text("map", "graybox_01"))
	options.local_player = 0
	options.names = ["Alice", _text("foe_name", "")]
	options.use_timer = false
	options.save_replay = false
	options.view = MatchOptions.View[_text("view", "world").to_upper()]
	if _given.has("lesson"):
		options = Lessons.options(int(_given["lesson"]), "Alice")
	GameSettings.column_wide = _given.has("wide")
	GameSettings.tactical = _given.has("tactical")
	var screen: MatchScreen = MatchScreen.new()
	screen.size = Vector2(1280, 720)
	root.add_child(screen)
	screen.start(options, data, int(_text("seed", "5")))
	# Without these, the picture shows the choice of the start tile.
	if _given.has("from") or _given.has("spell") or _given.has("fx") or _given.has("walk") or _given.has("hover") or _given.has("look") or _given.has("kept") or _given.has("shards") or _given.has("victory") or _given.has("chat"):
		_place(screen)
	await create_timer(0.8).timeout
	if _given.has("chat"):
		var chat: MatchChat = MatchChat.attach(screen, MatchLink.new())
		chat.hear(0, "Bien joué pour la comète !")
		chat.hear(1, "Profite, au prochain tour je te pousse dans le vide.")
	if _given.has("result"):
		_result(screen, data)
		await create_timer(0.6).timeout
	elif _given.has("spell"):
		var at: Vector2i = _tile("at", screen.controller.state.units[1].pos)
		screen.select(StringName(_given["spell"]))
		screen.board.hovered = at
		screen._refresh_highlights()
		await create_timer(0.3).timeout
		if _given.has("cast"):
			screen.click_tile(at)
			# A spell on oneself asks for a second click to confirm.
			if screen.selected != &"":
				screen.click_tile(at)
			await create_timer(float(_text("cast", "0.6"))).timeout
	elif _given.has("kept"):
		screen.controller.submit(Command.end_turn(1))
		await create_timer(float(_text("wait", "0.6"))).timeout
	elif _given.has("victory"):
		screen.hud.hide()
		screen.board.begin_victory(0, 0.6)
		await create_timer(float(_text("wait", "1.5"))).timeout
	elif _given.has("look"):
		screen.hud._hover_ability(StringName(_given["look"]))
		await create_timer(float(_text("wait", "0.4"))).timeout
	elif _given.has("hover"):
		screen.board._set_hovered(_tile("hover", Vector2i(5, 3)))
		await create_timer(float(_text("wait", "0.4"))).timeout
	elif _given.has("walk"):
		screen.click_tile(_tile("walk", Vector2i(5, 3)))
		await create_timer(float(_text("wait", "0.4"))).timeout
	elif _given.has("fx"):
		_effect(screen.board, String(_given["fx"]))
		await create_timer(float(_text("wait", "0.15"))).timeout
	else:
		await create_timer(float(_text("wait", "0.7"))).timeout


## An effect on the enemy, as if pushed away from the hero.
func _effect(board: BoardDisplay, kind: String) -> void:
	var way: Vector2i = Vector2i((board.shown.units[1].pos - board.shown.units[0].pos).sign())
	match kind:
		"critical":
			board.show_hit(1, 0.35, board.shown.units[0].pos, 1.2)
			board.show_critical(1, 0.56)
			board.float_text(1, tr("UI_CRITICAL") % 64, Palette.CRITICAL, 1.44, 30, true)
		"collision": board.show_collision(1, way, 0.35)
		"brink": board.show_brink(1, way, 0.9)
		"shard": board.show_shard_taken(1, &"power", 0.35)
		"cracks":
			var world: BoardWorld = board as BoardWorld
			world.fx.cracks(WorldMap.place(Vector2(board.shown.units[1].pos), board.shown.board.map.size), SpellFx.STONE, 2.7, 2.4, SpellFx.GOLD)
		"stacks":
			board.shown.units[1].sigil_stacks = 3
			board.float_text(1, tr("UI_STACK_GAINED"), Palette.SIGIL, 0.9, 20, true)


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
	if _given.has("shards"):
		var types: Array[String] = ["power", "haste", "energy", "ward", "mend"]
		for i: int in types.size():
			state.board.shards[Vector2i(4 + i * 2, 3 + i % 2 * 6)] = {"type": types[i], "greater": i == 4}
		state.board.beam = {"pos": Vector2i(10, 7), "type": "power"}
	if _given.has("buffs"):
		state.units[1].power = 30
		state.units[1].haste = 1
		state.units[1].energy = 1
		state.units[1].chill = 2
	if _given.has("smoke"):
		state.board.smoke[_tile("smoke", Vector2i(7, 6))] = {"owner": 1, "timer": 2, "reduction": 0}
	if _given.has("kept"):
		state.active_player = 1
		state.units[0].saved_ap = int(_given["kept"])
		state.round_turn = int(_text("round_turn", "2"))
	for id: StringName in state.units[0].cooldowns:
		state.units[0].cooldowns[id] = 0
	screen.board.show_state(state)
	screen._turn_owner = 0
	screen._refresh()
	if _given.has("zoom"):
		(screen.board as BoardWorld).zoom_camera(int(_given["zoom"]))


## The last screen of a lost match, with made-up numbers.
func _result(screen: MatchScreen, data: GameData) -> void:
	var state: MatchState = screen.controller.state
	state.winner = 1
	state.score = [1, 2]
	state.units[1].hp = 14
	var stats: MatchStats = MatchStats.new()
	for turn: int in 6:
		stats.read(GameEvent.new(&"TurnStarted", {"player": 0, "round_turn": turn + 1}))
		for hit: Array in [[&"fireball", 62], [&"basic", 31], [&"comet", 48 if turn % 2 == 0 else 0], [&"explosion", 20 if turn == 3 else 0]]:
			if hit[1] > 0:
				stats.read(GameEvent.new(&"DamageDealt", {"player": 1, "amount": hit[1] + turn, "critical": turn == 2, "source": hit[0]}))
		stats.read(GameEvent.new(&"TurnStarted", {"player": 1, "round_turn": turn + 1}))
		stats.read(GameEvent.new(&"DamageDealt", {"player": 0, "amount": 90, "critical": false, "source": &"strike"}))
	stats.read(GameEvent.new(&"ShardCollected", {"player": 0}))
	screen.result.show_winner(state, stats, 0, data, {"matches": 7, "dealt": 640.0, "best_turn": 118.0, "shards": 1.0})


func _text(key: String, other: String) -> String:
	return _given.get(key, other)


func _tile(key: String, other: Vector2i) -> Vector2i:
	return Vector2i(int(_given[key].get_slice(",", 0)), int(_given[key].get_slice(",", 1))) if _given.has(key) else other
