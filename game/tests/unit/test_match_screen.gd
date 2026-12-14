extends GutTest
## Plays through the real screen, with clicks on the board and buttons.

const RECORDS: String = "user://test_records.cfg"

var screen: MatchScreen
var _records: String = HeroRecords.path


func before_all() -> void:
	HeroRecords.path = RECORDS


func after_all() -> void:
	DirAccess.remove_absolute(RECORDS)
	HeroRecords.path = _records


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
		screen.hud.end_button.pressed.emit()


func test_full_match_with_clicks_then_replay() -> void:
	await _play_with_clicks(_options())


func test_full_match_with_warden_and_shade() -> void:
	var options: MatchOptions = _options()
	options.class_ids = [&"warden", &"shade"]
	options.map_id = &"frozen_pass"
	await _play_with_clicks(options)


func test_full_match_with_the_second_styles() -> void:
	var options: MatchOptions = _options()
	options.class_ids = [&"shade:illusionist", &"pyra:explosive"]
	await _play_with_clicks(options)


func test_full_match_with_the_other_second_styles() -> void:
	var options: MatchOptions = _options()
	options.class_ids = [&"kael:breaker", &"warden:frost"]
	options.map_id = &"frozen_pass"
	await _play_with_clicks(options)


func test_only_the_owner_sees_a_trap() -> void:
	for viewer: int in 2:
		var options: MatchOptions = _options()
		options.class_ids = [&"shade:illusionist", &"kael"]
		options.local_player = viewer
		_open(options)
		var state: MatchState = screen.controller.state
		state.board.traps.append({"pos": Vector2i(8, 6), "owner": 0, "damage": 40, "move_loss": 2})
		screen.board.show_state(state)
		assert_eq((screen.board as BoardWorld).objects.traps_shown(), 1 - viewer)


func test_full_match_in_the_ruins() -> void:
	var options: MatchOptions = _options()
	options.class_ids = [&"shade", &"warden"]
	options.map_id = &"ashen_ruins"
	options.view = MatchOptions.View.ISOMETRIC
	await _play_with_clicks(options)


func _play_with_clicks(played: MatchOptions) -> void:
	_open(played)
	var bot: RandomBot = RandomBot.new(screen.controller.engine, 3)
	var recorded: Replay = screen.controller.replay
	while screen.controller.state.phase != MatchState.Phase.MATCH_END:
		var before: int = recorded.commands.size()
		var cmd: Command = bot.choose(screen.controller.state)
		match cmd.type:
			Command.PICK_SPAWN:
				_click(cmd.target)
				screen.hud.end_button.pressed.emit()
			Command.PICK_BOON:
				assert_true(screen.boon_panel.visible)
				var index: int = screen.controller.state.offers[cmd.player].find(cmd.boon_id)
				screen.boon_panel.cards[index].pressed.emit()
			Command.MOVE: _click(cmd.path.back())
			Command.END_TURN: screen.hud.end_button.pressed.emit()
			Command.ABILITY:
				screen.hud.ability_buttons[cmd.ability_id].pressed.emit()
				_click(cmd.target)
				if cmd.second != BoardDisplay.NO_TILE:
					_click(cmd.second)
		if recorded.commands.size() != before + 1:
			fail_test("Not played: %s" % cmd.to_dict())
			return
	assert_true(screen.result.visible)
	var final_hash: int = screen.controller.state.state_hash()
	assert_eq(screen.board.shown.state_hash(), final_hash)
	var options: MatchOptions = _options()
	options.replay = recorded
	_open(options)
	await wait_until(func() -> bool: return screen.result.visible, 20.0)
	assert_eq(screen.controller.state.state_hash(), final_hash)
	assert_eq(screen.controller.state.board.map.id, played.map_id)


func test_the_entrance_ends_with_any_key_and_comes_once() -> void:
	var options: MatchOptions = _options()
	options.view = MatchOptions.View.WORLD
	options.entrance = true
	_open(options)
	assert_true(screen.is_entering())
	assert_false(screen.is_playable())
	assert_false(options.entrance)
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	screen._input(key)
	assert_false(screen.is_entering())
	assert_true(screen.hud.visible and screen.is_playable())


func test_the_last_screen_counts_what_happened() -> void:
	var stats: MatchStats = MatchStats.new()
	for event: GameEvent in [
			GameEvent.new(&"TurnStarted", {"player": 0, "round_turn": 1}),
			GameEvent.new(&"DamageDealt", {"player": 1, "amount": 30, "critical": true, "source": &"basic"}),
			GameEvent.new(&"DamageDealt", {"player": 1, "amount": 40, "critical": false, "source": &"explosion"}),
			GameEvent.new(&"DamageDealt", {"player": 0, "amount": 40, "critical": false, "source": &"explosion"}),
			GameEvent.new(&"ShardCollected", {"player": 0})]:
		stats.read(event)
	assert_eq(stats.players[0], {"taken": 40, "best": 40, "criticals": 1, "shards": 1, "scenery": 40})
	assert_eq(stats.players[1], {"taken": 70, "best": 0, "criticals": 0, "shards": 0, "scenery": 0})
	assert_eq(stats.spells[0], {&"basic": 30, &"explosion": 40})
	assert_eq(stats.dealt, [70, 0])
	assert_eq(stats.best_turn, [70, 0])


func test_the_best_turn_is_one_turn_not_the_match() -> void:
	var stats: MatchStats = MatchStats.new()
	for turn: int in 2:
		stats.read(GameEvent.new(&"TurnStarted", {"player": 0, "round_turn": turn + 1}))
		stats.read(GameEvent.new(&"DamageDealt", {"player": 1, "amount": 50 + turn, "critical": false, "source": &"basic"}))
		stats.read(GameEvent.new(&"TurnStarted", {"player": 1, "round_turn": turn + 1}))
	assert_eq(stats.best_turn[0], 51)
	assert_eq(stats.dealt[0], 101)


func test_averages_come_from_the_earlier_matches() -> void:
	DirAccess.remove_absolute(RECORDS)
	assert_eq(HeroRecords.averages(&"pyra"), {})
	HeroRecords.add(&"pyra", {"dealt": 300, "best_turn": 100, "shards": 1})
	HeroRecords.add(&"pyra", {"dealt": 500, "best_turn": 140, "shards": 2})
	assert_eq(HeroRecords.averages(&"pyra"), {"matches": 2, "dealt": 400.0, "best_turn": 120.0, "shards": 1.5})
	assert_eq(HeroRecords.averages(&"kael"), {})


func test_the_last_screen_says_how_close_it_was() -> void:
	Strings.install()
	var locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var state: MatchState = MatchState.new()
	for player: int in 2:
		var unit: UnitState = UnitState.new()
		unit.hp = 14 if player == 1 else 0
		state.units.append(unit)
	state.winner = 1
	EventText.names = ["Ana", "Bo"]
	assert_eq(ResultPanel.gap_text(state, 0), "You were 14 HP short")
	assert_eq(ResultPanel.gap_text(state, 1), "You had 14 HP left")
	assert_eq(ResultPanel.gap_text(state, -1), "Bo ends with 14 HP")
	TranslationServer.set_locale(locale)


func test_the_rematch_can_change_hero_and_style() -> void:
	var options: MatchOptions = _options()
	_open(options)
	var picker: OptionButton = screen.result.pickers[1]
	assert_not_null(picker)
	assert_eq(screen.result.hero_for(1), &"kael")
	for index: int in picker.item_count:
		if picker.get_item_metadata(index) == "pyra:explosive":
			picker.select(index)
	watch_signals(screen)
	screen.result.rematch_pressed.emit()
	assert_signal_emitted(screen, "rematch_requested")
	assert_eq(options.class_ids, [&"pyra", &"pyra:explosive"] as Array[StringName])


## What the events show must be what the rules did, before the board takes the final state.
func test_events_show_what_happened() -> void:
	for classes: Array in [[&"warden", &"pyra"], [&"shade", &"kael"], [&"shade", &"warden"]]:
		var options: MatchOptions = _options()
		options.class_ids.assign(classes)
		_open(options)
		var engine: GameEngine = screen.controller.engine
		var state: MatchState = screen.controller.state
		var bot: RandomBot = RandomBot.new(engine, 8)
		for i: int in 250:
			var before: int = state.round_index
			var events: Array[GameEvent] = engine.apply(state, bot.choose(state))
			for event: GameEvent in events:
				await screen.player._show(event)
			if state.phase == MatchState.Phase.MATCH_END:
				break
			if state.round_index == before and _seen(screen.board.shown) != _seen(state):
				fail_test("%s\n%s\n%s" % [Fixture.types(events), _seen(screen.board.shown), _seen(state)])
				return
			screen.board.show_state(state)
		pass_test("%s" % [classes])


func _seen(state: MatchState) -> Array:
	var walls: Dictionary = {}
	for tile: Vector2i in BoardState.sorted(state.board.walls):
		walls[tile] = state.board.walls[tile]["hp"]
	var seen: Array = [walls, BoardState.sorted(state.board.smoke), BoardState.sorted(state.board.fire)]
	for unit: UnitState in state.units:
		seen.append([unit.pos, unit.hp, unit.shield, unit.chill, unit.shadow, unit.sigil_stacks])
	return seen


func _press(ability: StringName) -> void:
	screen.hud.ability_buttons[ability].pressed.emit()


func test_a_wall_takes_two_clicks() -> void:
	var options: MatchOptions = _options()
	options.class_ids = [&"warden", &"warden"]
	_open(options)
	_pick_spawns()
	var state: MatchState = screen.controller.state
	var engine: GameEngine = screen.controller.engine
	var first: Vector2i = engine.legal_targets(state, state.active_player, &"frozen_wall")[0]
	_press(&"frozen_wall")
	_click(first)
	assert_eq(screen.first_tile, first)
	assert_eq(state.board.walls.size(), 0)
	screen.cancel()
	assert_eq([screen.first_tile, screen.selected], [BoardDisplay.NO_TILE, &"frozen_wall"], "one step back")
	_click(first)
	var second: Vector2i = screen.board.highlights.targets[0]
	_click(second)
	assert_eq(state.board.walls.keys().size(), 2)
	assert_true(state.board.walls.has(first) and state.board.walls.has(second))


func test_a_click_on_the_head_of_the_enemy_casts_the_spell_on_it() -> void:
	_open(_options())
	_pick_spawns()
	var state: MatchState = screen.controller.state
	var engine: GameEngine = screen.controller.engine
	var me: UnitState = state.active_unit()
	var enemy: UnitState = state.units[1 - state.active_player]
	assert_true(screen.board is BoardWorld)
	var world: BoardWorld = screen.board as BoardWorld
	var used: StringName = &""
	for tile: Vector2i in state.board.map.all_tiles():
		if used != &"" or not state.is_free(tile):
			continue
		me.pos = tile
		for ability: StringName in screen.hud.ability_buttons:
			if used == &"" and engine.legal_targets(state, me.player, ability).has(enemy.pos):
				used = ability
	assert_ne(used, &"", "a spell that reaches the enemy")
	screen._refresh_highlights()
	world.show_state(state)
	_press(used)
	var head: Vector2 = world._pixel(world._spot(Vector2(enemy.pos)) + Vector3.UP * 1.25)
	assert_eq(world.tile_at(head), enemy.pos, "the head picks the enemy")
	var hp: int = enemy.hp
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = head
	event.pressed = true
	world._gui_input(event)
	assert_lt(screen.controller.state.units[enemy.player].hp, hp, "the spell hit it")


func test_the_end_button_calls_once_nothing_is_left_to_play() -> void:
	_open(_options())
	assert_true(screen.hud.nudge.is_waiting(), "choosing the start tile: Ready")
	_pick_spawns()
	var state: MatchState = screen.controller.state
	assert_false(screen.hud.nudge.is_waiting(), "a fresh turn")
	assert_true(screen.hud.end_button.text.begins_with(tr("UI_END_TURN")), "no shortcut in the text")
	assert_string_contains(screen.hud.end_button.text, "6", "AP left")
	assert_ne(screen.hud.end_button.tooltip_text, "", "the shortcut on hover")
	for shown: MatchState in [state, screen.board.shown]:
		shown.ap = 0
		shown.move_left = 0
	screen._refresh()
	assert_true(screen.hud.nudge.is_waiting(), "no AP, no MP")


func test_a_spell_button_under_the_mouse_shows_its_range() -> void:
	_open(_options())
	_pick_spawns()
	var id: StringName = screen.controller.engine.class_of(screen.controller.state.active_unit()).abilities[0].id
	screen.hud._hover_ability(id)
	assert_false(screen.board.highlights.in_range.is_empty(), "range shown without choosing the spell")
	assert_eq(screen.selected, &"", "nothing chosen")
	screen.hud._hover_ability(&"")
	assert_true(screen.board.highlights.in_range.is_empty(), "gone when the mouse leaves")


func test_a_lesson_moves_on_goal_by_goal() -> void:
	_open(Lessons.options(0, "Alice"))
	assert_not_null(screen.coach)
	assert_eq(screen.coach.goal(), "ready")
	_click(screen.controller.engine.legal_spawns(screen.controller.state, 0)[0])
	screen.hud.end_button.pressed.emit()
	# The dummy takes its tile on its own.
	for i: int in 30:
		if screen.coach.goal() != "ready":
			break
		await wait_frames(2)
	assert_eq(screen.coach.goal(), "move")


func test_every_lesson_has_its_texts() -> void:
	Strings.install()
	for lesson: Dictionary in Lessons.all():
		assert_ne(tr("LESSON_" + lesson["id"]), "LESSON_" + lesson["id"])
		for i: int in lesson["goals"].size():
			var key: String = "LESSON_%s_%d" % [lesson["id"], i + 1]
			assert_ne(tr(key), key)


func test_the_mouse_over_the_enemy_shows_where_it_can_walk() -> void:
	_open(_options())
	_pick_spawns()
	var state: MatchState = screen.controller.state
	var enemy: UnitState = state.units[1 - state.active_player]
	assert_gt(screen.board.highlights.reachable.size(), 0)
	assert_eq(screen.board.highlights.enemy_moves.size(), 0)
	screen.board._set_hovered(enemy.pos)
	var steps: int = screen.controller.engine.move_next_turn(enemy)
	var shown: Array[Vector2i] = screen.board.highlights.enemy_moves
	assert_gt(shown.size(), 0)
	assert_does_not_have(shown, enemy.pos)
	assert_true(shown.all(func(tile: Vector2i) -> bool: return MapDef.distance(tile, enemy.pos) <= steps))
	assert_eq(screen.board.highlights.reachable.size(), 0, "one range at a time")
	enemy.root = 1
	screen._refresh_highlights()
	assert_eq(screen.board.highlights.enemy_moves.size(), 0, "it can't walk")
	screen.board._set_hovered(BoardDisplay.NO_TILE)
	assert_gt(screen.board.highlights.reachable.size(), 0)


func test_timeout_ends_the_turn() -> void:
	var options: MatchOptions = _options()
	options.use_timer = true
	_open(options)
	screen.set_process(false)
	_pick_spawns()
	var active: int = screen.controller.state.active_player
	screen._process(44.0)
	screen._process(60.0)
	assert_eq(screen.controller.state.active_player, active, "1 s of turn and 59 s of reserve used")
	screen._process(1.5)
	assert_eq(screen.controller.state.active_player, 1 - active)
	assert_eq(screen.clock.turn_left, 45.0)


func test_the_turn_announcement_goes_away_alone() -> void:
	_open(_options())
	_pick_spawns()
	assert_true(screen.announcement.visible)
	assert_true(screen.is_playable(), "no click needed")
	await wait_seconds(1.5)
	assert_false(screen.announcement.visible)


func test_every_text_has_both_languages() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Strings.PATH))
	for key: String in table:
		assert_true(table[key].has("en") and table[key].has("fr"), key)
	for hero: ClassDef in Fixture.data().heroes.values():
		var id: StringName = hero.id
		for ability: AbilityDef in hero.abilities:
			for kind: String in ["ABILITY", "DETAIL"]:
				assert_true(table.has("%s_%s_%s" % [kind, id, ability.id]), ability.id)


func test_debug_panel_loads_a_situation() -> void:
	_open(_options())
	_pick_spawns()
	screen.toggle_debug()
	screen._load_scenario("res://tests/scenarios/shield_bash_into_chasm.json")
	assert_eq(screen.controller.state.units[0].hp, 155)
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


func test_the_computer_plays_its_own_turns_only() -> void:
	var options: MatchOptions = _options()
	options.opponent = MatchOptions.Opponent.COMPUTER
	options.local_player = 0
	options.names = ["Alice", "Robot"]
	_open(options)
	var state: MatchState = screen.controller.state
	assert_true(screen.is_playable(), "no need to wait for the computer")
	var mine: Vector2i = screen.controller.engine.legal_spawns(state, 0).back()
	_click(mine)
	await wait_until(func() -> bool: return not screen.controller.engine.can_pick_spawn(state, 1), 5.0)
	assert_eq(screen.board.shown.units[0].pos, mine, "my choice stays when the computer is ready")
	assert_eq(screen.hud.column.hero, &"pyra", "my spells, even during the other turn")
	_click(screen.controller.engine.legal_spawns(state, 0)[0])
	screen.end_turn()
	await wait_until(func() -> bool: return state.phase == MatchState.Phase.TURN and state.active_player == 0, 20.0)
	assert_true(screen.is_playable())
	assert_eq(EventText.player_name(1), "Robot")
	screen.end_turn()
	assert_false(screen.is_playable())
	var played: int = screen.controller.replay.commands.size()
	await wait_until(func() -> bool: return state.active_player == 0, 20.0)
	assert_gt(screen.controller.replay.commands.size(), played)
	EventText.names = ["", ""]


func test_the_start_tile_can_change_until_ready() -> void:
	_open(_options())
	var state: MatchState = screen.controller.state
	var active: int = state.active_player
	var tiles: Array[Vector2i] = screen.controller.engine.legal_spawns(state, active)
	assert_true(screen.board.shown.units[active].pos in tiles, "already on the board")
	_click(tiles[0])
	_click(tiles.back())
	_click(Vector2i(8, 6))
	assert_eq(screen.board.shown.units[active].pos, tiles.back())
	assert_eq(state.active_player, active, "nothing is final yet")
	screen.hud.end_button.pressed.emit()
	assert_eq(state.picks[active], tiles.back())
	assert_eq(state.active_player, 1 - active)
	var middle: Vector2i = state.units[1 - active].pos
	screen.end_turn()
	assert_eq(state.units[active].pos, tiles.back())
	assert_eq(state.units[1 - active].pos, middle, "ready at once keeps the default tile")
	assert_eq(state.phase, MatchState.Phase.TURN)


func test_the_first_bonus_is_taken_when_time_is_up() -> void:
	var options: MatchOptions = _options()
	options.use_timer = true
	_open(options)
	var state: MatchState = screen.controller.state
	screen.controller.engine._end_round(state, _killed(state))
	screen.board.show_state(state)
	screen._update_turn_owner(state)
	screen._refresh()
	assert_true(screen.boon_panel.visible)
	var first: StringName = state.offers[1][0]
	screen._process(15.0)
	assert_eq(state.boons[1].size(), 0)
	assert_true(screen.hud.end_button.disabled)
	screen._process(6.0)
	assert_eq(state.boons[1], [first])
	# The second player has the whole time again.
	screen._process(15.0)
	assert_eq(state.boons[0].size(), 0)
	screen._press_key(KEY_2)
	assert_eq(state.phase, MatchState.Phase.SPAWN_PICK)
	assert_false(screen.boon_panel.visible)


func _killed(state: MatchState) -> Array[GameEvent]:
	state.units[1].hp = 0
	return []
