class_name Hud
extends Control
## Everything around the board. Emits what the player asks for; decides nothing.

signal ability_pressed(ability_id: StringName)
signal end_turn_pressed
## The mouse is over a spell button ("" when it leaves): its range is shown on the board.
signal ability_looked(ability_id: StringName)
signal menu_pressed
## The column changed size or side: the board has another area.
signal layout_changed

const LOG_LINES: int = 20
const SIDE_WIDTH: float = 240.0
const LOG_HEIGHT: float = 250.0
const MARGIN: float = 10.0
const TOP: float = 80.0
## Under the board: the nearest corner of the map stays visible.
const BOTTOM: float = 34.0
const LOW_TIME: float = 5.0
## Physical keys, so the layout is the same on QWERTY and AZERTY.
## One per ability, in the order of the class file: basic, three spells, mobility, ultimate.
const ABILITY_KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_S, KEY_SPACE, KEY_R]

var engine: GameEngine
## Whose spells are shown. -1 = those of the active player.
var local_player: int = -1
var column: BattleColumn
var enemy_card: EnemyCard
var top: TopBar
var end_button: Button
## Reminds to press "Ready" or "End turn" once nothing is left to do.
var nudge: EndNudge
## What the spell under the mouse, or else the aimed one, does.
var detail: SpellCard
var ability_buttons: Dictionary[StringName, SpellButton]:
	get:
		return column.buttons

var _hint: Label
## Under the board while a spell is aimed: its key, its name and how to cancel.
var _aim: Label
var _selected: StringName
var _hovered: StringName
## The player can act, and the shown hero is the active one.
var _spends: bool = false
var _log_panel: PanelContainer
var _help_panel: PanelContainer
## Seconds in reserve for the active player, or -1 when they don't wait.
var _reserve: int = -1
var _on_reserve: bool = false
var _status: String
var _log: Label
var _log_lines: Array[String] = []


func setup(game_engine: GameEngine, mine: int = -1) -> void:
	engine = game_engine
	local_player = mine
	# Clicks beside the panels go to the board behind.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top = TopBar.new()
	top.rounds_to_win = engine.rules.eliminations_to_win
	add_child(top)
	_hint = _label(15)
	_hint.text = tr("UI_SPAWN_HELP")
	_hint.add_theme_stylebox_override("normal", _hint_box())
	_aim = _label(15)
	_aim.add_theme_stylebox_override("normal", _hint_box())
	_aim.hide()
	_build_log()
	_build_help()
	column = BattleColumn.new()
	add_child(column)
	column.setup(engine)
	end_button = column.end_button
	end_button.tooltip_text = tr("UI_END_KEY")
	var note: Label = _label(15)
	note.add_theme_stylebox_override("normal", _hint_box())
	nudge = EndNudge.new()
	add_child(nudge)
	nudge.setup(end_button, note)
	column.ability_pressed.connect(func(id: StringName) -> void: ability_pressed.emit(id))
	column.end_turn_pressed.connect(func() -> void: end_turn_pressed.emit())
	column.menu_pressed.connect(func() -> void: menu_pressed.emit())
	column.log_pressed.connect(toggle_log)
	column.help_pressed.connect(toggle_help)
	column.ability_hovered.connect(_hover_ability)
	column.layout_changed.connect(_arrange)
	enemy_card = EnemyCard.new()
	enemy_card.engine = engine
	add_child(enemy_card)
	_build_detail()
	_arrange()


## Part of the screen left to the board.
func board_rect() -> Rect2:
	var left: float = column.position.x + column.size.x + MARGIN
	if GameSettings.column_right:
		return Rect2(MARGIN, TOP, column.position.x - MARGIN * 2.0, size.y - TOP - BOTTOM)
	return Rect2(left, TOP, size.x - left - MARGIN, size.y - TOP - BOTTOM)


## Where the debug panel goes: on the other side from the column, like the log and the help.
func side_panel() -> Rect2:
	var x: float = MARGIN if GameSettings.column_right else size.x - SIDE_WIDTH - MARGIN
	return Rect2(x, TOP, SIDE_WIDTH, size.y - TOP - MARGIN)


func add_log(text: String) -> void:
	_log_lines.append(text)
	if _log_lines.size() > LOG_LINES:
		_log_lines.pop_front()
	_log.text = "\n".join(_log_lines)


func toggle_log() -> void:
	_log_panel.visible = not _log_panel.visible


func toggle_help() -> void:
	_help_panel.visible = not _help_panel.visible
	_help_panel.reset_size()


## Whose hero the column shows.
func shown_player(shown: MatchState) -> int:
	return shown.active_player if local_player == -1 else local_player


## `selected` is the ability being aimed, or an empty name.
func update(shown: MatchState, playable: bool, selected: StringName) -> void:
	var picking: bool = shown.phase == MatchState.Phase.SPAWN_PICK
	var who: String = EventText.player_name(shown.active_player)
	if picking:
		# Both choose at the same time: once ready, this window waits for the other one.
		who = EventText.player_name(shown_player(shown) if playable else 1 - shown_player(shown))
	var choosing: bool = shown.phase == MatchState.Phase.BOON_PICK
	var doing: String = "UI_TO_PLAY" if not picking else "UI_PICK_SPAWN" if playable else "UI_THEY_PICK_SPAWN"
	_status = tr("BOON_THEY_CHOOSE" if choosing else doing) % who
	_show_top(shown)
	var mine: UnitState = shown.units[shown_player(shown)]
	var active: bool = mine == shown.active_unit() and not picking
	column.boons = shown.boons[mine.player]
	column.show_unit(mine, shown.ap if active else engine.ap_next_turn(mine), shown.move_left if active else engine.move_next_turn(mine))
	for id: StringName in ability_buttons:
		var button: SpellButton = ability_buttons[id]
		button.disabled = not playable or engine.why_unusable(shown, mine.player, id) != GameEngine.OK
		button.set_pressed_no_signal(id == selected)
		button.queue_redraw()
	_selected = selected
	_spends = playable and active and not picking and not choosing
	_update_cost()
	_show_detail()
	_show_aim()
	_hint.visible = picking and playable
	end_button.text = tr("UI_READY" if picking else "UI_END_TURN")
	# Unused AP, said quietly while a spell can still be cast: it is easy to end a turn too soon.
	if playable and active and not picking and shown.phase == MatchState.Phase.TURN and _can_still_cast():
		end_button.text += "\n" + tr("UI_AP_TO_PLAY") % shown.ap
	end_button.disabled = not playable or choosing
	nudge.wait_for_click(_nudge_text(shown, playable, picking, active, selected))


func _can_still_cast() -> bool:
	for button: SpellButton in ability_buttons.values():
		if not button.disabled:
			return true
	return false


## Why the player should now press the button, or "" while something is left to do.
func _nudge_text(shown: MatchState, playable: bool, picking: bool, active: bool, selected: StringName) -> String:
	if not playable:
		return ""
	if picking:
		return tr("UI_NUDGE_READY")
	if not active or selected != &"" or shown.phase != MatchState.Phase.TURN:
		return ""
	if _can_still_cast():
		return ""
	if shown.move_left > 0 and not engine.legal_moves(shown, shown.active_player).is_empty():
		return ""
	return tr("UI_NUDGE_END")


## The other hero, if the mouse is over it.
## `allowed`: false while a spell plays, so the card never hides where it lands.
func show_enemy(board: BoardDisplay, allowed: bool = true) -> void:
	var enemy: UnitState = board.shown.units[1 - shown_player(board.shown)]
	if allowed and enemy.hp > 0 and board.hovered != BoardDisplay.NO_TILE and board.hovered == enemy.pos:
		enemy_card.show_unit(board.shown, enemy, board.position + board.center_of(Vector2(enemy.pos)), board_rect())
	else:
		enemy_card.hide()


func show_clock(clock: TurnClock, player: int) -> void:
	_reserve = -1
	_on_reserve = not clock.is_choosing and clock.turn_left <= 0.0
	if clock.is_choosing:
		top.show_clock(clock.turn_left, clock.turn_left / clock.boon_seconds)
	elif clock.turn_left > 0.0:
		_reserve = ceili(clock.reserves[player])
		top.show_clock(clock.turn_left, clock.turn_left / clock.turn_seconds)
	else:
		# The time of the turn is over: the reserve runs.
		top.show_clock(clock.reserves[player], clock.reserves[player] / clock.reserve_seconds)
	_show_status()


func _show_status() -> void:
	var extra: String = tr("UI_ON_RESERVE") if _on_reserve else tr("UI_RESERVE") % _reserve if _reserve >= 0 else ""
	top.set_status(_status if extra == "" else "%s · %s" % [_status, extra])


static func key_label(key: Key) -> String:
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(key)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key))


## Letters in the order of the class file, or the numbers 1 to 6.
func ability_for_key(key: Key) -> StringName:
	var index: int = ABILITY_KEYS.find(key)
	if index == -1:
		index = key - KEY_1
	return ability_buttons.keys()[index] if index >= 0 and index < ability_buttons.size() else &""


func _show_top(shown: MatchState) -> void:
	var classes: Array[String] = []
	for unit: UnitState in shown.units:
		classes.append(engine.class_of(unit).display_name)
	var burn: int = engine.burn_amount(shown.round_turn + 1)
	top.show_match(shown, classes, _notice(shown, burn), Palette.DANGER if burn > 0 else Palette.SIGIL)
	_show_status()


## About the next shard, or the burn of the Sigil once it is near.
func _notice(shown: MatchState, burn: int) -> String:
	if shown.phase != MatchState.Phase.TURN:
		return ""
	if burn > 0:
		return tr("UI_BURN") % burn
	var beam: Dictionary = shown.board.beam
	if beam.is_empty() and shown.board.shards.size() >= engine.rules.max_shards_on_board:
		return tr("UI_SHARDS_FULL") % engine.rules.max_shards_on_board
	if beam.is_empty():
		return tr("UI_SHARD_BEAM_IN") % _next_beam_turn(shown)
	return tr("UI_SHARD_LANDS") % [tr("SHARD_%s" % beam["type"]), shown.round_turn + 1]


## Beams appear at the start of the second player's turn.
func _next_beam_turn(shown: MatchState) -> int:
	var turn: int = shown.round_turn if shown.active_player == shown.first_player else shown.round_turn + 1
	while not engine.shards.is_beam_turn(turn):
		turn += 1
	return turn


func _hover_ability(ability_id: StringName) -> void:
	_hovered = ability_id
	ability_looked.emit(ability_id)
	_update_cost()
	_show_detail()


## The spell under the mouse, or else the one being aimed: the card stays while the player looks for a target.
func _show_detail() -> void:
	var looked: StringName = _hovered if _hovered != &"" else _selected
	detail.visible = ability_buttons.has(looked)
	if not detail.visible:
		return
	var button: SpellButton = ability_buttons[looked]
	detail.show_spell(button.title, button.key_text, _tags(button),
		EventText.ability_text(column.hero, button.ability), EventText.ability_crit(button.ability, engine.rules, column.boost(&"crit")))
	_place_detail.call_deferred(looked)


func _show_aim() -> void:
	_aim.visible = _spends and ability_buttons.has(_selected)
	if not _aim.visible:
		return
	var button: SpellButton = ability_buttons[_selected]
	_aim.text = tr("UI_AIM_HELP") % [button.key_text, button.title]
	_under_board(_aim)


## Beside the column, at the height of the spell. By its id: the button may be gone by then.
func _place_detail(looked: StringName) -> void:
	if not is_instance_valid(ability_buttons.get(looked)):
		return
	var button: SpellButton = ability_buttons[looked]
	detail.reset_size()
	var x: float = column.position.x - SpellCard.WIDTH - MARGIN if GameSettings.column_right else column.position.x + column.size.x + MARGIN
	detail.position = Vector2(x, clampf(column.position.y + button.position.y, TOP, size.y - detail.size.y - MARGIN))


## Cost, range and turns to wait, each with its color.
func _tags(button: SpellButton) -> Array[Array]:
	var tags: Array[Array] = [[tr("UI_COST") % button.ability.cost, Palette.AP]]
	match button.ability.targeting_type():
		"unit", "tile", "enemy_within", "tile_pair", "own_wall", "free_tile":
			tags.append([tr("EFFECT_range") % [button.ability.min_range(), button.ability.max_range() + column.boost(button.ability.range_boost)], Palette.RANGE])
	if button.wait > 0:
		tags.append([tr("UI_WAIT") % button.wait, Palette.DANGER])
	elif button.ability.cooldown == 1:
		tags.append([tr("UI_ONCE_A_TURN"), Palette.TEXT_DIM])
	elif button.ability.cooldown > 1:
		tags.append([tr("UI_EVERY") % button.ability.cooldown, Palette.TEXT_DIM])
	return tags


func _update_cost() -> void:
	var looked: StringName = _hovered if _hovered != &"" else _selected
	var affordable: bool = _spends and ability_buttons.has(looked) and not ability_buttons[looked].disabled
	column.cost = ability_buttons[looked].ability.cost if affordable else 0
	column.queue_redraw()


func _arrange() -> void:
	column.arrange(size)
	detail.hide()
	var area: Rect2 = board_rect()
	top.arrange(area)
	_under_board(_hint)
	_under_board(_aim)
	var side: Rect2 = side_panel()
	_place(_log_panel, Rect2(side.position.x, side.end.y - LOG_HEIGHT, side.size.x, LOG_HEIGHT))
	_help_panel.position = side.position
	_help_panel.reset_size()
	layout_changed.emit()


func _under_board(line: Label) -> void:
	var area: Rect2 = board_rect()
	line.reset_size()
	line.position = Vector2(area.get_center().x - line.size.x * 0.5, area.end.y - 14.0)


func _place(panel: Control, area: Rect2) -> void:
	panel.position = area.position
	panel.size = area.size


func _build_log() -> void:
	_log_panel = PanelContainer.new()
	_log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_panel.hide()
	add_child(_log_panel)
	# The text grows upwards from the bottom, so the newest lines stay visible.
	var holder: Control = Control.new()
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_panel.add_child(holder)
	_log = Label.new()
	_log.set_anchors_preset(Control.PRESET_FULL_RECT)
	_log.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.add_theme_font_size_override("font_size", 13)
	holder.add_child(_log)


func _build_help() -> void:
	_help_panel = PanelContainer.new()
	_help_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_panel.hide()
	add_child(_help_panel)
	var help: Label = Label.new()
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 13)
	help.custom_minimum_size.x = SIDE_WIDTH - 12.0
	help.text = tr("UI_HELP") % [key_label(KEY_A), key_label(KEY_D)]
	_help_panel.add_child(help)


func _build_detail() -> void:
	detail = SpellCard.new()
	detail.hide()
	add_child(detail)


func _hint_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = LaunchTheme.box(Color(Palette.BACKGROUND, 0.9), Color.TRANSPARENT, 8.0)
	return box


func _label(font_size: int) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)
	return label
