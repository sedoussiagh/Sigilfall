class_name WorldMap
extends Node3D
## The parts of the board that never change: floor, obstacles, chasms, grass, surroundings, light.
## The top of the floor is at height 0, one tile is 1 unit wide.
## ScenicMap is the decorated one, TacticalMap shows only what matters for the rules.

const DEPTH: float = 1.2
const OBSTACLE_HEIGHT: float = 0.95
const SEE_THROUGH: float = 0.55

## Low sun: long shadows.
const SUN: Vector2 = Vector2(-44.0, -58.0)
## What is left of the light while an ultimate is prepared.
const GLOOM: float = 0.3
## Haze over the surroundings: how much at most, and over how many units past the board it comes.
const FOG: float = 0.7
const FOG_DEPTH: float = 30.0
## Half the width of the dark patch at the foot of each obstacle: it spills onto the tiles around.
const CONTACT: float = 0.8
## Light sent back onto the heroes: share of the sun sent back by the floor, share of the ambient light from the sky.
const BOUNCE: Vector2 = Vector2(0.25, 0.12)

var map: MapDef
var _sun: DirectionalLight3D
var _air: Environment
var _sun_energy: float
var _air_energy: float
## Lit by hand: see Toon.light_far.
var _far: Array[ShaderMaterial] = []
var _obstacles: Dictionary[Vector2i, MeshInstance3D] = {}
## The grass that bends away from the heroes, if it moves at all.
var _grass: ShaderMaterial


func setup(layout: MapDef) -> void:
	map = layout
	_build()
	var feet: Array[Transform3D] = []
	for tile: Vector2i in _obstacles:
		feet.append(Transform3D(Basis(), place(tile, map.size) + Vector3.UP * Toon.CONTACT_HEIGHT))
	_add_many(Toon.square(CONTACT), Toon.contact_material(true), feet)


## Middle of a tile, on the floor. Accepts positions between tiles.
static func place(tile: Vector2, size: Vector2i) -> Vector3:
	return Vector3(tile.x - (size.x - 1) * 0.5, 0.0, tile.y - (size.y - 1) * 0.5)


## Obstacles between the camera and one of these points become see-through.
func reveal(points: Array[Vector3], camera: Vector3) -> void:
	# No further than the board: the same shadow map gives finer shadows.
	_sun.directional_shadow_max_distance = camera.length() + Vector2(map.size).length() * 0.5 + 1.0
	_air.fog_depth_begin = _sun.directional_shadow_max_distance
	_air.fog_depth_end = _air.fog_depth_begin + FOG_DEPTH
	for tile: Vector2i in _obstacles:
		Toon.fade(_obstacles[tile], SEE_THROUGH if hides(tile, map.size, OBSTACLE_HEIGHT, points, camera) else 1.0)


## True if something this high on the tile is between the camera and one of these points.
static func hides(tile: Vector2i, size: Vector2i, height: float, points: Array[Vector3], camera: Vector3) -> bool:
	var bounds: AABB = AABB(place(tile, size) - Vector3(0.5, 0.0, 0.5), Vector3(1.0, height, 1.0))
	return points.any(func(at: Vector3) -> bool: return bounds.intersects_segment(at, camera) != null)


## What the dark and the bright parts of the picture lean to on this map (picture.gdshader). White: none.
func grade_tints() -> Array[Color]:
	return [Color.WHITE, Color.WHITE]


## Light the heroes get back from the floor and from the sky (toon.gdshaderinc), linear: warm from the sunlit floor, cold from the sky.
func bounce() -> Array[Vector3]:
	var floor: Color = _sun.light_color.srgb_to_linear() * _sun.light_energy * BOUNCE.x
	var sky: Color = _air.ambient_light_color.srgb_to_linear() * _air.ambient_light_energy * BOUNCE.y
	return [Vector3(floor.r, floor.g * 0.9, floor.b * 0.7), Vector3(sky.r, sky.g, sky.b)]


## The grass bends away from these points (the heroes).
func push_grass(points: PackedVector3Array) -> void:
	if _grass != null:
		_grass.set_shader_parameter("pushers", points)


## 0 = normal light, 1 = dark world: only what shines stays bright.
func dim(weight: float) -> void:
	_sun.light_energy = _sun_energy * lerpf(1.0, GLOOM, weight)
	_air.ambient_light_energy = _air_energy * lerpf(1.0, GLOOM, weight)
	Toon.light_far(_far, _sun, _air)


func _build() -> void:
	pass


## A chasm, or a slab that will leave one.
func _is_hole(tile: Vector2i) -> bool:
	return map.at(tile) == MapDef.CHASM or map.props.get(tile, {}).get("kind", "") == MapDef.SLAB


func _add_obstacle(tile: Vector2i, node: MeshInstance3D) -> void:
	_obstacles[tile] = node
	add_child(node)


func _add_light(background: Color, sun_energy: float, ambient: Color, ambient_energy: float,
		sun_color: Color = Color("fff1d6")) -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(SUN.x), deg_to_rad(SUN.y), 0.0)
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	_sun = sun
	_sun_energy = sun_energy
	_air_energy = ambient_energy
	var settings: Environment = Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = background
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = ambient
	settings.ambient_light_energy = ambient_energy
	grade(settings)
	# The match does it in picture.gdshader, with the corners: it costs less.
	settings.adjustment_enabled = false
	# Haze: from the far edge of the board on, the surroundings melt into the color of the sky, so the board stands out.
	settings.fog_enabled = true
	settings.fog_mode = Environment.FOG_MODE_DEPTH
	settings.fog_light_color = background
	settings.fog_density = FOG
	settings.fog_depth_curve = 1.6
	settings.fog_sky_affect = 0.0
	_air = settings
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = settings
	add_child(world)
	Toon.light_far(_far, _sun, _air)


## What every 3D scene shares: what shines has a halo, the colors are a bit stronger.
static func grade(settings: Environment) -> void:
	settings.tonemap_mode = Environment.TONE_MAPPER_AGX
	settings.tonemap_white = 1.5
	settings.adjustment_enabled = true
	settings.adjustment_contrast = 1.06
	settings.adjustment_saturation = 1.14
	# Medium (the default) too, with one level of halo instead of two: the spells shine.
	settings.glow_enabled = GameSettings.quality != GameSettings.Quality.LOW
	if GameSettings.quality == GameSettings.Quality.MEDIUM:
		settings.set_glow_level(2, 1.3)
		settings.set_glow_level(4, 0.0)
	settings.glow_intensity = 0.7
	settings.glow_hdr_threshold = 1.05
	settings.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN


## One draw call for all the copies. Without a material, the mesh keeps its own.
func _add_many(mesh: Mesh, mesh_material: Material, spots: Array[Transform3D], colors: Array[Color] = [], shadow: bool = false) -> void:
	if spots.is_empty():
		return
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not colors.is_empty()
	many.mesh = mesh
	many.instance_count = spots.size()
	for i: int in spots.size():
		many.set_instance_transform(i, spots[i])
		if not colors.is_empty():
			many.set_instance_color(i, colors[i].srgb_to_linear())
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = mesh_material
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
