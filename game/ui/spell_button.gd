class_name SpellButton
extends Button
## One spell of the column: icon, key, cost in AP, turns to wait, and its name when there is room.
## Being aimed, it turns gold with a dark icon and a shadow.

const FOLDER: String = "res://assets/icons/spells/%s_%s.svg"
const CORNER: int = 7
const DARK: Color = Color("2a1a05")
const CHOSEN: Color = Color("ffcf5a")
const NAME_SIZE: int = 12

var ability: AbilityDef
var title: String
var key_text: String
## Turns before the spell is ready.
var wait: int = 0
var show_name: bool = false:
	set(value):
		show_name = value
		queue_redraw()

var _icon: Texture2D
## Side of the square with the icon; the name is under it.
var _side: float


static func create(hero: StringName, def: AbilityDef, key: String) -> SpellButton:
	var button: SpellButton = SpellButton.new()
	button.ability = def
	button.title = EventText.ability_name(hero, def.id)
	button.key_text = key
	button._icon = load(FOLDER % [hero, def.id])
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return button


func place(at: Vector2, side: float, width: float) -> void:
	_side = side
	position = at
	size = Vector2(width, side + (NAME_SIZE * 2.6 if show_name else 0.0))
	queue_redraw()


func show_wait(turns: int) -> void:
	if turns != wait:
		wait = turns
		queue_redraw()


func _draw() -> void:
	var square: Rect2 = Rect2((size.x - _side) * 0.5, 0.0, _side, _side)
	draw_style_box(_frame(), square)
	var tint: Color = Color.WHITE
	if button_pressed:
		tint = Color(DARK, 1.0)
	elif disabled:
		tint = Color(0.45, 0.48, 0.55, 0.28 if wait > 0 else 0.6)
	draw_texture_rect(_icon, square.grow(-_side * 0.17), false, tint)
	var font: Font = get_theme_default_font()
	if wait > 0:
		_text(font, str(wait), Rect2(square.position + Vector2(0, _side * 0.5 + 9.0), Vector2(_side, 0)), 26, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text(font, key_text, Rect2(square.position + Vector2(4, 13), Vector2(_side - 8.0, 0)), 11, Palette.TEXT if not disabled else Palette.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_text(font, str(ability.cost), Rect2(square.position + Vector2(4, _side - 4.0), Vector2(_side - 8.0, 0)), 14, Palette.AP if not disabled else Palette.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	if show_name:
		draw_multiline_string(font, Vector2(0, _side + NAME_SIZE + 1.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, NAME_SIZE, 2,
			CHOSEN if button_pressed else Palette.TEXT_DIM if disabled else Palette.TEXT)


func _text(font: Font, text: String, line: Rect2, font_size: int, color: Color, side: HorizontalAlignment) -> void:
	draw_string_outline(font, line.position, text, side, line.size.x, font_size, 5, Color(0.04, 0.05, 0.08))
	draw_string(font, line.position, text, side, line.size.x, font_size, color)


func _frame() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(CORNER)
	box.set_border_width_all(1)
	box.bg_color = Color("27304a")
	box.border_color = Palette.SIGIL if ability.kind == &"ultimate" else Color("55617f")
	if button_pressed:
		box.bg_color = CHOSEN
		box.border_color = Color.WHITE
		box.set_border_width_all(2)
		box.shadow_color = Color(CHOSEN, 0.45)
		box.shadow_size = 6
	elif disabled:
		box.bg_color = Color("171b26")
		box.border_color = Color(box.border_color, 0.35)
	elif is_hovered():
		box.bg_color = Color("3a4669")
		box.border_color = Palette.TEXT
	return box
