class_name BoonPanel
extends PanelContainer
## Between two rounds: three bonuses, one to keep. Also shown while the other player chooses.

signal picked(boon_id: StringName)

const CARD: Vector2 = Vector2(216, 190)
const ICON: float = 64.0
## Bonuses of one hero show the spell they change. The others have their own picture.
const SPELLS: Dictionary[StringName, String] = {
	&"lasting_embers": "pyra_fireball", &"shielding_dash": "pyra_flame_dash", &"brutal_impact": "kael_shield_bash",
	&"long_chain": "kael_chain_hook", &"thick_ice": "warden_frozen_wall", &"biting_cold": "warden_basic",
	&"lasting_shadow": "shade_shadow_step", &"dense_smoke": "shade_smoke_bomb"}

var data: GameData
var cards: Array[Button] = []

var _title: Label
var _other: Label
var _time: Label
var _row: HBoxContainer


static func icon_path(id: StringName) -> String:
	return "res://assets/icons/spells/%s.svg" % SPELLS[id] if SPELLS.has(id) else "res://assets/icons/boons/%s.svg" % id


func setup(game_data: GameData) -> void:
	data = game_data
	theme = LaunchTheme.create()
	add_theme_stylebox_override("panel", LaunchTheme.box(Color(LaunchTheme.NIGHT, 0.96), LaunchTheme.GOLD, 20.0, 14))
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 12)
	add_child(lines)
	_title = LaunchTheme.label("", 26, LaunchTheme.GOLD, true)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 12)
	_other = LaunchTheme.label("", 15, LaunchTheme.IVORY)
	_time = LaunchTheme.label("", 15, LaunchTheme.MIST)
	for line: Control in [_title, _row, _other, _time]:
		lines.add_child(line)
		if line is Label:
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hide()


## `viewer` is the player whose bonuses are shown. Centered in `area`.
func show_choice(state: MatchState, viewer: int, area: Rect2) -> void:
	var mine: bool = state.active_player == viewer
	var other: String = EventText.player_name(1 - viewer)
	_title.text = tr("BOON_CHOOSE") if mine else tr("BOON_THEY_CHOOSE") % other
	# The winner of the round chooses last, and sees what the loser took.
	var seen: bool = mine and viewer == state.first_player
	_other.text = tr("BOON_THEY_TOOK") % [other, EventText.boon(state.boons[1 - viewer].back())] if seen else tr("BOON_KEPT")
	for card: Button in cards:
		_row.remove_child(card)
		card.queue_free()
	cards.clear()
	for id: StringName in state.offers[viewer]:
		var card: Button = _card(id, cards.size() + 1)
		card.disabled = not mine
		# Already chosen: the others fade.
		if not mine and state.active_player == state.first_player:
			card.modulate.a = 1.0 if id == state.boons[viewer].back() else 0.35
		_row.add_child(card)
		cards.append(card)
	_time.text = ""
	show()
	reset_size()
	position = (area.get_center() - size * 0.5).floor()


func show_time(seconds: float) -> void:
	_time.text = tr("BOON_TIME") % ceili(seconds)


func _card(id: StringName, number: int) -> Button:
	var card: Button = Button.new()
	card.custom_minimum_size = CARD
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(func() -> void: picked.emit(id))
	var lines: VBoxContainer = VBoxContainer.new()
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(lines)
	var picture: TextureRect = TextureRect.new()
	picture.texture = load(icon_path(id))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(ICON, ICON)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(picture)
	var color: Color = LaunchTheme.ACCENTS.get(data.boons[id].class_id, LaunchTheme.IVORY)
	for line: Label in [
			LaunchTheme.label("%d · %s" % [number, EventText.boon(id)], 18, color, true),
			LaunchTheme.label(EventText.boon_detail(id), 14, LaunchTheme.IVORY)]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(line)
	return card
