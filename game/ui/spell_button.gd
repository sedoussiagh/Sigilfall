class_name SpellButton
extends Button
## One spell of the column: icon, key, cost in AP, turns to wait, and its name when there is room.
## Being aimed, it turns gold with a dark icon and a shadow.

const FOLDER: String = "res://assets/icons/spells/%s_%s.svg"
const DARK: Color = Color("2a1a05")
const CHOSEN: Color = Color("ffcf5a")
const NAME_SIZE: int = 12

var ability: AbilityDef
var title: String
var key_text: String
## Gold edge: a spell that only this style has.
var golden: bool = false
## Turns before the spell is ready.
var wait: int = 0
var show_name: bool = false:
	set(value):
		show_name = value
		queue_redraw()

var _icon: Texture2D
var _plate: Relief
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
	button._plate = Relief.create({"corner": 9.0, "rim": 2.5})
	button.add_child(button._plate)
	return button


func place(at: Vector2, side: float, width: float) -> void:
	_side = side
	position = at
	size = Vector2(width, side + (NAME_SIZE * 2.6 if show_name else 0.0))
	_plate.cover(Rect2((width - side) * 0.5, 0.0, side, side))
	queue_redraw()


func show_wait(turns: int) -> void:
	if turns != wait:
		wait = turns
		queue_redraw()


func _draw() -> void:
	var square: Rect2 = Rect2((size.x - _side) * 0.5, 0.0, _side, _side)
	_plate.change(_look())
	var tint: Color = Color.WHITE
	if button_pressed:
		tint = Color(DARK, 1.0)
	elif disabled:
		tint = Color(0.45, 0.48, 0.55, 0.28 if wait > 0 else 0.6)
	# Raised like the plate: a shadow under it, a thin light above.
	var drawn: Rect2 = square.grow(-_side * 0.2)
	if not button_pressed:
		draw_texture_rect(_icon, Rect2(drawn.position + Vector2(1.5, 2.5), drawn.size), false, Color(0, 0, 0, 0.7 * tint.a))
		draw_texture_rect(_icon, Rect2(drawn.position - Vector2(0.6, 0.8), drawn.size), false, Color(1.5, 1.5, 1.5, 0.5 * tint.a))
	draw_texture_rect(_icon, drawn, false, tint)
	var font: Font = get_theme_default_font()
	if wait > 0:
		_text(font, str(wait), Rect2(square.position + Vector2(0, _side * 0.5 + 9.0), Vector2(_side, 0)), 26, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text(font, key_text, Rect2(square.position + Vector2(6, 15), Vector2(_side - 8.0, 0)), 11, Palette.TEXT if not disabled else Palette.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	var gem: Vector2 = square.end - Vector2(10.0, 10.0)
	Relief.draw_gem(self, gem, 8.5, Palette.AP if not disabled else Color("5a5f6e"), true, false)
	draw_string(font, gem + Vector2(-8.5, 4.6), str(ability.cost), HORIZONTAL_ALIGNMENT_CENTER, 17.0, 13, DARK if not disabled else Color("b4bac8"))
	if show_name:
		draw_multiline_string(font, Vector2(0, _side + NAME_SIZE + 1.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, NAME_SIZE, 2,
			CHOSEN if button_pressed else Palette.TEXT_DIM if disabled else Palette.TEXT)


func _text(font: Font, text: String, line: Rect2, font_size: int, color: Color, side: HorizontalAlignment) -> void:
	draw_string_outline(font, line.position, text, side, line.size.x, font_size, 5, Color(0.04, 0.05, 0.08))
	draw_string(font, line.position, text, side, line.size.x, font_size, color)


func _look() -> Dictionary:
	var metal: Color = Palette.SIGIL.darkened(0.15) if ability.kind == &"ultimate" else Relief.GOLD if golden else Relief.IRON
	if button_pressed:
		return {"face": CHOSEN, "metal": Relief.GOLD.lightened(0.35), "depth": -1.0, "glow": Color(CHOSEN, 0.8)}
	if disabled:
		return {"face": Relief.SUNK, "metal": metal.darkened(0.5), "depth": 0.3, "glow": Color.TRANSPARENT}
	if is_hovered():
		return {"face": Color("465988"), "metal": metal.lightened(0.35), "depth": 1.0, "glow": Color.TRANSPARENT}
	return {"face": Color("33405f"), "metal": metal, "depth": 1.0, "glow": Color.TRANSPARENT}
