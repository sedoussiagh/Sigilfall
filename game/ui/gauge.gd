class_name Gauge
extends ColorRect
## HP of a hero in a glass tube. What is lost stays pale for a moment.

const SHADER: Shader = preload("res://assets/shaders/gauge.gdshader")
const FADE: float = 0.6

var _player: int = -1
var _fill: float = 1.0
var _ghost: float = 1.0
var _tween: Tween
var _text: Label


static func create(font_size: int) -> Gauge:
	var gauge: Gauge = Gauge.new()
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass: ShaderMaterial = ShaderMaterial.new()
	glass.shader = SHADER
	glass.set_shader_parameter("liquid", Palette.HP)
	gauge.material = glass
	gauge.resized.connect(func() -> void: glass.set_shader_parameter("size", gauge.size))
	gauge._text = Label.new()
	gauge._text.set_anchors_preset(Control.PRESET_FULL_RECT)
	gauge._text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gauge._text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gauge._text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge._text.add_theme_font_size_override("font_size", font_size)
	gauge._text.add_theme_constant_override("outline_size", 5)
	gauge._text.add_theme_color_override("font_outline_color", Color(0.1, 0.0, 0.02, 0.9))
	gauge.add_child(gauge._text)
	return gauge


func show_hp(unit: UnitState, with_maximum: bool) -> void:
	_text.text = "%d / %d" % [unit.hp, unit.max_hp] if with_maximum else str(unit.hp)
	var fill: float = float(unit.hp) / unit.max_hp
	if _player == unit.player and is_equal_approx(fill, _fill):
		return
	var before: float = _ghost if _player == unit.player else fill
	_player = unit.player
	_fill = fill
	(material as ShaderMaterial).set_shader_parameter("fill", fill)
	if _tween != null:
		_tween.kill()
	_set_ghost(maxf(before, fill))
	if before > fill and is_inside_tree():
		_tween = create_tween()
		_tween.tween_interval(FADE * 0.5)
		_tween.tween_method(_set_ghost, before, fill, FADE)


func _set_ghost(value: float) -> void:
	_ghost = value
	(material as ShaderMaterial).set_shader_parameter("ghost", value)
