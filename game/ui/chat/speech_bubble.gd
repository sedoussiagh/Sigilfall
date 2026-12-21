class_name SpeechBubble
extends RefCounted
## A speech bubble drawn in 2D: light card, dark text, a point down to the speaker.

const WIDTH: float = 220.0
const FONT_SIZE: int = 14
const PAD: Vector2 = Vector2(9, 6)
const TAIL: float = 8.0
const FILL: Color = Color("f6f1e4")
const EDGE: Color = Color("3a2d1c")
const INK: Color = Color("1e1a14")


## The card of the bubble, without its point.
static func box(canvas: CanvasItem, tip: Vector2, text: String) -> Rect2:
	var text_size: Vector2 = canvas.get_theme_default_font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WIDTH, FONT_SIZE)
	return Rect2(tip - Vector2(text_size.x * 0.5 + PAD.x, text_size.y + PAD.y * 2.0 + TAIL), text_size + PAD * 2.0)


## `tip`: where the point of the bubble touches, over the speaker's head. `weight` 0..1 fades it in and out.
## `lift`: the card higher than its point by this much more, to clear another bubble.
static func draw(canvas: CanvasItem, tip: Vector2, text: String, weight: float = 1.0, lift: float = 0.0) -> void:
	var font: Font = canvas.get_theme_default_font()
	var box: Rect2 = box(canvas, tip, text)
	box.position.y -= lift
	var fill: Color = Color(FILL, 0.96 * weight)
	var edge: Color = Color(EDGE, 0.8 * weight)
	var corner: StyleBoxFlat = StyleBoxFlat.new()
	corner.bg_color = fill
	corner.border_color = edge
	corner.set_border_width_all(1)
	corner.set_corner_radius_all(8)
	canvas.draw_style_box(corner, box)
	var tail: PackedVector2Array = [Vector2(tip.x - TAIL * 0.6, box.end.y - 1.0), Vector2(tip.x + TAIL * 0.6, box.end.y - 1.0), tip]
	canvas.draw_colored_polygon(tail, fill)
	canvas.draw_polyline([tail[0], tip, tail[1]], edge, 1.0, true)
	canvas.draw_multiline_string(font, box.position + PAD + Vector2(0, font.get_ascent(FONT_SIZE)), text,
		HORIZONTAL_ALIGNMENT_LEFT, WIDTH, FONT_SIZE, -1, Color(INK, weight))
