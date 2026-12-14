class_name HeroCard
extends Button
## A hero to choose: animated portrait and name. Rises under the mouse, lights up once chosen.
## Without a hero: a place kept for one to come.

const SIZE: Vector2 = Vector2(84, 126)
const PAD: float = 12.0
const RISE: float = 7.0
const FAST: float = 0.16
const SHADER: Shader = preload("res://assets/shaders/hero_card.gdshader")
const SOON: Texture2D = preload("res://assets/icons/ui/hero_soon.svg")

var hero: StringName
var accent: Color
var _figure: HeroFigure
var _body: Control = Control.new()
var _look: ShaderMaterial = ShaderMaterial.new()
var _title: Label
var _move: Tween
var _lit: float = 0.0
var _hover: float = 0.0


static func create(def: ClassDef, color: Color) -> HeroCard:
	var card: HeroCard = HeroCard.new()
	card.hero = def.id
	card.accent = color
	card.toggle_mode = true
	card.tooltip_text = card.tr("HERO_%s_role" % def.id)
	var picture: HeroPortrait = HeroPortrait.create(def.id, color)
	card._figure = picture.figure
	card._build(picture, def.display_name, 16, LaunchTheme.IVORY)
	if HeroInfo.is_easy(def.id):
		var tag: Label = HeroInfo.easy_tag(10)
		card._body.add_child(tag)
		tag.position = Vector2(0, -6)
		tag.size = Vector2(SIZE.x, 16)
		card.tooltip_text += "\n" + card.tr("LAUNCH_EASY_HELP")
	card.mouse_entered.connect(card._figure.show_off)
	for change: Signal in [card.mouse_entered, card.mouse_exited, card.focus_entered, card.focus_exited]:
		change.connect(card._settle)
	card.toggled.connect(func(_on: bool) -> void: card._settle())
	return card


static func create_soon() -> HeroCard:
	var card: HeroCard = HeroCard.new()
	card.accent = LaunchTheme.LOCKED
	card.disabled = true
	card.tooltip_text = card.tr("LAUNCH_SOON_HELP")
	card.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var picture: TextureRect = TextureRect.new()
	var night: GradientTexture2D = GradientTexture2D.new()
	night.gradient = Gradient.new()
	night.gradient.set_color(0, Color("4a606e"))
	night.gradient.set_color(1, Color("16242d"))
	night.fill = GradientTexture2D.FILL_RADIAL
	night.fill_from = Vector2(0.5, 0.35)
	night.fill_to = Vector2(0.5, 1.0)
	picture.texture = night
	card._build(picture, card.tr("LAUNCH_SOON"), 12, LaunchTheme.MIST)
	var shape: TextureRect = TextureRect.new()
	shape.texture = SOON
	shape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shape.modulate = Color("101b22")
	shape.position = Vector2(2, 18)
	shape.size = Vector2(80, 80)
	shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card._body.add_child(shape)
	var mark: Label = LaunchTheme.label("?", 24, LaunchTheme.GOLD, true)
	mark.position = Vector2(0, 33)
	mark.size = Vector2(SIZE.x, 34)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card._body.add_child(mark)
	return card


func show_chosen(chosen: bool) -> void:
	set_pressed_no_signal(chosen)
	_settle()


func _build(picture: TextureRect, text: String, font_size: int, color: Color) -> void:
	custom_minimum_size = SIZE
	size = SIZE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_body.size = SIZE
	_body.pivot_offset = Vector2(SIZE.x * 0.5, SIZE.y)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = -Vector2.ONE * PAD
	picture.size = SIZE + Vector2.ONE * PAD * 2.0
	_look.shader = SHADER
	_look.set_shader_parameter("size", picture.size)
	_look.set_shader_parameter("pad", PAD)
	_look.set_shader_parameter("accent", accent)
	if hero.is_empty():
		_look.set_shader_parameter("edge", LaunchTheme.LOCKED.darkened(0.25))
	picture.material = _look
	_body.add_child(picture)
	_title = LaunchTheme.label(text, font_size, color, not hero.is_empty())
	_title.position = Vector2(0, SIZE.y - 33.0)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(_title)
	_title.size = Vector2(SIZE.x, 28)


## Glides to the look of its state.
func _settle() -> void:
	z_index = 1 if button_pressed else 0
	var lit: float = 1.0 if button_pressed else 0.0
	var hover: float = 1.0 if is_hovered() or has_focus() else 0.0
	_title.add_theme_color_override("font_color", accent.lightened(0.45) if button_pressed else LaunchTheme.IVORY)
	if not is_inside_tree():
		_set_look(Vector2(lit, hover))
		return
	if _move != null:
		_move.kill()
	_move = create_tween()
	_move.tween_method(_set_look, Vector2(_lit, _hover), Vector2(lit, hover), FAST).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _set_look(value: Vector2) -> void:
	_lit = value.x
	_hover = value.y
	_look.set_shader_parameter("lit", _lit)
	_look.set_shader_parameter("hover", _hover)
	_body.position.y = -RISE * maxf(_lit, _hover * 0.6)
	_body.scale = Vector2.ONE * (1.0 + 0.06 * _lit)
