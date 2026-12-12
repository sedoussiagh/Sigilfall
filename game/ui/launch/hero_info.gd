class_name HeroInfo
extends PanelContainer
## Who the hero is: specialty, description, strengths, and the six spells read from the game data.

## Key of the style clicked.
signal style_chosen(key: StringName)

const WIDTH: float = 330.0
const PIPS: int = 5
## Strengths out of 5: power, defense, mobility, difficulty. For the player, not used by the rules.
const PROFILE: Dictionary[StringName, Array] = {&"pyra": [5, 2, 4, 4], &"kael": [4, 5, 2, 2],
	&"warden": [3, 4, 3, 3], &"shade": [4, 2, 5, 5]}

var rules: RulesDef
var _box: VBoxContainer
var _detail: Label


## `styles`: the two styles of this hero, `def` is the one chosen.
func show_hero(def: ClassDef, styles: Array[ClassDef], accent: Color) -> void:
	custom_minimum_size.x = WIDTH
	if _box != null:
		remove_child(_box)
		_box.queue_free()
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)
	_box.add_child(LaunchTheme.label(def.display_name.to_upper(), 40, accent.lightened(0.2), true))
	_box.add_child(LaunchTheme.label(tr("HERO_%s_role" % def.id), 17, LaunchTheme.GOLD, true))
	var story: Label = LaunchTheme.label(tr("HERO_%s_story" % def.id), 15, LaunchTheme.IVORY)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(story)
	_box.add_child(_gap(4))
	var profile: Array = PROFILE.get(def.id, [3, 3, 3, 3])
	for i: int in profile.size():
		_box.add_child(_strength(tr("HERO_STAT_%d" % i), profile[i], accent))
	_box.add_child(_gap(2))
	_box.add_child(LaunchTheme.label(tr("LAUNCH_STYLE"), 17, LaunchTheme.GOLD, true))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for style: ClassDef in styles:
		row.add_child(_style(style, style == def, accent))
	_box.add_child(row)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for ability: AbilityDef in def.abilities:
		grid.add_child(_spell(def, ability, accent, not styles.all(func(style: ClassDef) -> bool: return ability in style.abilities)))
	_box.add_child(grid)
	_detail = LaunchTheme.label("", 13, LaunchTheme.MIST)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(WIDTH - 36.0, 92)
	_box.add_child(_detail)
	_show_detail(def, def.abilities[0])


func _style(def: ClassDef, chosen: bool, accent: Color) -> Button:
	var button: Button = Button.new()
	button.text = EventText.style_name(def)
	button.toggle_mode = true
	button.button_pressed = chosen
	button.tooltip_text = tr("LAUNCH_STYLE_HELP")
	button.custom_minimum_size = Vector2((WIDTH - 44.0) * 0.5, 34)
	button.add_theme_font_size_override("font_size", 15)
	if chosen:
		LaunchTheme.make_primary(button, accent)
	button.pressed.connect(func() -> void: style_chosen.emit(def.key))
	return button


## `own`: only this style has it.
func _spell(def: ClassDef, ability: AbilityDef, accent: Color, own: bool) -> Button:
	var button: Button = Button.new()
	button.text = "%s  %d" % [EventText.ability_name(def.id, ability.id), ability.cost]
	button.custom_minimum_size = Vector2((WIDTH - 44.0) * 0.5, 30)
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", LaunchTheme.GOLD if own else accent.lightened(0.35) if ability.kind == &"ultimate" else LaunchTheme.IVORY)
	button.mouse_entered.connect(_show_detail.bind(def, ability))
	button.pressed.connect(_show_detail.bind(def, ability))
	return button


func _show_detail(def: ClassDef, ability: AbilityDef) -> void:
	_detail.text = "%s — %s\n%s" % [
		EventText.ability_name(def.id, ability.id), tr("UI_COST") % ability.cost, EventText.ability_detail(def.id, ability, rules)]


func _strength(title: String, value: int, accent: Color) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var text: Label = LaunchTheme.label(title, 14, LaunchTheme.MIST)
	text.custom_minimum_size.x = 92
	row.add_child(text)
	for i: int in PIPS:
		var pip: Panel = Panel.new()
		pip.custom_minimum_size = Vector2(34, 7)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.add_theme_stylebox_override("panel", LaunchTheme.box(accent if i < value else Color(1, 1, 1, 0.1), Color.TRANSPARENT, 0.0, 2))
		row.add_child(pip)
	return row


func _gap(height: float) -> Control:
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = height
	return gap
