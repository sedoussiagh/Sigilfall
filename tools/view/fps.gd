extends SceneTree
## Frames per second without the limit of the screen: the three maps, then the launch screen. Run with tools/fps.sh.

const FRAMES: int = 150


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameSettings.path = "user://tools.cfg"
	Strings.install()
	var data: GameData = GameData.load_all()
	var line: PackedStringArray = []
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
		screen.queue_free()
		await process_frame
	var launch: LaunchScreen = LaunchScreen.new()
	launch.size = Vector2(1280, 720)
	root.add_child(launch)
	launch.setup(data)
	line.append("launch %d" % await _measure())
	print("FPS ", ", ".join(line))
	quit()


func _measure() -> float:
	await create_timer(1.5).timeout
	var start: int = Time.get_ticks_usec()
	for i: int in FRAMES:
		await process_frame
	return FRAMES * 1.0e6 / (Time.get_ticks_usec() - start)
