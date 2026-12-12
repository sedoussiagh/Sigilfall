class_name TempleMap
extends WorldMap
## The decorated board, built from the pieces of props_temple.glb. Until every map has its own pieces (M3),
## its theme only changes the colors.

const KIT: String = "res://assets/props/temple/props_temple.glb"
const WATER_LEVEL: float = -0.95
const WATER_SHADER: Shader = preload("res://assets/shaders/water.gdshader")
## Per theme: surroundings, light of the shadows, stones, grass, water around the board, and what fills the holes
## (transparent = nothing).
const THEMES: Dictionary[StringName, Dictionary] = {
	&"temple": {"sky": Color("173d43"), "ambient": Color("a9c4d6"), "stone": Color.WHITE, "grass": Color.WHITE,
		"water": [Color("1a474f"), Color("337375")], "hole": Color.TRANSPARENT},
	&"frost": {"sky": Color("34506a"), "ambient": Color("bcd8f2"), "stone": Color(0.95, 1.12, 1.42), "grass": Color(1.1, 1.35, 1.6),
		"water": [Color("1d3f5c"), Color("4f86a8")], "hole": Color("2c7fa3")},
	&"ash": {"sky": Color("2b1a16"), "ambient": Color("c79b86"), "stone": Color(0.66, 0.56, 0.55), "grass": Color(1.15, 0.85, 0.45),
		"water": [Color("2c1613"), Color("6b2a18")], "hole": Color("a8391a")},
}
const HOLE_LEVEL: float = -0.3
const PLAIN: Array[StringName] = [&"tile_plain_01", &"tile_plain_02", &"tile_cracked", &"tile_mossy"]
## Chance of each plain tile, in 100.
const PLAIN_CHANCE: Array[int] = [48, 24, 12, 16]
const OBSTACLES: Array[StringName] = [&"obstacle_blocks", &"obstacle_pillar", &"obstacle_obelisk", &"obstacle_idol"]
## Piece, side of the board, place along the side (-1 to 1), distance from the board, scale.
const SCENERY: Array[Array] = [
	[&"column_whole", 0, -0.75, 2.4, 0.8], [&"column_whole", 0, 0.1, 2.4, 0.8], [&"column_broken", 0, 0.8, 2.3, 0.9],
	[&"column_broken", 1, -0.7, 2.5, 0.9], [&"column_whole", 1, 0.0, 2.4, 0.8], [&"column_whole", 1, 0.85, 2.4, 0.8],
	[&"column_whole", 2, -0.8, 2.4, 0.8], [&"column_broken", 2, -0.1, 2.4, 0.9], [&"column_whole", 2, 0.75, 2.4, 0.8],
	[&"column_whole", 3, -0.8, 2.4, 0.8], [&"column_whole", 3, 0.0, 2.4, 0.8], [&"column_broken", 3, 0.7, 2.5, 0.9],
	[&"column_fallen", 0, -0.35, 2.6, 0.9], [&"column_fallen", 2, 0.35, 3.0, 0.9], [&"column_fallen", 3, -0.4, 3.0, 0.9],
	[&"rocks", 0, 0.45, 2.0, 1.0], [&"rocks", 1, -0.35, 2.2, 1.0], [&"rocks", 2, -0.5, 2.0, 1.0], [&"rocks", 3, 0.35, 2.2, 1.0],
	[&"lilies", 0, 0.6, 3.6, 1.2], [&"lilies", 1, 0.45, 2.4, 1.2], [&"lilies", 2, 0.1, 3.8, 1.2], [&"lilies", 3, -0.15, 3.8, 1.2],
	[&"lilies", 0, -1.2, 2.4, 1.2], [&"lilies", 1, -1.25, 3.0, 1.2], [&"lilies", 2, 1.25, 3.0, 1.2], [&"lilies", 3, 1.2, 2.4, 1.2],
]

var _kit: Dictionary
var _colors: Dictionary
var _stone: ShaderMaterial
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
## Tall things around the board, hidden while they are between it and the camera.
var _columns: Array[MeshInstance3D] = []


func reveal(points: Array[Vector3], camera: Vector3) -> void:
	super.reveal(points, camera)
	for column: MeshInstance3D in _columns:
		column.visible = Vector2(column.position.x, column.position.z).dot(Vector2(camera.x, camera.z).normalized()) < 0.0


func _build() -> void:
	_kit = PropKit.load_kit(KIT)
	_random.seed = hash(map.id)
	_colors = THEMES.get(map.theme, THEMES[&"temple"])
	_stone = Toon.material(_colors["stone"], 0.0, false)
	_build_floor()
	_build_border()
	for piece: Array in SCENERY:
		_add_scenery(piece[0], piece[1], piece[2], piece[3], piece[4])
	_build_water()
	_add_light(_colors["sky"], 0.95, _colors["ambient"], 0.7)


func _build_floor() -> void:
	var spots: Dictionary[StringName, Array] = {}
	var colors: Dictionary[StringName, Array] = {}
	var holes: Array[Transform3D] = []
	for tile: Vector2i in map.all_tiles():
		var at: Vector3 = place(tile, map.size)
		var floor_piece: StringName = _pick_plain()
		match map.at(tile):
			MapDef.CHASM:
				floor_piece = &"chasm"
				holes.append(Transform3D(Basis.IDENTITY, at + Vector3.UP * HOLE_LEVEL))
			MapDef.CENTER:
				floor_piece = &"tile_center"
			MapDef.WALL:
				var obstacle: MeshInstance3D = Toon.instance(_kit[OBSTACLES[_random.randi() % OBSTACLES.size()]], null, at)
				obstacle.rotation.y = _quarter()
				obstacle.set_surface_override_material(0, _stone)
				_add_obstacle(tile, obstacle)
			MapDef.GRASS:
				floor_piece = &"tile_soil"
				_put(spots, colors, &"grass_01" if _random.randf() < 0.5 else &"grass_02", at, _colors["grass"])
		# Light and dark tiles in turn, to count distances at a glance.
		var tone: float = 0.0 if (tile.x + tile.y) % 2 == 0 else 0.12
		_put(spots, colors, floor_piece, at, Color(_colors["stone"] * (1.0 if floor_piece == &"chasm" else 1.0 - tone), 1.0))
	if _colors["hole"].a > 0.0:
		_add_many(Toon.square(0.5), Toon.flat(_colors["hole"]), holes)
	var grass: ShaderMaterial = Toon.material(Color.WHITE, 0.0, false)
	grass.set_shader_parameter("sway", 0.08)
	for piece: StringName in spots:
		var is_grass: bool = piece.begins_with("grass")
		_add_many(_kit[piece], grass if is_grass else null, _typed(spots[piece]), _typed_colors(colors[piece]), is_grass)


func _build_border() -> void:
	var half: Vector2 = Vector2(map.size) * 0.5
	var steps: Array[Array] = [[], []]
	var corners: Array[Transform3D] = []
	for side: int in 4:
		var turn: Basis = Basis(Vector3.UP, side * PI / 2.0)
		var length: int = map.size.x if side % 2 == 0 else map.size.y
		var out: float = half.y if side % 2 == 0 else half.x
		for i: int in length:
			steps[0 if _random.randf() < 0.75 else 1].append(Transform3D(turn, turn * Vector3(i - (length - 1) * 0.5, 0, out)))
		corners.append(Transform3D(turn, Vector3(half.x + 0.45, 0, half.y + 0.45) * Vector3([1, 1, -1, -1][side], 1, [1, -1, 1, -1][side])))
	_add_many(_kit[&"border_01"], null, _typed(steps[0]), _same_color(steps[0].size()))
	_add_many(_kit[&"border_02"], null, _typed(steps[1]), _same_color(steps[1].size()))
	_add_many(_kit[&"border_corner"], null, corners, _same_color(corners.size()), true)


func _same_color(count: int) -> Array[Color]:
	var colors: Array[Color] = []
	colors.resize(count)
	colors.fill(_colors["stone"])
	return colors


func _add_scenery(piece: StringName, side: int, along: float, distance: float, size: float) -> void:
	var half: Vector2 = Vector2(map.size) * 0.5
	var turn: Basis = Basis(Vector3.UP, side * PI / 2.0)
	var at: Vector3 = Vector3(along * (half.x if side % 2 == 0 else half.y), WATER_LEVEL, (half.y if side % 2 == 0 else half.x) + distance)
	var node: MeshInstance3D = Toon.instance(_kit[piece], null, turn * at)
	node.rotation.y = _random.randf() * TAU
	node.scale = Vector3.ONE * size
	node.set_surface_override_material(0, _stone)
	add_child(node)
	if piece.begins_with("column"):
		_columns.append(node)
	else:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Four sheets around the board: the holes stay dry.
func _build_water() -> void:
	var half: Vector2 = Vector2(map.size) * 0.5 + Vector2.ONE * 0.3
	var far: float = 60.0
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = WATER_SHADER
	water.set_shader_parameter("deep", _colors["water"][0])
	water.set_shader_parameter("light_band", _colors["water"][1])
	for side: float in [-1.0, 1.0]:
		for sheet: Array in [
			[Vector2(far * 2.0, far), Vector3(0, WATER_LEVEL, side * (half.y + far * 0.5))],
			[Vector2(far, half.y * 2.0), Vector3(side * (half.x + far * 0.5), WATER_LEVEL, 0)]]:
			var mesh: PlaneMesh = PlaneMesh.new()
			mesh.size = sheet[0]
			var node: MeshInstance3D = Toon.instance(mesh, water, sheet[1])
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)


func _pick_plain() -> StringName:
	var roll: int = _random.randi() % 100
	for i: int in PLAIN.size():
		roll -= PLAIN_CHANCE[i]
		if roll < 0:
			return PLAIN[i]
	return PLAIN[0]


func _quarter() -> float:
	return (_random.randi() % 4) * PI / 2.0


func _put(spots: Dictionary[StringName, Array], colors: Dictionary[StringName, Array], piece: StringName, at: Vector3, color: Color) -> void:
	if not spots.has(piece):
		spots[piece] = []
		colors[piece] = []
	var turn: float = 0.0 if piece == &"chasm" else _quarter()
	spots[piece].append(Transform3D(Basis(Vector3.UP, turn), at))
	colors[piece].append(color)


static func _typed(source: Array) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	result.assign(source)
	return result


static func _typed_colors(source: Array) -> Array[Color]:
	var result: Array[Color] = []
	result.assign(source)
	return result
