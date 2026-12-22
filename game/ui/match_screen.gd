class_name MatchScreen
extends Control
## One match seen by one player: turns clicks and keys into commands, and shows what they would do first.
## The other player is the computer, or a friend in another window (MatchOptions.Opponent).

signal menu_requested
signal rematch_requested
## Back to the launch screen to choose a hero, keeping the friend for a rematch.
signal heroes_requested
## Every event of the last command has been shown.
signal settled

const END_TURN_HOLD: float = 0.3
## How long the reason a click is refused stays on the tile.
const REFUSAL_TIME: float = 1.6
## "Your turn" message: seconds to appear, to stay, to go.
const ANNOUNCE: Array[float] = [0.12, 0.75, 0.3]
## Seconds before the first command of the computer's turn, then between two commands.
const BOT_THINKS: float = 0.8
const BOT_PAUSE: float = 0.25
## Seconds for each hero at the start of the match, then for the camera to go back.
const ENTRANCE: float = 1.9
const CAMERA_BACK: float = 0.8

var options: MatchOptions
var controller: MatchController
var board: BoardDisplay
var hud: Hud
var player: EventPlayer
## Null when the timer is off.
var clock: TurnClock
var selected: StringName = &""
## First tile of the wall being aimed, or NO_TILE.
var first_tile: Vector2i = BoardDisplay.NO_TILE
## The last click refused, [tile, reason], and when.
var _refused: Array = []
## The spell button under the mouse: its range shows without choosing it.
var _looked: StringName = &""
var _refused_at: int = 0
## "Your turn" message. Never blocks anything: the player can already act.
var announcement: Label
var result: ResultPanel
## The tutorial band, in a lesson only.
var coach: LessonCoach
## Choice of a bonus between two rounds.
var boon_panel: BoonPanel
## F3. Null until it is opened.
var debug: DebugPanel

var _stats: MatchStats = MatchStats.new()
## The heroes are presented: nobody plays yet. Any key or click ends it.
var _entrance: Tween
var _announce_tween: Tween
## Start tile shown here, before both players are ready. NO_TILE: the default one.
var _spawn_choice: Vector2i = BoardDisplay.NO_TILE
## Style chosen with the start tile, only in this window until both are ready: empty = the one the hero has.
var _style_choice: StringName = &""
## The styles of the hero and their spells, while choosing the start tile.
var style_panel: HeroSpells
var _style_back: Panel
var _style_shown: StringName = &""
var _tab_held: float = -1.0
var _round_shown: int = 1
var _turn_owner: int = -1
## Who is choosing a bonus, or -1.
var _chooser: int = -1
## The match no longer starts from its seed, so it can't be saved as a replay.
var _from_scenario: bool = false
var _bot: GreedyBot
## The computer searches in another thread, so the picture never freezes. -1 = not searching.
var _bot_task: int = -1
var _bot_choice: Command
var _bot_wait: float = BOT_THINKS
## Commands of the friend not shown yet: [command, hash of the state after it].
var _from_friend: Array[Array] = []


func start(match_options: MatchOptions, data: GameData, match_seed: int) -> void:
	options = match_options
	EventText.names = options.names.duplicate()
	controller = MatchController.new()
	add_child(controller)
	if options.replay != null:
		controller.watch(data, options.replay)
	else:
		controller.start(data, options.pick_map(data, match_seed), options.class_ids.duplicate(), match_seed)
		if options.use_timer:
			clock = TurnClock.new(data)
	_build()
	controller.events_applied.connect(_on_events)
	if options.lesson >= 0:
		coach = LessonCoach.new()
		add_child(coach)
		coach.setup(self)
	if options.opponent == MatchOptions.Opponent.COMPUTER:
		_bot = BotLevel.make(options.bot_level, controller.engine, match_seed)
		_bot.changes_style = true
	elif options.opponent == MatchOptions.Opponent.FRIEND:
		options.link.command_received.connect(func(cmd: Command, state_hash: int) -> void: _from_friend.append([cmd, state_hash]))
		options.link.closed.connect(_on_friend_lost)
		options.link.rematch_asked.connect(_on_rematch_asked)
	_refresh()
	if options.replay != null:
		_run_replay(options.replay.commands)
	elif options.entrance:
		# Not again for a rematch.
		options.entrance = false
		_play_entrance()


## Each hero in turn, then the board.
func _play_entrance() -> void:
	if GameSettings.reduce_motion or player.time_scale <= 0.0 or options.view != MatchOptions.View.WORLD:
		return
	hud.hide()
	_entrance = create_tween()
	for index: int in 2:
		_entrance.tween_callback(func() -> void: board.begin_entrance(index, ENTRANCE * player.time_scale))
		_entrance.tween_interval(ENTRANCE * player.time_scale)
	_entrance.tween_callback(end_entrance)
	_refresh()


func end_entrance() -> void:
	if not is_entering():
		return
	_entrance.kill()
	_entrance = null
	board.end_entrance(CAMERA_BACK * player.time_scale)
	hud.show()
	_refresh()


func is_entering() -> bool:
	return _entrance != null


## True when the player can act.
func is_playable() -> bool:
	return options.controls(_actor()) and not player.is_playing \
		and (controller.state.phase != MatchState.Phase.SPAWN_PICK or controller.engine.can_pick_spawn(controller.state, _actor())) \
		and controller.state.phase != MatchState.Phase.MATCH_END and not result.visible and not is_entering()


## Who this window plays for now. Both players choose their start tile at the same time.
func _actor() -> int:
	if controller.state.phase == MatchState.Phase.SPAWN_PICK and options.local_player != -1:
		return options.local_player
	return controller.state.active_player


## Aims an ability, or stops aiming if it was already selected.
func select(ability_id: StringName) -> void:
	if is_playable():
		var state: MatchState = controller.state
		var usable: bool = controller.engine.why_unusable(state, state.active_player, ability_id) == GameEngine.OK
		selected = ability_id if usable and ability_id != selected else &""
		first_tile = BoardDisplay.NO_TILE
	_refresh()


func click_tile(tile: Vector2i) -> void:
	if not is_playable():
		return
	var state: MatchState = controller.state
	if state.phase == MatchState.Phase.SPAWN_PICK:
		if tile in controller.engine.legal_spawns(state, _actor()):
			_try_spawn(tile)
	elif _aims_wall():
		_click_wall(tile)
	elif selected != &"":
		var why: String = controller.engine.why_not_target(state, state.active_player, selected, _target_for(tile))
		if why != GameEngine.OK:
			_explain_refusal(tile, why)
			return
		_submit(Command.ability(state.active_player, selected, _target_for(tile)))
	else:
		var moves: Dictionary[Vector2i, Array] = controller.engine.legal_moves(state, state.active_player)
		if moves.has(tile):
			_submit(Command.move(state.active_player, _typed_path(moves[tile])))


## Why a click on the board does nothing, written on the tile ("too far", "smoke blocks the view"...).
func _explain_refusal(tile: Vector2i, why: String) -> void:
	# Clicking again doesn't pile the same words up.
	var now: int = Time.get_ticks_msec()
	if _refused == [tile, why] and now - _refused_at < REFUSAL_TIME * 1000.0 * 0.8:
		return
	_refused = [tile, why]
	_refused_at = now
	var ability: AbilityDef = controller.engine.class_of(controller.state.active_unit()).ability(selected)
	var key: String = "AIM_" + why.to_upper()
	var text: String = tr(key) if tr(key) != key else tr("AIM_NO_TARGET")
	if why in ["too_far", "too_close"]:
		text = text % [ability.min_range(), ability.max_range() + controller.state.active_unit().boost(ability.range_boost)]
	board.float_text_at(Vector2(tile), text, Palette.DANGER.lightened(0.25), REFUSAL_TIME, 16)


func _aims_wall() -> bool:
	var ability: AbilityDef = controller.engine.class_of(controller.state.active_unit()).ability(selected)
	return ability != null and ability.targeting_type() == "tile_pair"


## The first click chooses a tile, the second one its neighbor. Another tile starts again from there.
func _click_wall(tile: Vector2i) -> void:
	var active: int = controller.state.active_player
	if tile in _second_tiles():
		_submit(Command.ability(active, selected, first_tile, tile))
		return
	first_tile = tile if tile in controller.engine.legal_targets(controller.state, active, selected) else BoardDisplay.NO_TILE
	_refresh()


func _second_tiles() -> Array[Vector2i]:
	var unit: UnitState = controller.state.active_unit()
	var ability: AbilityDef = controller.engine.class_of(unit).ability(selected)
	return Targeting.second_tiles(controller.state, unit, ability, first_tile)


## Takes one of the bonuses offered. Anything else is ignored.
func pick_boon(id: StringName) -> void:
	if is_playable() and controller.state.phase == MatchState.Phase.BOON_PICK:
		_submit(Command.pick_boon(controller.state.active_player, id))


## Ends the turn or, before the first one, keeps the start tile where the hero stands.
func end_turn() -> void:
	if not is_playable() or controller.state.phase == MatchState.Phase.BOON_PICK:
		return
	var active: int = _actor()
	if controller.state.phase == MatchState.Phase.SPAWN_PICK:
		var tile: Vector2i = board.shown.units[active].pos
		var style: StringName = _style_choice
		if options.local_player == -1:
			_spawn_choice = BoardDisplay.NO_TILE
			_style_choice = &""
		_submit(Command.pick_spawn(active, tile, style))
	else:
		_submit(Command.end_turn(active))


## Moves the hero on the board only: the start tile is final once the player is ready.
func _try_spawn(tile: Vector2i) -> void:
	_spawn_choice = tile
	_show_spawn_choice()
	_refresh()


## Only in this window: the enemy sees it once both are ready.
func _show_spawn_choice() -> void:
	if controller.state.phase != MatchState.Phase.SPAWN_PICK:
		_spawn_choice = BoardDisplay.NO_TILE
		_style_choice = &""
		return
	if _style_choice != &"" and board.shown.units[_actor()].hero != _style_choice:
		board.shown.units[_actor()].set_style(controller.engine.data.heroes[_style_choice])
	if _spawn_choice != BoardDisplay.NO_TILE:
		board.shown.units[_actor()].pos = _spawn_choice
		board.unit_tiles[_actor()] = Vector2(_spawn_choice)


## A command of this window's player. The friend gets it too.
func _submit(cmd: Command) -> void:
	if controller.submit(cmd) and options.opponent == MatchOptions.Opponent.FRIEND:
		options.link.send_command(cmd, controller.state.state_hash())


## Goes back one step: the first tile of a wall, then the spell.
func cancel() -> void:
	if first_tile == BoardDisplay.NO_TILE:
		selected = &""
	first_tile = BoardDisplay.NO_TILE
	_refresh()


func toggle_debug() -> void:
	if debug == null:
		debug = DebugPanel.new()
		debug.position = hud.side_panel().position
		debug.size = hud.side_panel().size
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
	hud.setup(controller.engine, options.local_player)
	hud.add_log(tr("LOG_MAP") % tr("MAP_%s" % controller.state.board.map.id))
	if clock == null:
		hud.top.no_clock = tr("UI_NO_TIMER" if options.replay == null else "UI_REPLAY")
	player = EventPlayer.new()
	_open_board()
	board.show_state(controller.state)
	player.banner = _big_label(44)
	player.banner.position = Vector2(0, size.y * 0.5 - 60.0)
	player.banner.size = Vector2(size.x, 120)
	player.banner.hide()
	player.time_scale = GameSettings.time_scale()
	add_child(player.banner)
	add_child(player)
	announcement = _big_label(36)
	_center_announcement()
	announcement.hide()
	add_child(announcement)
	boon_panel = BoonPanel.new()
	add_child(boon_panel)
	_style_back = Panel.new()
	_style_back.add_theme_stylebox_override("panel", ButtonSlab.make(Color(0.05, 0.06, 0.1, 0.86), Color(1, 1, 1, 0.12)))
	_style_back.hide()
	add_child(_style_back)
	style_panel = HeroSpells.new()
	style_panel.rules = controller.engine.rules
	style_panel.hide()
	style_panel.style_chosen.connect(choose_style)
	add_child(style_panel)
	boon_panel.setup(controller.engine.data)
	boon_panel.picked.connect(pick_boon)
	_build_result()
	player.shown_changed.connect(_refresh)
	player.logged.connect(hud.add_log)
	player.event_started.connect(hud.column.react)
	player.event_started.connect(_stats.read)
	hud.layout_changed.connect(_fit_board)
	hud.ability_pressed.connect(select)
	hud.end_turn_pressed.connect(end_turn)
	hud.ability_looked.connect(func(id: StringName) -> void:
		_looked = id
		_refresh_highlights())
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
	board.classes = controller.engine.data.heroes
	board.shard_defs = controller.engine.data.shards
	board.viewer = options.local_player
	add_child(board)
	move_child(board, 0)
	player.board = board
	board.tile_clicked.connect(click_tile)
	board.tile_hovered.connect(func(_tile: Vector2i) -> void: _refresh_highlights())


## The column took more or less room, or changed side.
func _fit_board() -> void:
	board.fit(hud.board_rect())
	_center_announcement()
	if debug != null:
		debug.position = hud.side_panel().position
	_refresh_highlights()


func _center_announcement() -> void:
	var area: Rect2 = hud.board_rect()
	announcement.position = Vector2(area.position.x, area.position.y + 24.0)
	announcement.size = Vector2(area.size.x, 56)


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
	result = ResultPanel.new()
	add_child(result)
	result.setup(options.replay == null)
	result.rematch_pressed.connect(_ask_rematch)
	result.heroes_pressed.connect(func() -> void: heroes_requested.emit())
	result.menu_pressed.connect(func() -> void: menu_requested.emit())


func _ask_rematch() -> void:
	if options.opponent == MatchOptions.Opponent.FRIEND:
		result.rematch.disabled = true
		result.rematch.text = tr("NET_WAITING_FOR") % EventText.player_name(1 - options.local_player)
	rematch_requested.emit()


func _on_rematch_asked() -> void:
	if not result.rematch.disabled:
		result.rematch.text = tr("NET_WANTS_REMATCH") % EventText.player_name(1 - options.local_player)


## The friend left, or the two windows no longer agree. The match stops here.
func _on_friend_lost(reason: String) -> void:
	_from_friend.clear()
	end_entrance()
	if controller.state.phase != MatchState.Phase.MATCH_END:
		result.show_reason(tr(reason))
	elif result.rematch != null:
		result.rematch.hide()
		result.heroes.hide()
	_refresh()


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
	first_tile = BoardDisplay.NO_TILE
	board.set_highlights(BoardHighlights.new())
	hud.show_enemy(board, false)
	# The spell is gone: its card and "click the board" go now, not after its animation.
	hud.update(board.shown, false, selected)
	await player.play(events, controller.state)
	_show_spawn_choice()
	if controller.state.phase == MatchState.Phase.MATCH_END:
		_show_result()
	else:
		_update_turn_owner(controller.state)
	_refresh()
	settled.emit()


func _update_turn_owner(state: MatchState) -> void:
	if state.phase != MatchState.Phase.BOON_PICK:
		_chooser = -1
	elif state.active_player != _chooser:
		_chooser = state.active_player
		if clock != null:
			clock.start_choice()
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
	var key: String = "UI_YOUR_TURN" if options.controls(_turn_owner) else "UI_THEIR_TURN"
	_announce(tr(key) % EventText.player_name(_turn_owner), Palette.PLAYERS[_turn_owner])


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
	var viewer: int = options.local_player if options.replay == null else -1
	if not GameSettings.reduce_motion and player.time_scale > 0.0:
		hud.hide()
		board.begin_victory(controller.state.winner, CAMERA_BACK)
	var averages: Dictionary = {}
	if viewer != -1:
		var class_id: StringName = controller.state.units[viewer].class_id
		averages = HeroRecords.averages(class_id)
		if not _from_scenario:
			HeroRecords.add(class_id, {"dealt": _stats.dealt[viewer], "best_turn": _stats.best_turn[viewer],
				"shards": _stats.players[viewer]["shards"]})
	result.show_winner(controller.state, _stats, viewer, controller.engine.data, averages)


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
	_refresh_choice()
	_refresh_highlights()


## The bonuses of this window's player, whoever is choosing; the styles of the hero before the round.
func _refresh_choice() -> void:
	var state: MatchState = controller.state
	_refresh_styles()
	boon_panel.visible = state.phase == MatchState.Phase.BOON_PICK and options.replay == null \
		and not player.is_playing and not result.visible
	if boon_panel.visible:
		var viewer: int = options.local_player if options.local_player != -1 else state.active_player
		boon_panel.show_choice(state, viewer, Rect2(Vector2.ZERO, size))


## Before each round, with the start tile: which style to play (docs/15 section 13).
func choose_style(key: StringName) -> void:
	if is_playable() and key in controller.engine.legal_styles(controller.state, _actor()):
		_style_choice = key
		_show_spawn_choice()
		_refresh()


func _refresh_styles() -> void:
	var state: MatchState = controller.state
	var styles: Array[StringName] = controller.engine.legal_styles(state, _actor())
	var open: bool = state.phase == MatchState.Phase.SPAWN_PICK and is_playable() and styles.size() > 1 and options.replay == null
	style_panel.visible = open
	_style_back.visible = open
	if not open:
		_style_shown = &""
		return
	var unit: UnitState = board.shown.units[_actor()]
	if _style_shown == unit.hero:
		return
	_style_shown = unit.hero
	var data: GameData = controller.engine.data
	style_panel.show_hero(data.heroes[unit.hero], data.styles_of(unit.class_id), LaunchTheme.ACCENTS.get(unit.class_id, LaunchTheme.GOLD))
	style_panel.position = Vector2(size.x - HeroSpells.WIDTH - 40.0, 96.0)
	_style_back.position = style_panel.position - Vector2(16, 14)
	_style_back.size = Vector2(HeroSpells.WIDTH + 32.0, HeroSpells.HEIGHT + 22.0)


func _refresh_highlights() -> void:
	var marks: BoardHighlights = BoardHighlights.new()
	var state: MatchState = controller.state
	if _is_debugging():
		debug.show_tile(state, board.hovered)
	if _is_debugging() and debug.show_sight and board.hovered != BoardDisplay.NO_TILE:
		_mark_sight(marks, state)
	elif _looks_at_spell(state):
		_mark_looked(marks, state)
	elif _is_enemy_hovered(state):
		marks.enemy_moves = controller.engine.move_range(state, 1 - hud.shown_player(state))
	elif is_playable() and state.phase != MatchState.Phase.BOON_PICK:
		if state.phase == MatchState.Phase.SPAWN_PICK:
			marks.targets = controller.engine.legal_spawns(state, _actor())
			marks.in_range = marks.targets
		elif Input.is_key_pressed(KEY_ALT):
			marks.threat = controller.engine.threat_tiles(state, 1 - state.active_player)
		elif selected == &"":
			_mark_scenery(marks, state)
			_mark_moves(marks, state)
		else:
			_mark_ability(marks, state)
	board.set_highlights(marks)
	# Not while aiming either: it would cover the tiles the spell will hit.
	hud.show_enemy(board, not player.is_playing and selected == &"")


func _looks_at_spell(state: MatchState) -> bool:
	return _looked != &"" and selected == &"" and state.phase == MatchState.Phase.TURN and not player.is_playing \
		and not result.visible and state.units[hud.shown_player(state)].is_placed()


## Where the spell under the mouse reaches from here, also during the enemy's turn to plan the next one.
func _mark_looked(marks: BoardHighlights, state: MatchState) -> void:
	var unit: UnitState = state.units[hud.shown_player(state)]
	var ability: AbilityDef = controller.engine.class_of(unit).ability(_looked)
	if ability == null:
		return
	marks.in_range = Targeting.tiles_in_range(state, unit, ability)
	marks.blocked = Targeting.blocked_in_range(state, unit, ability)


## Also during the enemy's turn. Not while aiming: the marks of the spell matter more.
func _is_enemy_hovered(state: MatchState) -> bool:
	var enemy: UnitState = state.units[1 - hud.shown_player(state)]
	return state.phase == MatchState.Phase.TURN and not player.is_playing and not result.visible and selected == &"" \
		and not Input.is_key_pressed(KEY_ALT) and enemy.is_placed() and board.hovered == enemy.pos


func _mark_moves(marks: BoardHighlights, state: MatchState) -> void:
	marks.reachable = controller.engine.legal_moves(state, state.active_player)
	var tile: Vector2i = board.hovered
	if marks.reachable.has(tile):
		marks.path = _typed_path(marks.reachable[tile])
		var spent: int = 0
		var from: Vector2i = state.active_unit().pos
		for step: Vector2i in marks.path:
			spent += controller.engine.step_cost(state, state.active_player, from)
			from = step
		marks.labels[tile] = str(state.move_left - spent)
		# Leaving the enemy costs more: said on the tile, so the green zone makes sense.
		if spent > marks.path.size():
			marks.labels[tile] += " · " + tr("UI_TACKLE") % (spent - marks.path.size())
		if state.board.is_slab(tile):
			marks.labels[tile] += " · " + tr("UI_SLAB")
		# Shows the damage of the fire on the way.
		_mark_preview(marks, state, Command.move(state.active_player, marks.path))
		for step: Vector2i in marks.path:
			if state.board.shards.has(step):
				marks.labels[step] = "+ " + tr("SHARD_%s" % state.board.shards[step]["type"])
	var here: Vector2i = state.active_unit().pos
	if state.board.shards.has(here):
		marks.labels[here] = tr("UI_COLLECT_HINT")


## What the barrel, pillar or slab under the mouse does.
func _mark_scenery(marks: BoardHighlights, state: MatchState) -> void:
	var tile: Vector2i = board.hovered
	var rules: RulesDef = controller.engine.rules
	if state.board.is_barrel(tile):
		marks.area = state.board.strike_tiles(tile, rules.barrel_radius)
		marks.labels[tile] = tr("UI_BARREL") % rules.barrel_damage
	elif state.board.is_pillar(tile):
		marks.labels[tile] = tr("UI_PILLAR") % [state.board.props[tile]["hp"], rules.pillar_damage]
	elif state.board.is_slab(tile) and state.unit_at(tile) == null:
		marks.labels[tile] = tr("UI_SLAB")


func _mark_ability(marks: BoardHighlights, state: MatchState) -> void:
	var unit: UnitState = state.active_unit()
	var ability: AbilityDef = controller.engine.class_of(unit).ability(selected)
	marks.in_range = Targeting.tiles_in_range(state, unit, ability)
	marks.blocked = Targeting.blocked_in_range(state, unit, ability)
	if ability.targeting_type() == "tile_pair":
		_mark_wall(marks)
		return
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
	elif ability.has_op("damage_around"):
		marks.area = state.board.strike_tiles(target, ability.effects.filter(func(effect: Dictionary) -> bool: return effect.has("radius"))[0]["radius"])
	elif ability.targeting_type() == "own_wall":
		marks.area = Targeting.cross_tiles(state, target)
	elif ability.targeting_type() == "direction" and not ability.has_op("slide"):
		marks.area = Targeting.line_tiles(state, unit.pos, target - unit.pos, ability.targeting["length"])
	elif ability.targeting_type() == "self":
		marks.labels[unit.pos] = tr("UI_CONFIRM_SELF")
	_mark_preview(marks, state, Command.ability(unit.player, selected, target))


func _mark_wall(marks: BoardHighlights) -> void:
	if first_tile == BoardDisplay.NO_TILE:
		marks.targets = marks.in_range
		if board.hovered in marks.targets:
			marks.area = [board.hovered]
		marks.labels[controller.state.active_unit().pos] = tr("UI_WALL_FIRST")
		return
	marks.targets = _second_tiles()
	marks.area = [first_tile]
	if board.hovered in marks.targets:
		marks.area.append(board.hovered)
	marks.labels[first_tile] = tr("UI_WALL_SECOND")


func _hit_tiles(state: MatchState, ability: AbilityDef, target: Vector2i) -> Array[Vector2i]:
	for effect: Dictionary in ability.effects:
		if effect["op"] == "mark_strike":
			return state.board.strike_tiles(target, effect["radius"])
		if effect["op"] == "plant_spear":
			return [target]
	return Targeting.cross_tiles(state, target)


## Shows the results computed by the engine itself, from the lowest damage to the highest.
func _mark_preview(marks: BoardHighlights, state: MatchState, cmd: Command) -> void:
	var low: Array[GameEvent] = controller.engine.preview(state, cmd, SigilRng.Luck.LOW)
	var high: Array[GameEvent] = controller.engine.preview(state, cmd, SigilRng.Luck.HIGH)
	var critical: Array[GameEvent] = controller.engine.preview(state, cmd, SigilRng.Luck.CRITICAL)
	var planted: Vector2i = BoardDisplay.NO_TILE
	for event: GameEvent in low:
		match event.type:
			&"SpearPlanted":
				planted = event.data["tile"]
			&"UnitPushed":
				marks.ghost = event.data["to"]
				marks.ghost_player = event.data["player"]
			&"UnitTeleported":
				marks.ghost = event.data["to"]
				marks.ghost_player = event.data["player"]
			&"WallDamaged", &"PillarDamaged":
				if event.data["tile"] == cmd.target:
					marks.labels[cmd.target] = "-%s" % _object_damage(low, high)
			&"UnitMoved":
				if event.data["dash"]:
					marks.ghost = event.data["path"].back()
					marks.ghost_player = event.data["player"]
	# What the decor may do, at worst.
	for event: GameEvent in high:
		match event.type:
			&"BarrelExploded":
				marks.area.append_array(state.board.strike_tiles(event.data["tile"], controller.engine.rules.barrel_radius))
			&"PillarFell":
				marks.area.append_array(event.data["tiles"])
			&"SlabFell":
				marks.area.append(event.data["tile"])
	marks.area = _without_twins(marks.area)
	for index: int in 2:
		var least: int = _damage_in(low, index)
		var most: int = maxi(least, _damage_in(high, index))
		if most > 0:
			var suffix: String = ""
			if _kills(low, index):
				suffix = " " + tr("UI_LETHAL")
			elif _kills(high, index) or _kills(critical, index):
				suffix = " " + tr("UI_MAYBE_LETHAL")
			marks.labels[state.units[index].pos] = "-%s%s" % [EventText.numbers(least, most), suffix]
	if planted != BoardDisplay.NO_TILE:
		marks.labels[planted] = (marks.labels[planted] + " · " if marks.labels.has(planted) else "") + tr("UI_SPEAR_HERE")


static func _without_twins(tiles: Array[Vector2i]) -> Array[Vector2i]:
	var seen: Dictionary[Vector2i, bool] = {}
	for tile: Vector2i in tiles:
		seen[tile] = true
	return seen.keys()


func _object_damage(low: Array[GameEvent], high: Array[GameEvent]) -> String:
	var limits: Array[int] = []
	for events: Array[GameEvent] in [low, high]:
		for event: GameEvent in events:
			if event.type in [&"WallDamaged", &"PillarDamaged"]:
				limits.append(event.data["amount"])
	return EventText.numbers(limits[0], limits[1])


func _damage_in(events: Array[GameEvent], index: int) -> int:
	var total: int = 0
	for event: GameEvent in events:
		if event.type == &"DamageDealt" and event.data["player"] == index:
			total += event.data["amount"]
	return total


func _kills(events: Array[GameEvent], index: int) -> bool:
	return events.any(func(event: GameEvent) -> bool: return event.type == &"UnitEliminated" and event.data["player"] == index)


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
	if not result.visible and not player.is_playing and not is_entering():
		_play_opponent(delta)
	# The other player's clock runs for display: their own window ends their turn.
	if clock != null and not player.is_playing and not result.visible and controller.state.phase == MatchState.Phase.TURN:
		var out_of_time: bool = clock.advance(controller.state.active_player, delta)
		hud.show_clock(clock, controller.state.active_player)
		if out_of_time:
			end_turn()
	elif clock != null and boon_panel.visible:
		var too_late: bool = clock.advance(controller.state.active_player, delta)
		boon_panel.show_time(clock.turn_left)
		if too_late and is_playable():
			pick_boon(controller.state.offers[controller.state.active_player][0])


func _play_opponent(delta: float) -> void:
	if not _from_friend.is_empty():
		var next: Array = _from_friend.pop_front()
		var cmd: Command = next[0]
		# The two windows may get the two start tiles in a different order: the next command compares the states.
		if not controller.submit(cmd) or (cmd.type != Command.PICK_SPAWN and controller.state.state_hash() != next[1]):
			options.link.leave()
			_on_friend_lost("NET_DESYNC")
	elif _bot != null and _is_bot_turn():
		_bot_wait -= delta
		if _bot_task == -1:
			var state: MatchState = controller.state.duplicate_state()
			state.active_player = 1 - options.local_player
			_bot_task = WorkerThreadPool.add_task(func() -> void: _bot_choice = _bot.choose(state))
		elif _bot_wait <= 0.0 and WorkerThreadPool.is_task_completed(_bot_task):
			_stop_thinking()
			_bot_wait = BOT_PAUSE if _bot_choice.type != Command.END_TURN else BOT_THINKS
			if not controller.submit(_bot_choice):
				# Its plan no longer fits, for example after loading a situation.
				_bot = BotLevel.make(options.bot_level, controller.engine, controller.state.match_seed)
				_bot.changes_style = true


func _is_bot_turn() -> bool:
	var state: MatchState = controller.state
	if state.phase == MatchState.Phase.SPAWN_PICK:
		return controller.engine.can_pick_spawn(state, 1 - options.local_player)
	return state.phase != MatchState.Phase.MATCH_END and not options.controls(state.active_player)


func _stop_thinking() -> void:
	if _bot_task != -1:
		WorkerThreadPool.wait_for_task_completion(_bot_task)
		_bot_task = -1


func _exit_tree() -> void:
	_stop_thinking()


func _input(event: InputEvent) -> void:
	if is_entering():
		if (event is InputEventMouseButton or event is InputEventKey) and event.pressed:
			end_entrance()
			get_viewport().set_input_as_handled()
		return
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
	if boon_panel.visible and key >= KEY_1 and key < KEY_1 + boon_panel.cards.size():
		pick_boon(controller.state.offers[controller.state.active_player][key - KEY_1])
		return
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
		KEY_H:
			hud.toggle_help()
		KEY_C:
			hud.column.toggle_wide()
		KEY_X:
			hud.column.toggle_side()
		KEY_F:
			player.time_scale = 1.0 if player.time_scale < 1.0 else GameSettings.SPEEDS.back()
		KEY_ENTER, KEY_KP_ENTER:
			_confirm_only_target()
		_:
			var ability: StringName = hud.ability_for_key(key)
			if ability != &"":
				select(ability)


## From a graybox view, goes back to the 3D view in tactical mode.
func toggle_tactical() -> void:
	var world: BoardWorld = board as BoardWorld
	GameSettings.tactical = world == null or not GameSettings.tactical
	GameSettings.write()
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
	if controller.state.phase == MatchState.Phase.SPAWN_PICK:
		end_turn()
		return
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
	if player.is_playing or options.replay != null or options.opponent == MatchOptions.Opponent.FRIEND:
		return
	_stop_thinking()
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
