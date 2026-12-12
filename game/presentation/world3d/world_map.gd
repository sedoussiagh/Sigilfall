class_name WorldMap
extends Node3D
## The parts of the board that never change: floor, obstacles, chasms, grass, surroundings, light.
## The top of the floor is at height 0, one tile is 1 unit wide.
## ScenicMap is the decorated one, TacticalMap shows only what matters for the rules.

const DEPTH: float = 1.2
const OBSTACLE_HEIGHT: float = 0.95
const SEE_THROUGH: float = 0.3

var map: MapDef
var _obstacles: Dictionary[Vector2i, MeshInstance3D] = {}


func setup(layout: MapDef) -> void:
	map = layout
	_build()


## Middle of a tile, on the floor. Accepts positions between tiles.
static func place(tile: Vector2, size: Vector2i) -> Vector3:
	return Vector3(tile.x - (size.x - 1) * 0.5, 0.0, tile.y - (size.y - 1) * 0.5)


## Obstacles between the camera and one of these points become see-through.
func reveal(points: Array[Vector3], camera: Vector3) -> void:
	for tile: Vector2i in _obstacles:
		var corner: Vector3 = place(tile, map.size) - Vector3(0.5, 0.0, 0.5)
		var bounds: AABB = AABB(corner, Vector3(1.0, OBSTACLE_HEIGHT, 1.0))
		var hides: bool = points.any(func(at: Vector3) -> bool: return bounds.intersects_segment(at, camera) != null)
		_obstacles[tile].set_instance_shader_parameter("fade", SEE_THROUGH if hides else 1.0)


func _build() -> void:
	pass


func _add_obstacle(tile: Vector2i, node: MeshInstance3D) -> void:
	_obstacles[tile] = node
	add_child(node)


func _add_light(background: Color, sun_energy: float, ambient: Color, ambient_energy: float,
		sun_color: Color = Color("fff1d6")) -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(-20.0), 0.0)
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	var settings: Environment = Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = background
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = ambient
	settings.ambient_light_energy = ambient_energy
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = settings
	add_child(world)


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
