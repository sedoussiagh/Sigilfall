class_name ActionPoints
extends Control
## Action points left, one dot each. The dots the aimed ability would spend are ringed.

const DOT: float = 7.0
const PER_ROW: int = 6
const GAP: float = 19.0

var _left: int
var _cost: int
var _steps: int


func show_points(left: int, cost: int, steps: int) -> void:
	_left = left
	_cost = cost
	_steps = steps
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	draw_string(font, Vector2(0, 14), tr("UI_AP") % _left, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Palette.AP)
	var dot: float = DOT if _left <= PER_ROW else DOT - 1.5
	for i: int in maxi(_left, PER_ROW):
		var at: Vector2 = Vector2(size.x * 0.5 + (i % PER_ROW - (PER_ROW - 1) * 0.5) * GAP, 27.0 + (i / PER_ROW) * 14.0)
		if i >= _left:
			draw_arc(at, dot - 1.0, 0.0, TAU, 20, Palette.TEXT_DIM, 1.0, true)
		elif i >= _left - _cost:
			draw_circle(at, dot, Color(Palette.AP, 0.35))
			draw_arc(at, dot, 0.0, TAU, 20, Palette.TEXT, 2.0, true)
		else:
			draw_circle(at, dot, Palette.AP)
	draw_string(font, Vector2(0, size.y - 7.0), tr("UI_MOVE_LEFT") % _steps, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Palette.REACH)
