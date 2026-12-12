extends SceneTree
## One side of a match through the real relay, played by a bot. Run with tools/online.sh.
## Arguments: host or join, the file where the host leaves the code, the hero.

const TOO_LONG: int = 400000

var _screen: MatchScreen


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	GameSettings.path = "user://tools_%s.cfg" % args[0]
	Strings.install()
	var data: GameData = GameData.load_all()
	var link: MatchLink = MatchLink.new()
	root.add_child(link)
	link.setup(data, StringName(args[2]), "Bot %s" % args[0])
	link.use_timer = false
	link.started.connect(_start.bind(data))
	link.closed.connect(func(reason: String) -> void: print("CLOSED ", reason))
	if args[0] == "host":
		link.code_received.connect(func(code: String) -> void: FileAccess.open(args[1], FileAccess.WRITE).store_string(code))
		link.host_online()
	else:
		while not FileAccess.file_exists(args[1]) or FileAccess.get_file_as_string(args[1]).is_empty():
			await create_timer(0.3).timeout
		link.join_online(FileAccess.get_file_as_string(args[1]))
	var begin: int = Time.get_ticks_msec()
	while _screen == null and Time.get_ticks_msec() - begin < 30000:
		await process_frame
	if _screen == null:
		print("NO MATCH")
		quit(1)
		return
	var me: int = _screen.options.local_player
	var bot: GreedyBot = GreedyBot.new(_screen.controller.engine, 9 + me)
	var state: MatchState = _screen.controller.state
	while state.phase != MatchState.Phase.MATCH_END and Time.get_ticks_msec() - begin < TOO_LONG:
		await process_frame
		if not _screen.is_playable():
			continue
		match state.phase:
			MatchState.Phase.SPAWN_PICK: _screen.end_turn()
			MatchState.Phase.BOON_PICK when state.active_player == me: _screen.pick_boon(state.offers[me][0])
			MatchState.Phase.TURN when state.active_player == me: _screen._submit(bot.choose(state))
	print("%s: finished %s, %d commands, state %d" % [args[0], state.phase == MatchState.Phase.MATCH_END,
		_screen.controller.replay.commands.size(), state.state_hash()])
	await create_timer(4.0).timeout
	quit()


func _start(options: MatchOptions, match_seed: int, data: GameData) -> void:
	options.save_replay = false
	_screen = MatchScreen.new()
	_screen.size = Vector2(1280, 720)
	root.add_child(_screen)
	_screen.start(options, data, match_seed)
