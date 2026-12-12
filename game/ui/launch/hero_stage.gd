class_name HeroStage
extends Control
## The chosen hero at the center of a moonlit temple. Drag, buttons or arrow keys turn it; a click makes it show off.

const CAMERA: Vector3 = Vector3(0.0, 1.5, 6.4)
## Low enough for the feet to stay above the row of heroes.
const LOOK_AT: Vector3 = Vector3(0.0, 0.56, 0.0)
const FOV: float = 31.0
## Radians per pixel dragged, and per second with the buttons.
const DRAG: float = 0.011
const TURN: float = 2.6
const SLIDE: float = 4.0
const CLICK_PIXELS: float = 5.0
const START_YAW: float = -0.28
const CHANGE: float = 0.28
const SKY: Color = Color("0e2a35")
const MIST: Color = Color("15404d")
const WATER_LEVEL: float = -0.75
## Piece, position, scale, turn.
const SCENERY: Array[Array] = [
	[&"column_whole", Vector3(-3.1, 0, -3.2), 1.15, 0.3], [&"column_whole", Vector3(3.2, 0, -3.4), 1.15, 1.9],
	[&"column_broken", Vector3(-5.0, 0, -5.6), 1.3, 2.2], [&"column_whole", Vector3(5.3, 0, -6.4), 1.2, 0.8],
	[&"column_whole", Vector3(-1.9, 0, -8.2), 1.2, 1.2], [&"column_broken", Vector3(1.7, 0, -9.0), 1.3, 2.9],
	[&"column_fallen", Vector3(-2.6, 0, -1.2), 0.8, 0.7], [&"rocks", Vector3(2.5, 0, -0.9), 0.9, 2.0],
	[&"lilies", Vector3(1.9, 0, 0.9), 0.8, 0.5], [&"lilies", Vector3(-1.9, 0, 1.1), 0.7, 2.5],
	[&"lilies", Vector3(-0.9, 0, -3.4), 1.0, 1.5]]

## -1, 0 or 1 while a turn button is held.
var turning: float = 0.0
var yaw: float = START_YAW

var _viewport: SubViewport = SubViewport.new()
var _guard: SteadyFrames
var _moon: DirectionalLight3D
var _figure: HeroFigure
var _spin: float = 0.0
var _dragging: bool = false
var _dragged: float = 0.0
var _rim: OmniLight3D
var _air: Environment
var _halo: MeshInstance3D
var _glow: MeshInstance3D
var _embers: CPUParticles3D
var _tint: Tween


func _ready() -> void:
	_viewport.own_world_3d = true
	GameSettings.apply(_viewport)
	_guard = SteadyFrames.watch(_viewport)
	add_child(_viewport)
	_build_world()
	var picture: TextureRect = TextureRect.new()
	picture.texture = _viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	get_window().size_changed.connect(_fit_resolution)
	_fit_resolution()


func apply_quality() -> void:
	GameSettings.apply(_viewport)
	_guard.restart()


func show_hero(id: StringName, accent: Color) -> void:
	var first: bool = _figure == null
	if not first:
		if _figure.hero == id:
			return
		_figure.fade_out_and_free(CHANGE * 0.6)
	_figure = HeroFigure.create(id)
	_figure.position.y = 0.06
	_viewport.add_child(_figure)
	yaw = START_YAW
	_spin = 0.0
	_figure.rotation.y = yaw
	if _tint != null:
		_tint.kill()
	if first:
		_set_accent(accent)
		return
	_figure.fade_in(CHANGE)
	_figure.show_off()
	_tint = create_tween()
	_tint.tween_method(_set_accent, _rim.light_color, accent, CHANGE * 2.0)


func show_off() -> void:
	_figure.show_off()


func _set_accent(color: Color) -> void:
	_rim.light_color = color
	_air.background_color = SKY.lerp(color, 0.1)
	_air.fog_light_color = MIST.lerp(color, 0.2)
	(_halo.material_override as StandardMaterial3D).albedo_color = Color(color, 0.85)
	(_glow.material_override as StandardMaterial3D).albedo_color = Color(color, 0.5)
	_embers.color = Color(color, 0.9)


func _process(delta: float) -> void:
	if _figure == null:
		return
	var wanted: float = turning
	if wanted == 0.0 and get_viewport().gui_get_focus_owner() is not LineEdit:
		wanted = Input.get_axis("ui_left", "ui_right")
	if wanted != 0.0:
		_spin = wanted * TURN
	elif not _dragging:
		_spin = lerpf(_spin, 0.0, minf(1.0, delta * SLIDE))
	if not _dragging:
		yaw += _spin * delta
	_figure.rotation.y = yaw
	_halo.rotation.y += delta * 0.15


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_dragged = 0.0
			_spin = 0.0
		elif _dragged < CLICK_PIXELS:
			show_off()
	elif event is InputEventMouseMotion and _dragging:
		_dragged += absf(event.relative.x)
		yaw += event.relative.x * DRAG
		_spin = clampf(event.velocity.x * DRAG, -8.0, 8.0)


## Renders at the real size of the window.
func _fit_resolution() -> void:
	_viewport.size = Vector2i((size * get_window().get_screen_transform().get_scale().abs()).max(Vector2.ONE * 2.0))


func _build_world() -> void:
	var camera: Camera3D = Camera3D.new()
	camera.fov = FOV
	camera.far = 60.0
	_viewport.add_child(camera)
	camera.look_at_from_position(CAMERA, LOOK_AT)
	_build_light()
	_build_pedestal()
	var kit: Dictionary = PropKit.load_kit(ScenicMap.KIT)
	for piece: Array in SCENERY:
		var node: MeshInstance3D = Toon.instance(kit[piece[0]], null, piece[1] + Vector3.UP * WATER_LEVEL)
		node.scale = Vector3.ONE * piece[2]
		node.rotation.y = piece[3]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_viewport.add_child(node)
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = ScenicMap.WATER_SHADER
	Toon.light_far([water], _moon, _air)
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2(60, 40)
	_viewport.add_child(Toon.instance(sheet, water, Vector3(0, WATER_LEVEL, -12)))
	_build_embers()


func _build_light() -> void:
	var settings: Environment = Environment.new()
	_air = settings
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = SKY
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("6f9fb8")
	settings.ambient_light_energy = 0.55
	settings.fog_enabled = true
	settings.fog_light_color = MIST
	settings.fog_density = 0.055
	WorldMap.grade(settings)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = settings
	_viewport.add_child(world)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(-24.0), 0.0)
	moon.light_color = Color("fff0d8")
	moon.light_energy = 1.0
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 14.0
	_viewport.add_child(moon)
	_moon = moon
	_rim = OmniLight3D.new()
	_rim.position = Vector3(1.6, 1.9, -1.9)
	_rim.omni_range = 5.5
	_rim.light_energy = 2.2
	_viewport.add_child(_rim)


func _build_pedestal() -> void:
	var stone: ShaderMaterial = Toon.material(Color("6f7f80"), 0.0, false)
	var trim: ShaderMaterial = Toon.material(Color("8f9c94"), 0.0, false)
	for step: Array in [[1.55, 0.5, -0.55, stone], [1.25, 0.28, -0.2, stone], [1.0, 0.12, -0.02, trim]]:
		_viewport.add_child(Toon.instance(Toon.cylinder(step[0], step[0] * 0.97, step[1], 48), step[3], Vector3.UP * step[2]))
	_halo = Toon.instance(Toon.ring(0.8, 0.87, 12), Toon.flat(Color.WHITE, true), Vector3.UP * 0.055)
	_glow = Toon.instance(Toon.ring(1.08, 1.13), Toon.flat(Color.WHITE, true), Vector3.UP * -0.05)
	for ring: MeshInstance3D in [_halo, _glow]:
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_viewport.add_child(ring)


func _build_embers() -> void:
	_embers = CPUParticles3D.new()
	_embers.amount = 46
	_embers.lifetime = 6.0
	_embers.preprocess = 6.0
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(3.2, 0.2, 2.0)
	_embers.position = Vector3(0, -0.6, -0.8)
	_embers.direction = Vector3.UP
	_embers.spread = 20.0
	_embers.gravity = Vector3.ZERO
	_embers.initial_velocity_min = 0.25
	_embers.initial_velocity_max = 0.7
	_embers.scale_amount_min = 0.4
	_embers.scale_amount_max = 1.0
	var fade: Curve = Curve.new()
	for point: Vector2 in [Vector2(0, 0), Vector2(0.2, 1), Vector2(0.7, 0.8), Vector2(1, 0)]:
		fade.add_point(point)
	_embers.scale_amount_curve = fade
	_embers.mesh = Toon.sphere(0.013, 6)
	var light: StandardMaterial3D = Toon.flat(Color.WHITE, true)
	light.vertex_color_use_as_albedo = true
	_embers.material_override = light
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_viewport.add_child(_embers)
