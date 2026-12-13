class_name HeroSpells
extends Control
## The two styles of the hero, then its six spells. The spell under the mouse is explained below.

## Key of the style clicked.
signal style_chosen(key: StringName)

const WIDTH: float = 332.0
const HEIGHT: float = 452.0
const STYLE_HEIGHT: float = 74.0
const ICON: float = 48.0

var rules: RulesDef
var style_buttons: Array[Button] = []
var spell_buttons: Array[SpellButton] = []

var _name: Label
var _cost: Label
var _detail: Label
var _accent: Color


## `styles`: the styles of this hero, `def` is the one chosen.
func show_hero(def: ClassDef, styles: Array[ClassDef], accent: Color) -> void:
	var focused: bool = style_buttons.any(func(button: Button) -> bool: return button.has_focus())
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	style_buttons.clear()
	spell_buttons.clear()
	_accent = accent
	size = Vector2(WIDTH, HEIGHT)
	_heading(tr("LAUNCH_STYLE"), 0.0)
	for i: int in styles.size():
		_style(styles[i], _own_spells(styles[i], styles), styles[i] == def, 30.0 + i * (STYLE_HEIGHT + 8.0))
	if focused:
		style_buttons[styles.find(def)].grab_focus()
	var top: float = 30.0 + styles.size() * (STYLE_HEIGHT + 8.0) + 12.0
	_heading(tr("LAUNCH_SPELLS"), top)
	var own: Array[AbilityDef] = _own_spells(def, styles)
	var step: float = (WIDTH - ICON) / (def.abilities.size() - 1)
	for i: int in def.abilities.size():
		var ability: AbilityDef = def.abilities[i]
		var button: SpellButton = SpellButton.create(def.id, ability, "")
		button.golden = ability in own
		button.tooltip_text = ""
		add_child(button)
		button.place(Vector2(i * step, top + 32.0), ICON, ICON)
		button.mouse_entered.connect(_show_detail.bind(def, ability))
		button.pressed.connect(_show_detail.bind(def, ability))
		spell_buttons.append(button)
	_build_detail(top + 32.0 + ICON + 12.0)
	_show_detail(def, own[0] if not own.is_empty() else def.abilities[1])


## Spells that only this style has.
static func _own_spells(def: ClassDef, styles: Array[ClassDef]) -> Array[AbilityDef]:
	var own: Array[AbilityDef] = []
	for ability: AbilityDef in def.abilities:
		if not styles.all(func(style: ClassDef) -> bool: return ability in style.abilities):
			own.append(ability)
	return own


func _heading(text: String, y: float) -> void:
	var label: Label = LaunchTheme.label(text, 18, LaunchTheme.GOLD, true)
	label.position.y = y
	add_child(label)


func _style(def: ClassDef, own: Array[AbilityDef], chosen: bool, y: float) -> void:
	var button: Button = Button.new()
	button.toggle_mode = true
	button.button_pressed = chosen
	button.tooltip_text = tr("LAUNCH_STYLE_HELP")
	button.position.y = y
	button.size = Vector2(WIDTH, STYLE_HEIGHT)
	if chosen:
		var lit: StyleBoxFlat = LaunchTheme.box(LaunchTheme.NIGHT.lerp(_accent, 0.3), _accent.lightened(0.25))
		lit.set_border_width_all(2)
		lit.shadow_color = Color(_accent, 0.3)
		lit.shadow_size = 8
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, lit)
	button.pressed.connect(func() -> void: style_chosen.emit(def.key))
	add_child(button)
	style_buttons.append(button)
	button.draw.connect(func() -> void:
		LaunchTheme.draw_diamond(button, Vector2(21, 21), 6.0, _accent if chosen else Color(1, 1, 1, 0.18)))
	var title: Label = LaunchTheme.label(EventText.style_name(def), 19, LaunchTheme.IVORY if chosen else LaunchTheme.MIST, true)
	title.position = Vector2(36, 10)
	button.add_child(title)
	var idea: Label = LaunchTheme.label(tr("STYLE_TEXT_%s_%s" % [def.id, def.style]), 13, LaunchTheme.IVORY if chosen else LaunchTheme.MIST)
	idea.position = Vector2(14, 38)
	idea.size = Vector2(WIDTH - 118.0, 30)
	button.add_child(idea)
	for i: int in own.size():
		var icon: TextureRect = TextureRect.new()
		icon.texture = load(SpellButton.FOLDER % [def.id, own[i].id])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(WIDTH - 92.0 + i * 42.0, 19)
		icon.size = Vector2(36, 36)
		icon.modulate.a = 1.0 if chosen else 0.6
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)


func _build_detail(y: float) -> void:
	_name = LaunchTheme.label("", 17, LaunchTheme.IVORY, true)
	_name.position.y = y
	add_child(_name)
	_cost = LaunchTheme.label("", 13, Palette.AP)
	_cost.position = Vector2(0, y + 4.0)
	_cost.size = Vector2(WIDTH, 20)
	_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_cost)
	_detail = LaunchTheme.label("", 14, LaunchTheme.IVORY)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.position.y = y + 27.0
	_detail.size = Vector2(WIDTH, 90)
	add_child(_detail)


func _show_detail(def: ClassDef, ability: AbilityDef) -> void:
	_name.text = EventText.ability_name(def.id, ability.id)
	_cost.text = tr("UI_COST") % ability.cost
	if ability.cooldown > 0:
		_cost.text += " · " + tr("LAUNCH_COOLDOWN") % ability.cooldown
	_detail.text = EventText.ability_detail(def.id, ability, rules)
