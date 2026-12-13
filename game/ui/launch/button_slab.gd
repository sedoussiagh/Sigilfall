class_name ButtonSlab
extends StyleBox
## A raised button: rounded face, a darker edge under it, a sheen on its top half and a soft shadow.
## Pressed, the face sinks onto its edge and the text goes down with it.

## Height of the edge under the face.
const DEPTH: float = 4.0
const RADIUS: int = 9

var _shadow: StyleBoxFlat
var _edge: StyleBoxFlat
var _face: StyleBoxFlat
var _sheen: StyleBoxFlat
var _sunk: bool
var _raised: bool


## `sunk`: pressed. `raised`: false draws a flat plate (disabled button).
static func make(face: Color, rim: Color, margin: float = 8.0, sunk: bool = false, raised: bool = true) -> ButtonSlab:
	var slab: ButtonSlab = ButtonSlab.new()
	slab._sunk = sunk
	slab._raised = raised
	slab._shadow = _round(Color(0, 0, 0, 0.0), Color.TRANSPARENT)
	slab._shadow.shadow_color = Color(0, 0, 0, 0.45)
	slab._shadow.shadow_size = 3 if sunk else 7
	slab._shadow.shadow_offset = Vector2(0, 2)
	slab._edge = _round(Color(face.darkened(0.55), maxf(face.a, 0.9)), rim.darkened(0.45))
	slab._face = _round(face, rim)
	slab._sheen = _round(Color(1, 1, 1, 0.07 if sunk else 0.13), Color.TRANSPARENT)
	slab._sheen.corner_radius_bottom_left = 2
	slab._sheen.corner_radius_bottom_right = 2
	var drop: float = DEPTH if raised else 0.0
	var down: float = DEPTH - 1.0 if sunk else 0.0
	slab.content_margin_left = margin + 4.0
	slab.content_margin_right = margin + 4.0
	slab.content_margin_top = margin + down
	slab.content_margin_bottom = margin + drop - down
	return slab


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var drop: float = DEPTH if _raised else 0.0
	var down: float = DEPTH - 1.0 if _sunk else 0.0
	var face: Rect2 = Rect2(rect.position + Vector2(0, down), rect.size - Vector2(0, drop))
	if _raised:
		_shadow.draw(to_canvas_item, Rect2(rect.position + Vector2(0, drop), face.size))
		_edge.draw(to_canvas_item, Rect2(rect.position + Vector2(0, drop), face.size))
	_face.draw(to_canvas_item, face)
	_sheen.draw(to_canvas_item, Rect2(face.position + Vector2(2, 2), Vector2(face.size.x - 4, face.size.y * 0.45)))


static func _round(fill: Color, rim: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = rim
	style.set_border_width_all(1 if rim.a > 0.0 else 0)
	style.set_corner_radius_all(RADIUS)
	style.corner_detail = 8
	style.anti_aliasing = true
	return style
