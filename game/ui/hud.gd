class_name Hud
extends Control
## Everything around the board. Emits what the player asks for; decides nothing.

signal ability_pressed(ability_id: StringName)
signal end_turn_pressed
signal menu_pressed

const LOG_LINES: int = 20
const SIDE_WIDTH: float = 240.0
const MARGIN: float = 10.0
const TOP: float = 60.0
const BOTTOM: float = 96.0
const PANEL_HEIGHT: float = 300.0
const BUTTON_HEIGHT: float = 74.0
const LOW_TIME: float = 5.0
## Physical keys, so the layout is the same on QWERTY and AZERTY.
## One per ability, in the order of the class file: basic, three spells, mobility, ultimate.
const ABILITY_KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_S, KEY_SPACE, KEY_R]
const ABILITY_WIDTH: float = 142.0

var engine: GameEngine
## Whose spells are shown. -1 = those of the active player.
var local_player: int = -1
var panels: Array[PlayerPanel] = []
var title: Label
var clock_label: Label
var notice: Label
var end_button: Button
## What the ability under the mouse, or being aimed, does.
var detail: Label
var ability_buttons: Dictionary[StringName, Button] = {}

var _keys: Dictionary[StringName, Array] = {}
var _captions: Dictionary[StringName, Array] = {}
var _buttons_for: StringName
var _points: ActionPoints
var _detail_shade: ColorRect
var _selected: StringName
## This window's player is choosing a start tile.
var _choosing: bool = false
var _ability_bar: HBoxContainer
var _log_panel: PanelContainer
var _log: Label
var _log_lines: Array[String] = []


func setup(game_engine: GameEngine, mine: int = -1) -> void:
	engine = game_engine
	local_player = mine
	# Clicks beside the panels go to the board behind.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for player: int in 2:
		var panel: PlayerPanel = PlayerPanel.new()
		panel.player = player
		panel.engine = engine
		panel.size = Vector2(SIDE_WIDTH, PANEL_HEIGHT)
		panel.position = Vector2(MARGIN if player == maxi(0, local_player) else size.x - SIDE_WIDTH - MARGIN, TOP)
		add_child(panel)
		panels.append(panel)
	_build_shade(Rect2(0, 0, size.x, TOP - 4.0))
	title = _label(Vector2(0, 4), Vector2(size.x, 28), 20)
	clock_label = _label(Vector2(0, 31), Vector2(size.x, 24), 17)
	_build_log()
	_build_side_info()
	_build_bar()


func board_rect() -> Rect2:
	var left: float = SIDE_WIDTH + MARGIN * 2.0
	return Rect2(left, TOP, size.x - left * 2.0, size.y - TOP - BOTTOM)


## This window's player and the log. The debug panel covers it.
func left_column() -> Rect2:
	return Rect2(MARGIN, TOP, SIDE_WIDTH, size.y - TOP - BOTTOM)


func add_log(text: String) -> void:
	_log_lines.append(text)
	if _log_lines.size() > LOG_LINES:
		_log_lines.pop_front()
	_log.text = "\n".join(_log_lines)


func toggle_log() -> void:
	_log_panel.visible = not _log_panel.visible


## `selected` is the ability being aimed, or an empty name.
func update(shown: MatchState, playable: bool, selected: StringName) -> void:
	for panel: PlayerPanel in panels:
		panel.update(shown)
	var who: String = EventText.player_name(shown.active_player)
	var picking: bool = shown.phase == MatchState.Phase.SPAWN_PICK
	title.text = "%s   |   %s   |   %s   |   %s" % [
		tr("UI_ROUND") % shown.round_index, tr("UI_SCORE") % shown.score, tr("UI_TURN") % shown.round_turn,
		tr("UI_TO_PLAY" if not picking else "UI_PICK_SPAWN" if playable else "UI_THEY_PICK_SPAWN") % who]
	title.add_theme_color_override("font_color", Palette.PLAYERS[shown.active_player].lightened(0.3))
	_update_notice(shown)
	var mine: UnitState = shown.active_unit() if local_player == -1 else shown.units[local_player]
	var aimed: AbilityDef = engine.class_of(mine).ability(selected)
	if mine == shown.active_unit():
		_points.show_points(shown.ap, aimed.cost if aimed != null else 0, shown.move_left)
	else:
		_points.show_points(engine.ap_next_turn(mine), 0, engine.move_next_turn(mine))
	_update_abilities(shown, mine, playable, selected)
	if selected != _selected or _choosing != (picking and playable):
		_choosing = picking and playable
		_selected = selected
		_show_detail(selected)
	end_button.text = tr("UI_READY" if picking else "UI_END_TURN")
	end_button.disabled = not playable


func show_clock(clock: TurnClock, player: int) -> void:
	clock_label.text = tr("UI_CLOCK") % [ceili(clock.turn_left), ceili(clock.reserves[player])]
	clock_label.add_theme_color_override("font_color", Palette.DANGER if clock.turn_left <= LOW_TIME else Palette.TEXT)


static func key_label(key: Key) -> String:
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(key)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key))


func ability_for_key(key: Key) -> StringName:
	for id: StringName in _keys:
		if key in _keys[id]:
			return id
	return &""


func _update_notice(shown: MatchState) -> void:
	notice.text = ""
	if shown.phase != MatchState.Phase.TURN:
		return
	var beam: Dictionary = shown.board.beam
	if beam.is_empty() and shown.board.shards.size() >= engine.rules.max_shards_on_board:
		notice.text = tr("UI_SHARDS_FULL") % engine.rules.max_shards_on_board
	elif beam.is_empty():
		notice.text = tr("UI_SHARD_BEAM_IN") % _next_beam_turn(shown)
	else:
		notice.text = tr("UI_SHARD_LANDS") % [tr("SHARD_%s" % beam["type"]), shown.round_turn + 1]
	var burn: int = engine.burn_amount(shown.round_turn + 1)
	if burn > 0:
		notice.text += "\n" + tr("UI_BURN") % burn
	notice.add_theme_color_override("font_color", Palette.DANGER if burn > 0 else Palette.SIGIL)


## Beams appear at the start of the second player's turn.
func _next_beam_turn(shown: MatchState) -> int:
	var turn: int = shown.round_turn if shown.active_player == shown.first_player else shown.round_turn + 1
	while not engine.shards.is_beam_turn(turn):
		turn += 1
	return turn


func _update_abilities(shown: MatchState, unit: UnitState, playable: bool, selected: StringName) -> void:
	if _buttons_for != unit.class_id:
		_create_ability_buttons(unit)
	for id: StringName in ability_buttons:
		var button: Button = ability_buttons[id]
		var what: String = _captions[id][2]
		if unit.cooldowns[id] > 0:
			what = tr("UI_WAIT") % unit.cooldowns[id]
		button.text = "%s\n%s · %s" % [_captions[id][0], _captions[id][1], what]
		button.disabled = not playable or engine.why_unusable(shown, unit.player, id) != GameEngine.OK
		button.set_pressed_no_signal(id == selected)


func _create_ability_buttons(unit: UnitState) -> void:
	for button: Button in ability_buttons.values():
		_ability_bar.remove_child(button)
		button.queue_free()
	ability_buttons.clear()
	_keys.clear()
	_captions.clear()
	_buttons_for = unit.class_id
	var abilities: Array[AbilityDef] = engine.class_of(unit).abilities
	for i: int in abilities.size():
		_add_ability_button(unit, abilities[i], [ABILITY_KEYS[i], (KEY_1 + i) as Key])


func _add_ability_button(unit: UnitState, ability: AbilityDef, keys: Array[Key]) -> void:
	var key_text: String = tr("UI_SPACE") if keys[0] == KEY_SPACE else key_label(keys[0])
	_keys[ability.id] = keys
	_captions[ability.id] = [
		"[%s] %s" % [key_text, EventText.ability_name(unit.class_id, ability.id)],
		tr("UI_COST") % ability.cost, _summary(ability)]
	var button: Button = _button("", ABILITY_WIDTH)
	button.toggle_mode = true
	button.pressed.connect(func() -> void: ability_pressed.emit(ability.id))
	button.mouse_entered.connect(_show_detail.bind(ability.id))
	button.mouse_exited.connect(func() -> void: _show_detail(_selected))
	if ability.kind == &"ultimate":
		button.add_theme_color_override("font_color", Palette.SIGIL)
	_ability_bar.add_child(button)
	ability_buttons[ability.id] = button


func _show_detail(ability_id: StringName) -> void:
	detail.visible = ability_id != &"" or _choosing
	_detail_shade.visible = detail.visible
	if ability_id == &"":
		detail.text = tr("UI_SPAWN_HELP")
	else:
		detail.text = EventText.ability_detail(_buttons_for, engine.data.classes[_buttons_for].ability(ability_id), engine.rules)


## Short text built from the data, so it never disagrees with the rules.
func _summary(ability: AbilityDef) -> String:
	var parts: Array[String] = []
	for effect: Dictionary in ability.effects:
		match effect["op"]:
			"damage", "damage_line", "shatter_wall": parts.append(tr("EFFECT_damage") % EventText.numbers(effect["amount"][0], effect["amount"][1]))
			"shield": parts.append(tr("EFFECT_shield") % effect["amount"])
			"push": parts.append(tr("EFFECT_push") % effect["tiles"])
			"pull": parts.append(tr("EFFECT_pull"))
			"ignite": parts.append(tr("EFFECT_fire"))
			"mark_strike": parts.append(tr("EFFECT_strike") % EventText.numbers(effect["amount"][0], effect["amount"][1]))
			"slide": parts.append(tr("EFFECT_slide"))
			"teleport": parts.append(tr("EFFECT_teleport") % ability.max_range())
			"swap_shadow": parts.append(tr("EFFECT_swap"))
			"raise_wall": parts.append(tr("EFFECT_wall") % effect["duration"])
			"create_smoke": parts.append(tr("EFFECT_smoke") % effect["duration"])
			"dash_to_target": parts.append(tr("EFFECT_dash") % ability.max_range())
	match ability.targeting_type():
		"unit", "tile", "enemy_within", "tile_pair", "own_wall":
			if ability.max_range() > 1:
				parts.append(tr("EFFECT_range") % [ability.min_range(), ability.max_range()])
		"direction":
			if not ability.has_op("slide"):
				parts.append(tr("EFFECT_line") % ability.targeting["length"])
	return ", ".join(parts)


func _build_log() -> void:
	_log_panel = PanelContainer.new()
	_log_panel.position = Vector2(MARGIN, TOP + PANEL_HEIGHT + MARGIN)
	_log_panel.size = Vector2(SIDE_WIDTH, size.y - TOP - PANEL_HEIGHT - BOTTOM - MARGIN)
	_log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


## Dark strip that keeps texts readable over the board, and stops clicks from reaching it.
func _build_shade(area: Rect2) -> ColorRect:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Palette.BACKGROUND, 0.85)
	shade.position = area.position
	shade.size = area.size
	add_child(shade)
	return shade


func _build_side_info() -> void:
	var at: Vector2 = Vector2(size.x - SIDE_WIDTH - MARGIN, TOP + PANEL_HEIGHT + MARGIN)
	_build_shade(Rect2(at - Vector2(6, 0), Vector2(SIDE_WIDTH + 12.0, size.y - BOTTOM - at.y)))
	notice = _label(at, Vector2(SIDE_WIDTH, 70), 15)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var help: Label = _label(at + Vector2(0, 104), Vector2(SIDE_WIDTH, 130), 13)
	help.add_theme_constant_override("line_spacing", 0)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	help.add_theme_color_override("font_color", Palette.TEXT_DIM)
	help.text = tr("UI_HELP") % [key_label(KEY_A), key_label(KEY_D)]


func _build_bar() -> void:
	_build_shade(Rect2(0, size.y - BOTTOM + 4.0, size.x, BOTTOM))
	var bar: HBoxContainer = _row()
	bar.position = Vector2(MARGIN, size.y - BOTTOM + 12.0)
	bar.size = Vector2(size.x - MARGIN * 2.0, BUTTON_HEIGHT)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(bar)
	var line: Rect2 = Rect2(board_rect().position.x, size.y - BOTTOM - 46.0, board_rect().size.x, 44.0)
	_detail_shade = _build_shade(line)
	_detail_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail = _label(line.position + Vector2(10, 1), line.size - Vector2(20, 2), 14)
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_show_detail(&"")
	var menu: Button = _button(tr("UI_MENU"), 70.0)
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	bar.add_child(menu)
	_points = ActionPoints.new()
	_points.custom_minimum_size = Vector2(120, BUTTON_HEIGHT)
	_points.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_points)
	_ability_bar = _row()
	bar.add_child(_ability_bar)
	end_button = _button(tr("UI_END_TURN"), 90.0)
	end_button.pressed.connect(func() -> void: end_turn_pressed.emit())
	bar.add_child(end_button)


func _row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _button(text: String, width: float) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, BUTTON_HEIGHT)
	button.focus_mode = Control.FOCUS_NONE
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", 13)
	return button


func _label(at: Vector2, label_size: Vector2, font_size: int) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.size = label_size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)
	return label
