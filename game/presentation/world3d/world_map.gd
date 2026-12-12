class_name WorldMap
extends Node3D
## The parts of the board that never change: floor, obstacles, chasms, grass, surroundings, light.
## The top of the floor is at height 0, one tile is 1 unit wide.

const DEPTH: float = 1.2
const OBSTACLE_HEIGHT: float = 0.8
const SAND: Array[Color] = [Color("b3a586"), Color("a89a7c")]
const MOSS: Color = Color("8c9a6e")
const MOSS_CHANCE: float = 0.22
const STONE: Color = Color("6d6a66")
const STONE_TOP: Color = Color("8d8878")
const BORDER: Color = Color("7d7159")
const WATER: Color = Color("1b454b")
const VOID: Color = Color("0a0d12")
const RIM: Color = Color("59c9c4")
const GRASS_FLOOR: Color = Color("5c7d48")
const GRASS: Array[Color] = [Color("6fa04f"), Color("82b35b")]
const BLADES: int = 16

var map: MapDef
var _obstacles: Dictionary[Vector2i, Array] = {}


static func create(layout: MapDef) -> WorldMap:
	var world: WorldMap = WorldMap.new()
	world.map = layout
	world._build_floor()
	world._build_obstacles()
	world._build_grass()
	world._build_surroundings()
	world._build_light()
	return world


## Middle of a tile, on the floor. Accepts positions between tiles.
static func place(tile: Vector2, size: Vector2i) -> Vector3:
	return Vector3(tile.x - (size.x - 1) * 0.5, 0.0, tile.y - (size.y - 1) * 0.5)


## Obstacles between the camera and one of these points become see-through.
func reveal(points: Array[Vector3], camera: Vector3) -> void:
	for tile: Vector2i in _obstacles:
		var corner: Vector3 = place(tile, map.size) - Vector3(0.5, 0.0, 0.5)
		var bounds: AABB = AABB(corner, Vector3(1.0, OBSTACLE_HEIGHT, 1.0))
		var hides: bool = points.any(func(at: Vector3) -> bool: return bounds.intersects_segment(at, camera) != null)
		for part: MeshInstance3D in _obstacles[tile]:
			part.set_instance_shader_parameter("fade", 0.3 if hides else 1.0)


func _build_floor() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(map.id)
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	var holes: Array[Transform3D] = []
	var marks: Array[Transform3D] = []
	for tile: Vector2i in map.all_tiles():
		var at: Vector3 = place(tile, map.size)
		var tile_char: String = map.at(tile)
		if tile_char == MapDef.CHASM:
			holes.append(Transform3D(Basis.IDENTITY, at))
			continue
		spots.append(Transform3D(Basis.IDENTITY, at + Vector3.DOWN * DEPTH * 0.5))
		var color: Color = SAND[(tile.x + tile.y) % 2]
		if random.randf() < MOSS_CHANCE:
			color = color.lerp(MOSS, 0.7)
		colors.append(GRASS_FLOOR if tile_char == MapDef.GRASS else color.darkened(random.randf() * 0.06))
		if tile_char == MapDef.CENTER or tile_char == MapDef.SHARD_SPOT:
			marks.append(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.006))
	_add_many(Toon.box(Vector3(0.97, DEPTH, 0.97)), Toon.material(Color.WHITE, 0.0, false), spots, colors)
	_add_many(Toon.frame(0.5, 0.05), Toon.flat(Color(RIM, 0.75)), _raised(holes, 0.01))
	_add_many(Toon.square(0.5), Toon.flat(VOID), _raised(holes, -DEPTH * 0.7))
	_add_many(Toon.ring(0.24, 0.31), Toon.flat(Color(Palette.SIGIL, 0.8)), marks)


func _build_obstacles() -> void:
	var stone: ShaderMaterial = Toon.material(STONE)
	var top: ShaderMaterial = Toon.material(STONE_TOP)
	for tile: Vector2i in map.all_tiles():
		if map.at(tile) != MapDef.WALL:
			continue
		var at: Vector3 = place(tile, map.size)
		var body: float = OBSTACLE_HEIGHT - 0.16
		_obstacles[tile] = [
			Toon.instance(Toon.box(Vector3(0.78, body, 0.78)), stone, at + Vector3.UP * body * 0.5),
			Toon.instance(Toon.box(Vector3(0.9, 0.16, 0.9)), top, at + Vector3.UP * (OBSTACLE_HEIGHT - 0.08)),
		]
		for part: MeshInstance3D in _obstacles[tile]:
			add_child(part)


func _build_grass() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(map.id) + 1
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	for tile: Vector2i in map.all_tiles():
		if map.at(tile) != MapDef.GRASS:
			continue
		for i: int in BLADES:
			var height: float = random.randf_range(0.75, 1.15)
			var lean: Basis = Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.RIGHT, random.randf() * 0.3)
			var spot: Vector3 = Vector3(i % 4 - 1.5, 0.0, floorf(i / 4.0) - 1.5) * 0.23
			spot += Vector3(random.randf_range(-0.06, 0.06), 0.28 * height, random.randf_range(-0.06, 0.06))
			spots.append(Transform3D(lean.scaled(Vector3(1.0, height, 1.0)), place(tile, map.size) + spot))
			colors.append(GRASS[i % 2])
	var blade: ShaderMaterial = Toon.material(Color.WHITE, 0.0, false)
	blade.set_shader_parameter("sway", 0.06)
	_add_many(Toon.cylinder(0.07, 0.0, 0.56, 5), blade, spots, colors)


func _build_surroundings() -> void:
	var half: Vector2 = Vector2(map.size) * 0.5
	var border: ShaderMaterial = Toon.material(BORDER, 0.0, false)
	for side: float in [-1.0, 1.0]:
		for step: int in 2:
			var out: float = 0.2 + step * 0.4
			var height: float = DEPTH - 0.12 - step * 0.3
			var down: float = -0.12 - step * 0.3 - height * 0.5
			var length: float = (half.x + out + 0.2) * 2.0
			add_child(Toon.instance(Toon.box(Vector3(length, height, 0.4)), border, Vector3(0, down, side * (half.y + out))))
			add_child(Toon.instance(Toon.box(Vector3(0.4, height, half.y * 2.0 + out * 2.0 - 0.4)), border,
				Vector3(side * (half.x + out), down, 0)))
	add_child(Toon.instance(Toon.square(90.0), Toon.material(WATER, 0.0, false), Vector3.DOWN * DEPTH * 0.8))


func _build_light() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(-20.0), 0.0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	var settings: Environment = Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = WATER
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("a9c4d6")
	settings.ambient_light_energy = 0.7
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = settings
	add_child(world)


static func _raised(spots: Array[Transform3D], height: float) -> Array[Transform3D]:
	var moved: Array[Transform3D] = []
	for spot: Transform3D in spots:
		moved.append(spot.translated(Vector3.UP * height))
	return moved


## One draw call for all the copies.
func _add_many(mesh: Mesh, mesh_material: Material, spots: Array[Transform3D], colors: Array[Color] = []) -> void:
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
	if mesh_material is StandardMaterial3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
