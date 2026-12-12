class_name HeroCard
extends Button
## A hero to choose: animated portrait and name. Moves when the mouse is over it.

const SIZE: Vector2 = Vector2(136, 178)
const NAME_HEIGHT: float = 34.0

## Side of the face that the weapon leaves free.
const FACING: Dictionary[StringName, float] = {&"kael": -0.5, &"warden": -0.55}

var hero: StringName
var accent: Color
var _figure: HeroFigure
var _holder: Node3D
var _frame: Panel


static func create(def: ClassDef, color: Color, playable: bool) -> HeroCard:
	var card: HeroCard = HeroCard.new()
	card.hero = def.id
	card.accent = color
	card.disabled = not playable
	card.toggle_mode = true
	card.custom_minimum_size = SIZE
	card._build(def, playable)
	return card


func _build(def: ClassDef, playable: bool) -> void:
	var picture_size: Vector2 = Vector2(SIZE.x - 6.0, SIZE.y - NAME_HEIGHT - 3.0)
	var viewport: SubViewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(picture_size * 2.0)
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	_light(viewport, playable)
	_holder = Node3D.new()
	viewport.add_child(_holder)
	_figure = HeroFigure.create(hero, not playable)
	_holder.add_child(_figure)
	var picture: TextureRect = TextureRect.new()
	picture.texture = viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2(3, 3)
	picture.size = picture_size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	var title: Label = LaunchTheme.label(def.display_name, 18, LaunchTheme.IVORY if playable else LaunchTheme.LOCKED, true)
	title.position = Vector2(0, SIZE.y - NAME_HEIGHT - 1.0)
	title.size = Vector2(SIZE.x, NAME_HEIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)
	if not playable:
		var soon: Label = LaunchTheme.label(tr("LAUNCH_SOON"), 13, LaunchTheme.MIST)
		soon.position = Vector2(0, SIZE.y - NAME_HEIGHT - 28.0)
		soon.size = Vector2(SIZE.x, 22)
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(soon)
	_frame = Panel.new()
	_frame.size = SIZE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line: StyleBoxFlat = LaunchTheme.box(Color.TRANSPARENT, accent)
	line.draw_center = false
	line.set_border_width_all(3)
	_frame.add_theme_stylebox_override("panel", line)
	_frame.hide()
	add_child(_frame)
	toggled.connect(func(on: bool) -> void: _frame.visible = on)
	mouse_entered.connect(_on_hover)


func _on_hover() -> void:
	_figure.show_off()


func _process(_delta: float) -> void:
	_holder.rotation.y = FACING.get(hero, 0.35) + sin(Time.get_ticks_msec() * 0.0009 + hash(hero) % 7) * 0.16


func _light(viewport: SubViewport, playable: bool) -> void:
	var settings: Environment = Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = accent.darkened(0.62 if playable else 0.78).lerp(LaunchTheme.NIGHT, 0.25)
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("a9c4d6")
	settings.ambient_light_energy = 0.6
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = settings
	viewport.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-35.0), deg_to_rad(30.0), 0.0)
	sun.light_color = Color("fff1d6")
	viewport.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 24.0
	viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.5, 3.1), Vector3(0.0, 1.33, 0.0))
	# Light disc behind the head.
	var disc: MeshInstance3D = Toon.instance(Toon.sphere(0.62, 32), Toon.flat(Color(accent, 0.28 if playable else 0.14), true), Vector3(0, 1.35, -1.6))
	disc.scale.z = 0.02
	viewport.add_child(disc)
