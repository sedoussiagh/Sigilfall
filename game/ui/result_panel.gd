class_name ResultPanel
extends PanelContainer
## End of the match: who won, what each player did, rematch or menu.

signal rematch_pressed
signal menu_pressed

const WIDTH: float = 430.0
const MARGIN: float = 48.0

var rematch: Button

var _title: Label
var _line: Label
var _table: GridContainer


## Without a rematch after a replay.
func setup(can_rematch: bool) -> void:
	theme = LaunchTheme.create()
	add_theme_stylebox_override("panel", LaunchTheme.box(Color(LaunchTheme.NIGHT, 0.93), LaunchTheme.GOLD, 24.0, 14))
	custom_minimum_size.x = WIDTH
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 14)
	add_child(lines)
	_title = LaunchTheme.label("", 38, LaunchTheme.GOLD, true)
	_line = LaunchTheme.label("", 16, LaunchTheme.IVORY)
	for label: Label in [_title, _line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(label)
	_table = GridContainer.new()
	_table.columns = 3
	_table.add_theme_constant_override("h_separation", 12)
	_table.add_theme_constant_override("v_separation", 8)
	lines.add_child(_table)
	if can_rematch:
		rematch = _button(lines, "UI_REMATCH", rematch_pressed)
		LaunchTheme.make_primary(rematch, LaunchTheme.GOLD)
	_button(lines, "UI_MENU", menu_pressed)
	hide()


## `viewer`: the player of this window, or -1 when both are watched.
func show_winner(state: MatchState, stats: MatchStats, viewer: int) -> void:
	var winner: String = EventText.player_name(state.winner)
	if viewer == -1:
		_title.text = tr("UI_VICTORY_OF") % winner
	else:
		_title.text = tr("UI_VICTORY" if viewer == state.winner else "UI_DEFEAT")
		if viewer != state.winner:
			_title.add_theme_color_override("font_color", LaunchTheme.MIST)
	_line.text = tr("UI_RESULT_LINE") % [winner, state.score[state.winner], state.score[1 - state.winner], stats.turns]
	_fill(state, stats)
	_open()


## The match stopped before its end.
func show_reason(text: String) -> void:
	_title.text = text
	_title.add_theme_font_size_override("font_size", 22)
	_line.hide()
	_table.hide()
	if rematch != null:
		rematch.hide()
	_open()


func _open() -> void:
	show()
	reset_size()
	var view: Vector2 = get_parent_control().size
	position = Vector2(view.x - size.x - MARGIN, (view.y - size.y) * 0.5).floor()
	if GameSettings.reduce_motion or GameSettings.time_scale() <= 0.0:
		return
	modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.35)
	tween.tween_property(self, "position:x", position.x, 0.45).from(position.x + 60.0)


func _fill(state: MatchState, stats: MatchStats) -> void:
	for child: Node in _table.get_children():
		child.queue_free()
	_cell("", LaunchTheme.MIST, 15)
	for player: int in 2:
		_cell(EventText.player_name(player), LaunchTheme.ACCENTS.get(state.units[player].class_id, LaunchTheme.IVORY), 16)
	for key: String in MatchStats.ROWS:
		_cell(tr("STAT_%s" % key), LaunchTheme.MIST, 15)
		var values: Array = [stats.players[0][key], stats.players[1][key]]
		for player: int in 2:
			# Taking less damage is better; for the rest, more is.
			var ahead: bool = values[player] < values[1 - player] if key == "taken" else values[player] > values[1 - player]
			_cell(str(values[player]), LaunchTheme.GOLD if ahead else LaunchTheme.IVORY, 18)


func _cell(text: String, color: Color, font_size: int) -> void:
	var label: Label = LaunchTheme.label(text, font_size, color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _table.get_child_count() % _table.columns != 0:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = _table.get_child_count() > 0 and _table.get_child_count() < _table.columns
	_table.add_child(label)


func _button(lines: VBoxContainer, key: String, pressed: Signal) -> Button:
	var button: Button = Button.new()
	button.text = tr(key)
	button.custom_minimum_size.y = 46
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: pressed.emit())
	lines.add_child(button)
	return button
