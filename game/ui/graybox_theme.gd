class_name GrayboxTheme
extends RefCounted
## Buttons and boxes that stand out on the dark background.


static func create() -> Theme:
	var theme: Theme = Theme.new()
	theme.set_stylebox("normal", "Button", _box(Palette.PANEL_ACTIVE, Color("4a5369")))
	theme.set_stylebox("hover", "Button", _box(Color("3a4359"), Palette.TEXT_DIM))
	theme.set_stylebox("pressed", "Button", _box(Color("5a4320"), Palette.RANGE))
	theme.set_stylebox("hover_pressed", "Button", _box(Color("6a5026"), Palette.RANGE))
	theme.set_stylebox("disabled", "Button", _box(Palette.BACKGROUND, Palette.PANEL_ACTIVE))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	theme.set_icon("unchecked", "CheckBox", _check_icon(false))
	theme.set_icon("checked", "CheckBox", _check_icon(true))
	theme.set_stylebox("panel", "PanelContainer", _box(Palette.PANEL, Palette.PANEL))
	return theme


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.set_content_margin_all(3)
	return box


static func _check_icon(checked: bool) -> ImageTexture:
	var image: Image = Image.create_empty(18, 18, false, Image.FORMAT_RGBA8)
	image.fill(Palette.TEXT_DIM)
	image.fill_rect(Rect2i(2, 2, 14, 14), Palette.BACKGROUND)
	if checked:
		image.fill_rect(Rect2i(5, 5, 8, 8), Palette.RANGE)
	return ImageTexture.create_from_image(image)
