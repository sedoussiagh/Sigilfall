extends GutTest
## Plays through the real screen, with clicks on the board and buttons.

var screen: MatchScreen


func _open(options: MatchOptions) -> void:
	Strings.install()
	screen = MatchScreen.new()
	screen.size = Vector2(1280, 720)
	add_child_autofree(screen)
	screen.start(options, Fixture.data(), 5)
	screen.player.time_scale = 0.0


func _options() -> MatchOptions:
	var options: MatchOptions = MatchOptions.new()
	options.use_timer = false
	options.pass_screen = false
	options.save_replay = false
	return options


func _click(tile: Vector2i) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = screen.board.center_of(tile)
	event.pressed = true
	screen.board._gui_input(event)


func _pick_spawns() -> void:
	for i: int in 2:
		var state: MatchState = screen.controller.state
		_click(screen.controller.engine.legal_spawns(state, state.active_player)[0])


func test_full_match_with_clicks_then_replay() -> void:
	_open(_options())
	var bot: RandomBot = RandomBot.new(screen.controller.engine, 3)
	var recorded: Replay = screen.controller.replay
	while screen.controller.state.phase != MatchState.Phase.MATCH_END:
		var before: int = recorded.commands.size()
		var cmd: Command = bot.choose(screen.controller.state)
		match cmd.type:
			Command.PICK_SPAWN: _click(cmd.target)
			Command.MOVE: _click(cmd.path.back())
			Command.END_TURN: screen.hud.end_button.pressed.emit()
			Command.ABILITY:
				screen.hud.ability_buttons[cmd.ability_id].pressed.emit()
				_click(cmd.target)
		if recorded.commands.size() != before + 1:
			fail_test("Not played: %s" % cmd.to_dict())
			return
	assert_true(screen.result.visible)
	var final_hash: int = screen.controller.state.state_hash()
	assert_eq(screen.board.shown.state_hash(), final_hash)
	var options: MatchOptions = _options()
	options.replay = recorded
	options.fast = true
	_open(options)
	await wait_until(func() -> bool: return screen.result.visible, 20.0)
	assert_eq(screen.controller.state.state_hash(), final_hash)


func test_undo_restores_the_position() -> void:
	_open(_options())
	_pick_spawns()
	var before: int = screen.controller.state.state_hash()
	var start: Vector2i = screen.controller.state.active_unit().pos
	_click(screen.controller.engine.legal_moves(screen.controller.state, screen.controller.state.active_player).keys()[0])
	assert_ne(screen.controller.state.active_unit().pos, start)
	screen.undo()
	assert_eq(screen.controller.state.state_hash(), before)
	assert_false(screen.controller.can_undo())


func test_timeout_ends_the_turn() -> void:
	var options: MatchOptions = _options()
	options.use_timer = true
	_open(options)
	screen.set_process(false)
	_pick_spawns()
	var active: int = screen.controller.state.active_player
	screen._process(29.0)
	screen._process(60.0)
	assert_eq(screen.controller.state.active_player, active, "1 s of turn and 59 s of reserve used")
	screen._process(1.5)
	assert_eq(screen.controller.state.active_player, 1 - active)
	assert_eq(screen.clock.turn_left, 30.0)


func test_pass_screen_blocks_until_clicked() -> void:
	var options: MatchOptions = _options()
	options.pass_screen = true
	_open(options)
	_pick_spawns()
	assert_false(screen.is_playable())
	screen.overlay.pressed.emit()
	assert_true(screen.is_playable())


func test_every_text_has_both_languages() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Strings.PATH))
	for key: String in table:
		assert_true(table[key].has("en") and table[key].has("fr"), key)
	for id: StringName in [&"pyra", &"kael"]:
		for ability: AbilityDef in Fixture.data().classes[id].abilities:
			assert_true(table.has("ABILITY_%s_%s" % [id, ability.id]), ability.id)


func test_debug_panel_loads_a_situation() -> void:
	_open(_options())
	_pick_spawns()
	screen.toggle_debug()
	screen._load_scenario("res://tests/scenarios/shield_bash_into_chasm.json")
	assert_eq(screen.controller.state.units[0].hp, 11)
	assert_eq(screen.board.shown.state_hash(), screen.controller.state.state_hash())
	screen.end_turn()
	assert_eq(screen.controller.state.active_player, 0)
	screen.toggle_debug()
	assert_false(screen.debug.visible)


func test_changing_view_keeps_the_match() -> void:
	_open(_options())
	_pick_spawns()
	var before: int = screen.board.shown.state_hash()
	for view: MatchOptions.View in [MatchOptions.View.ISOMETRIC, MatchOptions.View.TOP, MatchOptions.View.WORLD]:
		screen.set_view(view)
		assert_eq(screen.board.shown.state_hash(), before)
		var moves: Dictionary = screen.controller.engine.legal_moves(screen.controller.state, screen.controller.state.active_player)
		assert_eq(screen.board.tile_at(screen.board.center_of(moves.keys()[0])), moves.keys()[0])
	assert_true(screen.board is BoardWorld)
