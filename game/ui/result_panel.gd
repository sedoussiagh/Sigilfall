class_name ResultPanel
extends PanelContainer
## End of the match: who won and by how much, what each player did, how this compares
## with the earlier matches of the same hero, then a rematch (with another hero if wanted) or the menu.

signal rematch_pressed
signal menu_pressed

const WIDTH: float = 430.0
const MARGIN: float = 48.0
## Longest bar of the report, for the spell that did the most damage.
const BAR: float = 130.0

var rematch: Button
## Per player: the hero for the rematch, or null for a player this window doesn't choose for.
var pickers: Array[OptionButton] = [null, null]

var _title: Label
var _line: Label
## How many HP the winner had left.
var _gap: Label
## Damage per spell and the averages of this hero.
var _report: VBoxContainer
var _table: GridContainer


## Without a rematch after a replay. `heroes`: the hero of each player now, null for a player
## whose hero can't be changed here.
func setup(can_rematch: bool, data: GameData = null, heroes: Array = [null, null]) -> void:
	theme = LaunchTheme.create()
	add_theme_stylebox_override("panel", LaunchTheme.box(Color(LaunchTheme.NIGHT, 0.93), LaunchTheme.GOLD, 24.0, 14))
	custom_minimum_size.x = WIDTH
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 8)
	add_child(lines)
	_title = LaunchTheme.label("", 32, LaunchTheme.GOLD, true)
	_line = LaunchTheme.label("", 16, LaunchTheme.IVORY)
	_gap = LaunchTheme.label("", 17, LaunchTheme.GOLD)
	for label: Label in [_title, _line, _gap]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(label)
	_table = GridContainer.new()
	_table.columns = 3
	_table.add_theme_constant_override("h_separation", 12)
	_table.add_theme_constant_override("v_separation", 2)
	lines.add_child(_table)
	_report = VBoxContainer.new()
	_report.add_theme_constant_override("separation", 1)
	lines.add_child(_report)
	if can_rematch:
		for player: int in 2:
			if data != null and heroes[player] != null:
				pickers[player] = _picker(lines, data, heroes[player], player, heroes[0] != null and heroes[1] != null)
		rematch = _button(lines, "UI_REMATCH", rematch_pressed)
		LaunchTheme.make_primary(rematch, LaunchTheme.GOLD)
	_button(lines, "UI_MENU", menu_pressed)
	hide()


## The hero chosen for the rematch, or the one played if nothing changed.
func hero_for(player: int) -> StringName:
	var picker: OptionButton = pickers[player]
	if picker == null or picker.selected < 0:
		return &""
	return StringName(picker.get_item_metadata(picker.selected))


## `viewer`: the player of this window, or -1 when both are watched.
## `averages`: from HeroRecords for the hero of the report, before this match.
func show_winner(state: MatchState, stats: MatchStats, viewer: int, data: GameData = null, averages: Dictionary = {}) -> void:
	var winner: String = EventText.player_name(state.winner)
	if viewer == -1:
		_title.text = tr("UI_VICTORY_OF") % winner
	else:
		_title.text = tr("UI_VICTORY" if viewer == state.winner else "UI_DEFEAT")
		if viewer != state.winner:
			_title.add_theme_color_override("font_color", LaunchTheme.MIST)
	_line.text = tr("UI_RESULT_LINE") % [winner, state.score[state.winner], state.score[1 - state.winner], stats.turns]
	_gap.text = gap_text(state, viewer)
	_fill(state, stats)
	if data != null:
		_fill_report(state, stats, viewer if viewer != -1 else state.winner, viewer != -1, data, averages)
	_open()


## How close the match was: the HP the winner had left.
static func gap_text(state: MatchState, viewer: int) -> String:
	var left: int = state.units[state.winner].hp
	if viewer == -1:
		return EventText.translate("UI_GAP_WATCHED") % [EventText.player_name(state.winner), left]
	return EventText.translate("UI_GAP_WON" if viewer == state.winner else "UI_GAP_LOST") % left



## The match stopped before its end.
func show_reason(text: String) -> void:
	_title.text = text
	_title.add_theme_font_size_override("font_size", 22)
	_line.hide()
	_gap.hide()
	_table.hide()
	_report.hide()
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


func _fill_report(state: MatchState, stats: MatchStats, player: int, mine: bool, data: GameData, averages: Dictionary) -> void:
	for child: Node in _report.get_children():
		child.queue_free()
	var unit: UnitState = state.units[player]
	var def: ClassDef = data.heroes.get(unit.hero)
	var accent: Color = LaunchTheme.ACCENTS.get(unit.class_id, LaunchTheme.IVORY)
	var head: String = tr("UI_REPORT_MINE") if mine else tr("UI_REPORT_OF") % EventText.player_name(player)
	_report.add_child(LaunchTheme.label(head, 18, LaunchTheme.GOLD, true))
	# Spells first, by damage; the rest (scenery, burns...) on one line at the end.
	var rows: Array[Array] = []
	var other: int = 0
	for source: StringName in stats.spells[player]:
		var amount: int = stats.spells[player][source]
		if def != null and def.ability(source) != null:
			rows.append([EventText.ability_name(unit.class_id, source), amount])
		else:
			other += amount
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if other > 0:
		rows.append([tr("UI_REPORT_OTHER"), other])
	if rows.is_empty():
		_report.add_child(LaunchTheme.label(tr("UI_REPORT_NO_DAMAGE"), 14, LaunchTheme.MIST))
	var most: int = rows[0][1] if not rows.is_empty() else 1
	for row: Array in rows:
		_report.add_child(_bar(row[0], row[1], float(row[1]) / most, accent))
	var compare: GridContainer = GridContainer.new()
	compare.columns = 3
	compare.add_theme_constant_override("h_separation", 12)
	_report.add_child(compare)
	var values: Dictionary = {"dealt": stats.dealt[player], "best_turn": stats.best_turn[player], "shards": stats.players[player]["shards"]}
	for key: String in HeroRecords.KEYS:
		var name_label: Label = LaunchTheme.label(tr("REPORT_%s" % key), 15, LaunchTheme.MIST)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		compare.add_child(name_label)
		compare.add_child(LaunchTheme.label(str(values[key]), 17, LaunchTheme.IVORY))
		compare.add_child(_versus(values[key], averages.get(key, -1.0)))
	if mine and averages.is_empty():
		_report.add_child(LaunchTheme.label(tr("UI_REPORT_FIRST"), 14, LaunchTheme.MIST))
	elif mine:
		_report.add_child(LaunchTheme.label(tr("UI_REPORT_MATCHES") % averages["matches"], 13, LaunchTheme.MIST))


## Shape and color: up, down or level with the average.
func _versus(value: int, average: float) -> Label:
	if average < 0.0:
		return LaunchTheme.label("", 14, LaunchTheme.MIST)
	var shown: String = str(snappedf(average, 0.1)).trim_suffix(".0")
	var text: String = tr("UI_REPORT_AVERAGE") % shown
	if value > average + 0.05:
		return LaunchTheme.label("▲ " + text, 14, LaunchTheme.GOLD)
	if value < average - 0.05:
		return LaunchTheme.label("▼ " + text, 14, LaunchTheme.MIST)
	return LaunchTheme.label("= " + text, 14, LaunchTheme.IVORY)


func _bar(text: String, amount: int, share: float, accent: Color) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label: Label = LaunchTheme.label(text, 14, LaunchTheme.IVORY)
	name_label.custom_minimum_size.x = 150
	name_label.clip_text = true
	row.add_child(name_label)
	var bar: ColorRect = ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(maxf(3.0, BAR * share), 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	row.add_child(LaunchTheme.label(str(amount), 14, LaunchTheme.GOLD))
	return row


## Every playable hero in each style, the one played first.
func _picker(lines: VBoxContainer, data: GameData, played: StringName, player: int, both: bool) -> OptionButton:
	var title: String = tr("UI_REMATCH_HERO_OF") % EventText.player_name(player) if both else tr("UI_REMATCH_HERO")
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	lines.add_child(row)
	var label: Label = LaunchTheme.label(title, 14, LaunchTheme.MIST)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 120
	row.add_child(label)
	var picker: OptionButton = OptionButton.new()
	picker.focus_mode = Control.FOCUS_NONE
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.custom_minimum_size.y = 36
	var keys: Array = data.heroes.keys()
	keys.sort()
	for key: StringName in keys:
		var def: ClassDef = data.heroes[key]
		if not AbilityResolver.supports(def):
			continue
		var text: String = def.display_name
		if data.styles_of(def.id).size() > 1:
			text = "%s — %s" % [def.display_name, EventText.style_name(def)]
		picker.add_item(text)
		picker.set_item_metadata(picker.item_count - 1, String(key))
		if key == played:
			picker.select(picker.item_count - 1)
	row.add_child(picker)
	return picker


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
	button.custom_minimum_size.y = 40
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: pressed.emit())
	lines.add_child(button)
	return button
