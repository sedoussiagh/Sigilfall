extends SceneTree
## One of two games that meet on the plaza: "a" challenges the first player it sees, "b" accepts. Run by tools/plaza_online.sh.
## Prints "<side>: started <hero> vs <hero>" once the match begins on this side.

var _side: String
var _plaza: PlazaLink
var _link: MatchLink
var _data: GameData


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_side = args[0]
	_data = GameData.load_all()
	_plaza = PlazaLink.new()
	_plaza.relay_url = args[1]
	root.add_child(_plaza)
	var me: PlazaPlayer = PlazaPlayer.create("", "Alice" if _side == "a" else "Bobby", StringName(args[2]), Vector2i(25, 25))
	_plaza.closed.connect(func(reason: String) -> void: _end("CLOSED " + reason))
	_plaza.player_came.connect(func(player: PlazaPlayer) -> void: _challenge(player.id))
	_plaza.entered.connect(func(_id: String) -> void:
		for id: String in _plaza.players:
			_challenge(id))
	_plaza.challenged.connect(func(from: String) -> void:
		if _side == "b":
			_plaza.answer(from, true))
	_plaza.answered.connect(func(from: String, yes: bool) -> void:
		if yes:
			_make_link(me)
			_link.code_received.connect(func(code: String) -> void: _plaza.send_code(from, code))
			_link.relay_url = args[1]
			_link.host_online())
	_plaza.code_received.connect(func(_from: String, code: String) -> void:
		_make_link(me)
		_link.relay_url = args[1]
		_link.join_online(code))
	if not _plaza.enter(args[3], me):
		_end("NO RELAY")
	await create_timer(30.0).timeout
	_end("NO MATCH")


func _challenge(id: String) -> void:
	if _side == "a" and _link == null:
		_plaza.challenge(id)


func _make_link(me: PlazaPlayer) -> void:
	_link = MatchLink.new()
	_link.setup(_data, me.hero, me.name)
	_link.closed.connect(func(reason: String) -> void: _end("CLOSED " + reason))
	_link.started.connect(func(options: MatchOptions, _seed: int) -> void:
		_end("started %s vs %s" % [options.class_ids[options.local_player], options.class_ids[1 - options.local_player]]))
	root.add_child(_link)


func _end(text: String) -> void:
	print("%s: %s" % [_side, text])
	quit()
