extends SceneTree
## Hitches: two bots play a match on each map, then it is shown at real speed in the 3D view.
## Counts the frames longer than 33 ms (one missed frame at 60 fps) and the longest one: a shader compiled
## the first time a spell is seen shows here, not in tools/fps.sh. Run with tools/hitch.sh.
## Arguments: [seconds=40] [commands=80] [map=<id>] [times=1]: times=2 plays each match twice, the second
## time with the shaders already made, to tell shaders from the rest.

const LATE: float = 1.0 / 30.0

var _args: Dictionary = {"seconds": "40", "commands": "80", "map": "", "times": "1"}


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			_args[parts[0]] = parts[1]
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameSettings.path = "user://tools.cfg"
	Strings.install()
	var data: GameData = GameData.load_all()
	var lines: PackedStringArray = []
	var ids: Array[StringName] = []
	for id: StringName in data.maps:
		if _args["map"] == "" or String(id) == _args["map"]:
			for i: int in int(_args["times"]):
				ids.append(id)
	for id: StringName in ids:
		var options: MatchOptions = MatchOptions.new()
		options.class_ids.assign(Array(String(_args.get("heroes", "pyra,kael")).split(",")).map(func(id: String) -> StringName: return StringName(id)))
		options.map_id = id
		options.use_timer = false
		options.save_replay = false
		# Seen by player 0, as in a match against the computer: the left column keeps its hero.
		options.local_player = 0
		options.replay = _bot_match(data, id, options.class_ids, int(_args["commands"]))
		var screen: MatchScreen = MatchScreen.new()
		screen.size = Vector2(1280, 720)
		root.add_child(screen)
		screen.start(options, data, 5)
		lines.append("%s %s" % [id, await _watch(screen, float(_args["seconds"]))])
		screen.queue_free()
		await process_frame
	print("HITCH ", ", ".join(lines))
	quit()


## Two bots play from the start: the commands of the match, enough of them for each hero to cast its spells.
func _bot_match(data: GameData, map: StringName, classes: Array[StringName], count: int) -> Replay:
	var engine: GameEngine = GameEngine.new(data)
	var replay: Replay = Replay.create(map, data.rules.rules_version, 7, classes.duplicate())
	var state: MatchState = replay.start(engine)
	var bot: GreedyBot = GreedyBot.new(engine, 11)
	while state.phase != MatchState.Phase.MATCH_END and replay.commands.size() < count:
		var cmd: Command = bot.choose(state)
		replay.commands.append(cmd)
		engine.apply(state, cmd)
	return replay


## Frames over 33 ms, the longest, and the frames per second, while the match plays. Then the 3D picture alone:
## its longest time on the graphics chip and its frames over 16 ms there, to tell the chip from the rest.
func _watch(screen: Node, seconds: float) -> String:
	await create_timer(0.5).timeout
	var views: Array[RID] = []
	for view: Node in screen.find_children("*", "SubViewport", true, false):
		views.append((view as Viewport).get_viewport_rid())
		RenderingServer.viewport_set_measure_render_time(views.back(), true)
	var gpu_longest: float = 0.0
	var gpu_late: int = 0
	var late: int = 0
	var longest: float = 0.0
	var frames: int = 0
	var start: int = Time.get_ticks_usec()
	var last: int = start
	while Time.get_ticks_usec() - start < seconds * 1.0e6:
		await process_frame
		var now: int = Time.get_ticks_usec()
		var frame: float = (now - last) / 1.0e6
		last = now
		frames += 1
		longest = maxf(longest, frame)
		if frame > LATE:
			late += 1
		var gpu: float = 0.0
		for view: RID in views:
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
		gpu_longest = maxf(gpu_longest, gpu)
		if gpu > 16.0:
			gpu_late += 1
	return "late %d, longest %d ms, %d fps, 3D on the chip: longest %.1f ms, %d over 16" % [
		late, roundi(longest * 1000.0), roundi(frames / seconds), gpu_longest, gpu_late]
