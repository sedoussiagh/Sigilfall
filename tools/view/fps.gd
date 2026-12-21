extends SceneTree
## Frames per second without the limit of the screen: the three maps, then the launch screen. Run with tools/fps.sh.
## Also the time the graphics chip spends on the 3D pictures, in ms: it moves much less with the heat than the frames per second.

const FRAMES: int = 150

## Mean time of the graphics chip on the 3D pictures during the last measure, in ms.
var _gpu: float = 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameSettings.path = "user://tools.cfg"
	Strings.install()
	var data: GameData = GameData.load_all()
	var line: PackedStringArray = []
	var gpu: PackedStringArray = []
	for id: StringName in data.maps:
		var options: MatchOptions = MatchOptions.new()
		options.class_ids = [&"shade", &"pyra"]
		options.map_id = id
		options.use_timer = false
		options.save_replay = false
		var screen: MatchScreen = MatchScreen.new()
		screen.size = Vector2(1280, 720)
		root.add_child(screen)
		screen.start(options, data, 5)
		line.append("%s %d" % [id, await _measure()])
		gpu.append("%s %.2f" % [id, _gpu])
		screen.queue_free()
		await process_frame
	# The plaza with six heroes, from far, then close to one's own hero.
	var link: PlazaLink = PlazaLink.new()
	root.add_child(link)
	link.state = PlazaLink.State.ENTERING
	var me: PlazaPlayer = PlazaPlayer.create("", "Alice", &"pyra", Vector2i(10, 7))
	link._me = me
	var plaza: PlazaScreen = PlazaScreen.new()
	plaza.size = Vector2(1280, 720)
	root.add_child(plaza)
	plaza.setup(data, link, me)
	var others: Array = []
	for hero: String in ["kael", "shade", "warden", "nyra", "morgrave"]:
		others.append({"id": hero, "name": hero.capitalize(), "hero": hero, "x": 4 + others.size() * 3, "y": 5 + others.size() % 2 * 4})
	link.handle({"type": "welcome", "id": "ME", "players": others})
	line.append("plaza %d" % await _measure())
	gpu.append("plaza %.2f" % _gpu)
	plaza.world.zoom_in(true)
	line.append("plaza_near %d" % await _measure())
	gpu.append("plaza_near %.2f" % _gpu)
	plaza.queue_free()
	link.queue_free()
	await process_frame
	var launch: LaunchScreen = LaunchScreen.new()
	launch.size = Vector2(1280, 720)
	root.add_child(launch)
	launch.setup(data)
	line.append("launch %d" % await _measure())
	gpu.append("launch %.2f" % _gpu)
	print("FPS ", ", ".join(line))
	print("GPU ms ", ", ".join(gpu))
	quit()


func _measure() -> float:
	var views: Array[Node] = root.find_children("*", "SubViewport", true, false)
	for view: Node in views:
		RenderingServer.viewport_set_measure_render_time((view as Viewport).get_viewport_rid(), true)
	await create_timer(1.5).timeout
	var start: int = Time.get_ticks_usec()
	var total: float = 0.0
	for i: int in FRAMES:
		await process_frame
		for view: Node in views:
			if is_instance_valid(view):
				total += RenderingServer.viewport_get_measured_render_time_gpu((view as Viewport).get_viewport_rid())
	_gpu = total / FRAMES
	return FRAMES * 1.0e6 / (Time.get_ticks_usec() - start)
