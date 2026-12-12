class_name HeroPortrait
extends TextureRect
## Head and shoulders of a hero, animated, in its own small 3D scene.

## Side of the face that the weapon leaves free.
const FACING: Dictionary[StringName, float] = {&"kael": -0.5, &"warden": -0.55}

## Angle of the camera for a square picture. A narrow one sees a little more, to keep the horns and crowns.
const FOV: float = 24.0
const NARROW: float = 1.28

var hero: StringName
var figure: HeroFigure
var _viewport: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()
static var _count: int = 0
var _turn: int = 0
var _holder: Node3D = Node3D.new()


static func create(id: StringName, accent: Color, playable: bool = true) -> HeroPortrait:
	var portrait: HeroPortrait = HeroPortrait.new()
	portrait.hero = id
	portrait._build(accent, playable)
	return portrait


func _build(accent: Color, playable: bool) -> void:
	_count += 1
	_turn = _count % 2
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)
	_light(accent, playable)
	_viewport.add_child(_holder)
	figure = HeroFigure.create(hero, not playable)
	_holder.add_child(figure)
	texture = _viewport.get_texture()
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit)


## A size given before entering the tree doesn't emit `resized`.
func _ready() -> void:
	_fit()


## Drawn with the proportions shown, or the hero would be stretched.
func _fit() -> void:
	_viewport.size = Vector2i((size * 2.0).max(Vector2.ONE * 2.0))
	_camera.fov = FOV * clampf(1.0 / Vector2(_viewport.size).aspect(), 1.0, NARROW)


func _process(_delta: float) -> void:
	# Small pictures: one frame out of two is enough, half of them each time.
	if Engine.get_process_frames() % 2 == _turn and is_visible_in_tree():
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_holder.rotation.y = FACING.get(hero, 0.35) + sin(Time.get_ticks_msec() * 0.0009 + hash(hero) % 7) * 0.16


func _light(accent: Color, playable: bool) -> void:
	var settings: Environment = Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = accent.darkened(0.62 if playable else 0.78).lerp(LaunchTheme.NIGHT, 0.25)
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("a9c4d6")
	settings.ambient_light_energy = 0.6
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = settings
	_viewport.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-35.0), deg_to_rad(30.0), 0.0)
	sun.light_color = Color("fff1d6")
	_viewport.add_child(sun)
	_camera.fov = FOV
	_viewport.add_child(_camera)
	_camera.look_at_from_position(Vector3(0.0, 1.5, 3.1), Vector3(0.0, 1.33, 0.0))
	# Light disc behind the head.
	var disc: MeshInstance3D = Toon.instance(Toon.sphere(0.62, 32), Toon.flat(Color(accent, 0.28 if playable else 0.14), true), Vector3(0, 1.35, -1.6))
	disc.scale.z = 0.02
	_viewport.add_child(disc)
