class_name Relief
extends ColorRect
## A carved plate behind a panel or a button: metal rim and stone face. See relief.gdshader.

const SHADER: Shader = preload("res://assets/shaders/relief.gdshader")
const GOLD: Color = Color("c39a52")
const IRON: Color = Color("6f7c93")
const STONE: Color = Color("2a3349")
const SUNK: Color = Color("141926")
## Room kept around the plate for its shadow.
const PAD: float = 4.0
const GEM_SIDES: int = 20

static var _orb: GradientTexture2D
static var _grain: ImageTexture


## `look` gives the values of the shader that aren't the usual ones.
static func create(look: Dictionary = {}) -> Relief:
	var plate: Relief = Relief.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.show_behind_parent = true
	var used: ShaderMaterial = ShaderMaterial.new()
	used.shader = SHADER
	plate.material = used
	plate.change({"grain": _grain_texture(), "pad": PAD, "face": STONE, "metal": GOLD})
	plate.change(look)
	plate.resized.connect(func() -> void: used.set_shader_parameter("size", plate.size))
	return plate


func change(look: Dictionary) -> void:
	for key: String in look:
		(material as ShaderMaterial).set_shader_parameter(key, look[key])


## `area` is the plate itself: its shadow goes around.
func cover(area: Rect2) -> void:
	position = area.position - Vector2.ONE * PAD
	size = area.size + Vector2.ONE * PAD * 2.0


## Gives a button a plate that follows its state.
static func dress(button: Button, look: Dictionary) -> void:
	var plate: Relief = create(look)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.add_child(plate, false, Node.INTERNAL_MODE_FRONT)
	var face: Color = look.get("face", STONE)
	var metal: Color = look.get("metal", GOLD)
	button.resized.connect(func() -> void: plate.cover(Rect2(Vector2.ZERO, button.size)))
	button.draw.connect(func() -> void:
		var light: float = 0.16 if button.is_hovered() and not button.disabled else 0.0
		plate.change({
			"face": face.lerp(SUNK, 0.75) if button.disabled else face.lightened(light),
			"metal": metal.darkened(0.5) if button.disabled else metal.lightened(light),
			"depth": 0.3 if button.disabled else -1.0 if button.button_pressed else 1.0}))


## A polished ball of colored glass. Not lit: an empty socket.
static func draw_gem(on: CanvasItem, at: Vector2, radius: float, color: Color, lit: bool = true, shines: bool = true) -> void:
	on.draw_circle(at + Vector2(0, 0.8), radius + 1.4, Color(0.02, 0.025, 0.04), true, -1.0, true)
	if not lit:
		on.draw_circle(at, radius, Color("10141f"), true, -1.0, true)
		on.draw_arc(at, radius, 0.3, PI - 0.3, 10, Color(0.55, 0.62, 0.75, 0.55), 1.0, true)
		return
	# A polygon, to cut the square texture into a disc.
	var points: PackedVector2Array = []
	var places: PackedVector2Array = []
	for i: int in GEM_SIDES:
		var way: Vector2 = Vector2.from_angle(TAU * i / GEM_SIDES)
		points.append(at + way * radius)
		places.append(Vector2(0.5, 0.5) + way * 0.5)
	on.draw_colored_polygon(points, color, places, _orb_texture())
	if shines:
		on.draw_circle(at - Vector2(0.32, 0.4) * radius, radius * 0.24, Color(1, 1, 1, 0.85), true, -1.0, true)


## An action point: a five-pointed star of glass.
static func draw_star(on: CanvasItem, at: Vector2, radius: float, color: Color, lit: bool = true, shines: bool = true) -> void:
	var outline: PackedVector2Array = []
	for i: int in 10:
		outline.append(Vector2.from_angle(-PI * 0.5 + PI * i / 5.0) * (1.0 if i % 2 == 0 else 0.48))
	_draw_glass(on, outline, at, radius, color, lit, shines)


## A movement point: a tilted square, like a tile of the map.
static func draw_diamond(on: CanvasItem, at: Vector2, radius: float, color: Color, lit: bool = true, shines: bool = true) -> void:
	_draw_glass(on, PackedVector2Array([Vector2(0, -0.72), Vector2(1, 0), Vector2(0, 0.72), Vector2(-1, 0)]), at, radius, color, lit, shines)


## `outline` fits in a circle of radius 1 around `at`.
static func _draw_glass(on: CanvasItem, outline: PackedVector2Array, at: Vector2, radius: float, color: Color, lit: bool, shines: bool) -> void:
	var shadow: PackedVector2Array = []
	var points: PackedVector2Array = []
	var places: PackedVector2Array = []
	for way: Vector2 in outline:
		shadow.append(at + Vector2(0, 0.8) + way * (radius + 1.6))
		points.append(at + way * radius)
		places.append(Vector2(0.5, 0.5) + way * 0.5)
	on.draw_colored_polygon(shadow, Color(0.02, 0.025, 0.04))
	if not lit:
		on.draw_colored_polygon(points, Color("10141f"))
		points.append(points[0])
		on.draw_polyline(points, Color(0.55, 0.62, 0.75, 0.55), 1.0, true)
		return
	on.draw_colored_polygon(points, color, places, _orb_texture())
	if shines:
		on.draw_circle(at - Vector2(0.2, 0.3) * radius, radius * 0.17, Color(1, 1, 1, 0.85), true, -1.0, true)


## Letters with a shadow under them. `carved` uses the font of the titles.
static func write(on: Control, text: String, at: Vector2, width: float, font_size: int, color: Color,
		side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, carved: bool = false) -> void:
	var font: Font = LaunchTheme.title_font() if carved else on.get_theme_default_font()
	on.draw_string_outline(font, at + Vector2(0, 1.5), text, side, width, font_size, 4, Color(0.01, 0.015, 0.03, 0.85))
	on.draw_string(font, at, text, side, width, font_size, color)


static func _grain_texture() -> ImageTexture:
	if _grain == null:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.frequency = 0.07
		noise.fractal_octaves = 3
		_grain = ImageTexture.create_from_image(noise.get_seamless_image(128, 128))
	return _grain


static func _orb_texture() -> GradientTexture2D:
	if _orb == null:
		_orb = GradientTexture2D.new()
		_orb.width = 64
		_orb.height = 64
		_orb.fill = GradientTexture2D.FILL_RADIAL
		_orb.fill_from = Vector2(0.36, 0.3)
		_orb.fill_to = Vector2(0.95, 0.95)
		_orb.gradient = Gradient.new()
		_orb.gradient.set_color(0, Color.WHITE)
		_orb.gradient.set_color(1, Color(0.16, 0.16, 0.2))
		_orb.gradient.add_point(0.45, Color(0.82, 0.82, 0.82))
	return _orb
