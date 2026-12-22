class_name LaunchTheme
extends RefCounted
## Look of the launch screen: night blue glass, cut-corner panels, raised round buttons, thin gold lines, carved titles.

const GOLD: Color = Color("d9b978")
const IVORY: Color = Color("f3ecdc")
const MIST: Color = Color("a7b4c2")
const NIGHT: Color = Color("0b151c")
const GLASS: Color = Color(0.035, 0.075, 0.1, 0.78)
const LOCKED: Color = Color("5c6873")
## Face of the usual buttons: opaque, so their raised edge stays hidden under it.
const BUTTON: Color = Color("10212b")

## Color of each hero on this screen.
const ACCENTS: Dictionary[StringName, Color] = {
	&"pyra": Color("ff8a3c"), &"kael": Color("e6bd5c"), &"warden": Color("79c9f2"), &"shade": Color("a98bea"), &"nyra": Color("4fd6c6"), &"morgrave": Color("e0404f"), &"aela": Color("9ed35a"), &"ren": Color("d9d2f5")}

static var _title_font: SystemFont


## Carved-looking letters from the fonts of the system; nothing to ship.
static func title_font() -> Font:
	if _title_font == null:
		_title_font = SystemFont.new()
		_title_font.font_names = PackedStringArray(["Cinzel", "Trajan Pro", "Palatino Linotype", "Book Antiqua", "Georgia", "serif"])
		_title_font.font_weight = 600
		_title_font.multichannel_signed_distance_field = false
	return _title_font


static func create() -> Theme:
	var theme: Theme = Theme.new()
	theme.set_stylebox("normal", "Button", ButtonSlab.make(BUTTON, Color(GOLD, 0.45)))
	theme.set_stylebox("hover", "Button", ButtonSlab.make(BUTTON.lightened(0.12), GOLD))
	theme.set_stylebox("pressed", "Button", ButtonSlab.make(Color("3a2c14"), GOLD, 8.0, true))
	theme.set_stylebox("hover_pressed", "Button", ButtonSlab.make(Color("45341a"), GOLD, 8.0, true))
	theme.set_stylebox("disabled", "Button", ButtonSlab.make(Color(GLASS, 0.5), Color(LOCKED, 0.4), 8.0, false, false))
	theme.set_stylebox("focus", "Button", _focus())
	theme.set_color("font_color", "Button", IVORY)
	theme.set_color("font_disabled_color", "Button", LOCKED)
	theme.set_stylebox("normal", "LineEdit", box(Color(0.02, 0.05, 0.07, 0.9), Color(GOLD, 0.6)))
	theme.set_stylebox("focus", "LineEdit", _focus())
	theme.set_stylebox("read_only", "LineEdit", box(Color(0.02, 0.05, 0.07, 0.6), Color(LOCKED, 0.4)))
	theme.set_color("font_color", "LineEdit", IVORY)
	theme.set_color("font_uneditable_color", "LineEdit", LOCKED)
	theme.set_color("font_placeholder_color", "LineEdit", Color(MIST, 0.6))
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_stylebox("panel", "PanelContainer", box(GLASS, Color(GOLD, 0.35), 18.0))
	theme.set_color("font_color", "Label", IVORY)
	return theme


## Panel with cut corners.
static func box(fill: Color, border: Color, margin: float = 8.0, cut: int = 9) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(cut)
	style.corner_detail = 1
	style.set_content_margin_all(margin)
	return style


## The button that starts the match.
static func make_primary(button: Button, accent: Color) -> void:
	var dark: Color = Color("1a0f06")
	button.add_theme_stylebox_override("normal", ButtonSlab.make(accent, accent.lightened(0.45)))
	button.add_theme_stylebox_override("hover", ButtonSlab.make(accent.lightened(0.18), Color.WHITE))
	button.add_theme_stylebox_override("pressed", ButtonSlab.make(accent.darkened(0.18), Color.WHITE, 8.0, true))
	button.add_theme_stylebox_override("hover_pressed", ButtonSlab.make(accent.darkened(0.1), Color.WHITE, 8.0, true))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, dark)
	button.add_theme_font_override("font", title_font())


static func label(text: String, font_size: int, color: Color, carved: bool = false) -> Label:
	var result: Label = Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if carved:
		result.add_theme_font_override("font", title_font())
	return result


## Thin line that fades away, with a diamond at its start.
static func rule(color: Color, width: float) -> Control:
	var line: Control = Control.new()
	line.custom_minimum_size = Vector2(width, 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func() -> void:
		draw_diamond(line, Vector2(6, 6), 5.0, color)
		line.draw_polygon([Vector2(16, 5), Vector2(width, 5.6), Vector2(width, 6.4), Vector2(16, 7)],
			[color, Color(color, 0.0), Color(color, 0.0), color]))
	return line


static func draw_diamond(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	on.draw_colored_polygon([at + Vector2(0, -radius), at + Vector2(radius, 0), at + Vector2(0, radius), at + Vector2(-radius, 0)], color)


static func _focus() -> StyleBoxFlat:
	var style: StyleBoxFlat = box(Color.TRANSPARENT, Color(IVORY, 0.8))
	style.draw_center = false
	style.set_corner_radius_all(ButtonSlab.RADIUS)
	style.corner_detail = 8
	return style
