class_name MatchScreen
extends Control
## One local match: turns clicks and keys into commands, and shows what they would do first.

signal menu_requested
signal rematch_requested
## Every event of the last command has been shown.
signal settled

const MAP_ID: StringName = &"graybox_01"
const END_TURN_HOLD: float = 0.3
const FAST_SCALE: float = 0.35
## "Your turn" message: seconds to appear, to stay, to go.
const ANNOUNCE: Array[float] = [0.12, 0.75, 0.3]

var options: MatchOptions
var controller: MatchController
var board: BoardDisplay
var hud: Hud
var player: EventPlayer
## Null when the timer is off.
var clock: TurnClock
var selected: StringName = &""
## "Your turn" message. Never blocks anything: the player can already act.
var announcement: Label
var result: VBoxContainer
## F3. Null until it is opened.
var debug: DebugPanel

var _result_label: Label
var _announce_tween: Tween
var _tab_held: float = -1.0
var _round_shown: int = 1
var _turn_owner: int = -1
## The match no longer starts from its seed, so it can't be saved as a replay.
var _from_scenario: bool = false


func start(match_options: MatchOptions, data: GameData, match_seed: int) -> void:
	options = match_options
	controller = MatchController.new()
	add_child(controller)
	if options.replay != null:
		controller.watch(data, options.replay)
	else:
		controller.start(data, MAP_ID, options.class_ids.duplicate(), match_seed)
		if options.use_timer:
			clock = TurnClock.new(data.rules)
	_build()
	controller.events_applied.connect(_on_events)
	_refresh()
	if options.replay != null:
		_run_replay(options.replay.commands)


## True when the player can act.
func is_playable() -> bool:
	return options.replay == null and not player.is_playing \
		and controller.state.phase != MatchState.Phase.MATCH_END


## Aims an ability, or stops aiming if it was already selected.
func select(ability_id: StringName) -> void:
	if is_playable():
		var state: MatchState = controller.state
		var usable: bool = controller.engine.why_unusable(state, state.active_player, ability_id) == GameEngine.OK
		selected = ability_id if usable and ability_id != selected else &""
	_refresh()


func click_tile(tile: Vector2i) -> void:
	if not is_playable():
		return
	var state: MatchState = controller.state
	if state.phase == MatchState.Phase.SPAWN_PICK:
		controller.submit(Command.pick_spawn(state.active_player, tile))
	elif selected != &"":
		controller.submit(Command.ability(state.active_player, selected, _target_for(tile)))
	else:
		var moves: Dictionary[Vector2i, Array] = controller.engine.legal_moves(state, state.active_player)
		if moves.has(tile):
			controller.submit(Command.move(state.active_player, _typed_path(moves[tile])))


func end_turn() -> void:
	if is_playable():
		controller.submit(Command.end_turn(controller.state.active_player))


func cancel() -> void:
	selected = &""
	_refresh()


func toggle_debug() -> void:
	if debug == null:
		debug = DebugPanel.new()
		debug.position = hud.left_column().position
		debug.size = hud.left_column().size
		add_child(debug)
		debug.save_requested.connect(_save_scenario)
		debug.load_requested.connect(_load_scenario)
		debug.sight_toggled.connect(_refresh_highlights)
	else:
		debug.visible = not debug.visible
	_refresh()


func _build() -> void:
	hud = Hud.new()
	hud.size = size
	add_child(hud)
	hud.setup(controller.engine)
	if clock == null:
		hud.clock_label.text = tr("UI_NO_TIMER" if options.replay == null else "UI_REPLAY")
	player = EventPlayer.new()
	_open_board()
	board.show_state(controller.state)
	player.banner = _big_label(44)
	player.banner.position = Vector2(0, size.y * 0.5 - 60.0)
	player.banner.size = Vector2(size.x, 120)
	player.banner.hide()
	player.time_scale = FAST_SCALE if options.fast else 1.0
	add_child(player.banner)
	add_child(player)
	announcement = _big_label(36)
	announcement.position = Vector2(0, hud.board_rect().position.y + 24.0)
	announcement.size = Vector2(size.x, 56)
	announcement.hide()
	add_child(announcement)
	_build_result()
	player.shown_changed.connect(_refresh)
	player.logged.connect(hud.add_log)
	hud.ability_pressed.connect(select)
	hud.end_turn_pressed.connect(end_turn)
	hud.menu_pressed.connect(func() -> void: menu_requested.emit())


## Makes the board for the chosen view, behind the HUD.
func _open_board() -> void:
	if options.view == MatchOptions.View.WORLD:
		var world: BoardWorld = BoardWorld.new()
		world.size = size
		world.free_area = hud.board_rect()
		board = world
	else:
		var flat: BoardView = BoardView.new()
		flat.position = hud.board_rect().position
		flat.size = hud.board_rect().size
		flat.isometric = options.view == MatchOptions.View.ISOMETRIC
		board = flat
	add_child(board)
	move_child(board, 0)
	player.board = board
	board.tile_clicked.connect(click_tile)
	board.tile_hovered.connect(func(_tile: Vector2i) -> void: _refresh_highlights())


## Goes on from what the old view was showing, even in the middle of an animation.
func set_view(view: MatchOptions.View) -> void:
	var old: BoardDisplay = board
	options.view = view
	_open_board()
	board.show_state(old.shown)
	board.unit_tiles = old.unit_tiles
	board.unit_alpha = old.unit_alpha
	old.queue_free()
	_refresh_highlights()


func _build_result() -> void:
	result = VBoxContainer.new()
	result.position = Vector2(size.x * 0.5 - 260.0, size.y * 0.5 - 110.0)
	result.size = Vector2(520, 200)
	result.add_theme_constant_override("separation", 14)
	_result_label = _big_label(40)
	result.add_child(_result_label)
	if options.replay == null:
		_result_button("UI_REMATCH", func() -> void: rematch_requested.emit())
	_result_button("UI_MENU", func() -> void: menu_requested.emit())
	result.hide()
	add_child(result)


func _result_button(key: String, pressed: Callable) -> void:
	var button: Button = Button.new()
	button.text = tr(key)
	button.custom_minimum_size = Vector2(0, 48)
	button.pressed.connect(pressed)
	result.add_child(button)


func _big_label(font_size: int) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 14)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _on_events(events: Array[GameEvent]) -> void:
	selected = &""
	board.set_highlights(BoardHighlights.new())
	await player.play(events, controller.state)
	if controller.state.phase == MatchState.Phase.MATCH_END:
		_show_result()
	else:
		_update_turn_owner(controller.state)
	_refresh()
	settled.emit()


func _update_turn_owner(state: MatchState) -> void:
	if state.round_index != _round_shown:
		_round_shown = state.round_index
		_turn_owner = -1
		if clock != null:
			clock.start_round()
	if state.phase != MatchState.Phase.TURN or state.active_player == _turn_owner:
		return
	_turn_owner = state.active_player
	if clock != null:
		clock.start_turn()
	_announce(tr("UI_YOUR_TURN") % EventText.player_name(_turn_owner), Palette.PLAYERS[_turn_owner])


func _announce(text: String, color: Color) -> void:
	if _announce_tween != null:
		_announce_tween.kill()
	announcement.text = text
	announcement.add_theme_color_override("font_color", color.lightened(0.25))
	announcement.modulate.a = 0.0
	announcement.show()
	_announce_tween = announcement.create_tween()
	_announce_tween.tween_property(announcement, "modulate:a", 1.0, ANNOUNCE[0])
	_announce_tween.tween_interval(ANNOUNCE[1])
	_announce_tween.tween_property(announcement, "modulate:a", 0.0, ANNOUNCE[2])
	_announce_tween.tween_callback(announcement.hide)


func _show_result() -> void:
	if options.replay == null and options.save_replay and not _from_scenario:
		ReplayFile.save(controller.replay)
	_result_label.text = tr("UI_MATCH_WON") % EventText.player_name(controller.state.winner)
	result.show()


func _run_replay(commands: Array[Command]) -> void:
	for cmd: Command in commands:
		controller.submit(cmd)
		if player.is_playing:
			await settled


func _refresh() -> void:
	hud.update(board.shown, is_playable(), selected)
	if clock != null:
		hud.show_clock(clock, board.shown.active_player)
	if _is_debugging():
		debug.show_state(controller.state, controller.replay.commands.size())
	_refresh_highlights()


func _refresh_highlights() -> void:
	var marks: BoardHighlights = BoardHighlights.new()
	var state: MatchState = controller.state
	if _is_debugging():
		debug.show_tile(state, board.hovered)
	if _is_debugging() and debug.show_sight and board.hovered != BoardDisplay.NO_TILE:
		_mark_sight(marks, state)
	elif is_playable():
		if state.phase == MatchState.Phase.SPAWN_PICK:
			marks.targets = controller.engine.legal_spawns(state, state.active_player)
		elif Input.is_key_pressed(KEY_ALT):
			marks.threat = controller.engine.threat_tiles(state, 1 - state.active_player)
		elif selected == &"":
			_mark_moves(marks, state)
		else:
			_mark_ability(marks, state)
	board.set_highlights(marks)


func _mark_moves(marks: BoardHighlights, state: MatchState) -> void:
	marks.reachable = controller.engine.legal_moves(state, state.active_player)
	var tile: Vector2i = board.hovered
	if marks.reachable.has(tile):
		marks.path = _typed_path(marks.reachable[tile])
		marks.labels[tile] = str(state.move_left - marks.path.size())
		# Shows the damage of the fire on the way.
		_mark_preview(marks, state, Command.move(state.active_player, marks.path))
	var here: Vector2i = state.active_unit().pos
	if state.board.shards.has(here):
		marks.labels[here] = tr("UI_COLLECT_HINT")


func _mark_ability(marks: BoardHighlights, state: MatchState) -> void:
	var unit: UnitState = state.active_unit()
	var ability: AbilityDef = controller.engine.class_of(unit).ability(selected)
	marks.in_range = Targeting.tiles_in_range(state, unit, ability)
	var legal: Array[Vector2i] = controller.engine.legal_targets(state, unit.player, selected)
	if ability.targeting_type() != "tile":
		marks.targets = legal
	var target: Vector2i = _target_for(board.hovered)
	if not target in legal:
		if legal.size() != 1:
			return
		target = legal[0]
	if ability.targeting_type() == "tile":
		marks.area = _hit_tiles(state, ability, target)
	elif ability.targeting_type() == "direction":
		marks.area = Targeting.line_tiles(state, unit.pos, target - unit.pos, ability.targeting["length"])
	elif ability.targeting_type() == "self":
		marks.labels[unit.pos] = tr("UI_CONFIRM_SELF")
	_mark_preview(marks, state, Command.ability(unit.player, selected, target))


func _hit_tiles(state: MatchState, ability: AbilityDef, target: Vector2i) -> Array[Vector2i]:
	for effect: Dictionary in ability.effects:
		if effect["op"] == "mark_strike":
			return state.board.strike_tiles(target, effect["radius"])
	return Targeting.cross_tiles(state, target)


## Shows the result computed by the engine itself.
func _mark_preview(marks: BoardHighlights, state: MatchState, cmd: Command) -> void:
	var damage: Array[int] = [0, 0]
	var killed: Array[bool] = [false, false]
	for event: GameEvent in controller.engine.preview(state, cmd):
		match event.type:
			&"DamageDealt":
				damage[event.data["player"]] += event.data["amount"]
			&"UnitEliminated":
				killed[event.data["player"]] = true
			&"UnitPushed":
				marks.ghost = event.data["to"]
				marks.ghost_player = event.data["player"]
			&"UnitMoved":
				if event.data["dash"]:
					marks.ghost = event.data["path"].back()
					marks.ghost_player = event.data["player"]
	for index: int in 2:
		if damage[index] > 0:
			var suffix: String = " " + tr("UI_LETHAL") if killed[index] else ""
			marks.labels[state.units[index].pos] = "-%d%s" % [damage[index], suffix]


## For a direction, any tile of the line counts as the first one.
func _target_for(tile: Vector2i) -> Vector2i:
	var unit: UnitState = controller.state.active_unit()
	var ability: AbilityDef = controller.engine.class_of(unit).ability(selected)
	if ability != null and ability.targeting_type() == "direction" and tile != BoardDisplay.NO_TILE:
		var gap: Vector2i = tile - unit.pos
		if gap != Vector2i.ZERO and (gap.x == 0 or gap.y == 0):
			return unit.pos + gap.sign()
	return tile


func _typed_path(source: Array) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	path.assign(source)
	return path


func _process(delta: float) -> void:
	if controller == null:
		return
	if _tab_held >= 0.0:
		_tab_held += delta
		if _tab_held >= END_TURN_HOLD:
			_tab_held = -1.0
			end_turn()
	if clock != null and is_playable() and controller.state.phase == MatchState.Phase.TURN:
		var out_of_time: bool = clock.advance(controller.state.active_player, delta)
		hud.show_clock(clock, controller.state.active_player)
		if out_of_time:
			end_turn()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		cancel()
	elif event is InputEventKey and not event.echo:
		if event.keycode == KEY_ALT:
			_refresh_highlights.call_deferred()
		elif event.keycode == KEY_TAB:
			_tab_held = 0.0 if event.pressed else -1.0
		elif event.pressed:
			_press_key(event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)


func _press_key(key: Key) -> void:
	match key:
		KEY_ESCAPE:
			cancel()
		KEY_F3:
			toggle_debug()
		KEY_V:
			set_view(wrapi(options.view + 1, 0, MatchOptions.View.size()) as MatchOptions.View)
		KEY_T:
			toggle_tactical()
		KEY_A:
			_turn_camera(-1)
		KEY_D:
			_turn_camera(1)
		KEY_EQUAL, KEY_KP_ADD:
			_zoom_camera(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			_zoom_camera(-1)
		KEY_L:
			hud.toggle_log()
		KEY_F:
			player.time_scale = 1.0 if player.time_scale < 1.0 else FAST_SCALE
		KEY_ENTER, KEY_KP_ENTER:
			_confirm_only_target()
		_:
			var ability: StringName = hud.ability_for_key(key)
			if ability != &"":
				select(ability)


## From a graybox view, goes back to the 3D view in tactical mode.
func toggle_tactical() -> void:
	var world: BoardWorld = board as BoardWorld
	ViewSettings.tactical = world == null or not ViewSettings.tactical
	ViewSettings.write()
	if world != null:
		world.rebuild_map()
	else:
		set_view(MatchOptions.View.WORLD)


func _turn_camera(steps: int) -> void:
	var world: BoardWorld = board as BoardWorld
	if world != null:
		world.turn_camera(steps)


func _zoom_camera(steps: int) -> void:
	var world: BoardWorld = board as BoardWorld
	if world != null:
		world.zoom_camera(steps)


func _confirm_only_target() -> void:
	if selected == &"":
		return
	var state: MatchState = controller.state
	var targets: Array[Vector2i] = controller.engine.legal_targets(state, state.active_player, selected)
	if targets.size() == 1:
		click_tile(targets[0])


func _is_debugging() -> bool:
	return debug != null and debug.visible


func _mark_sight(marks: BoardHighlights, state: MatchState) -> void:
	for tile: Vector2i in state.board.map.all_tiles():
		if tile == board.hovered or not state.board.is_walkable(tile):
			continue
		if LineOfSight.is_clear(state.board, board.hovered, tile):
			marks.seen.append(tile)
		else:
			marks.unseen.append(tile)


func _save_scenario() -> void:
	var path: String = ScenarioFolder.save(controller.to_scenario())
	debug.refresh_files()
	debug.message.text = tr("DEBUG_SAVE_FAILED") if path == "" else tr("DEBUG_SAVED") % path


func _load_scenario(path: String) -> void:
	if player.is_playing or options.replay != null:
		return
	var errors: Array[String] = []
	var scenario: Scenario = ScenarioFolder.read(path, controller.engine.data, errors)
	if scenario == null:
		debug.message.text = "\n".join(errors)
		return
	var same: bool = controller.load_scenario(scenario)
	debug.message.text = tr("DEBUG_LOADED" if same else "DEBUG_CHANGED") % path.get_file()
	_from_scenario = true
	selected = &""
	result.hide()
	_round_shown = controller.state.round_index
	_turn_owner = controller.state.active_player if controller.state.phase == MatchState.Phase.TURN else -1
	if clock != null:
		clock.start_round()
	board.show_state(controller.state)
	if controller.state.phase == MatchState.Phase.MATCH_END:
		_show_result()
	_refresh()
