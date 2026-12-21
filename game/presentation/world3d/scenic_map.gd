class_name ScenicMap
extends WorldMap
## The decorated board. Each theme has its pieces, made by tools/blender/, and its colors.

## Pieces of the temple. Also has the shards, the same on every map.
const KIT: String = "res://assets/props/temple/props_temple.glb"
const WATER_LEVEL: float = -0.95
const WATER_SHADER: Shader = preload("res://assets/shaders/water.gdshader")
const FOAM_SHADER: Shader = preload("res://assets/shaders/foam.gdshader")
const DRIFT_SHADER: Shader = preload("res://assets/shaders/drift.gdshader")
const FLAKES: int = 90
## Neighbor on each side, in the order of the turns of 90°.
const SIDES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
const LAKE_LEVEL: float = -0.32
## Scenery at least this high gets foam around it, at most this many pieces (water.gdshader).
const ROCK: float = 0.25
const ROCKS: int = 12
## How far the foam goes past the edge of a rock.
const FOAM_REACH: float = 0.3
## The floor a bit darker than its model: the heroes stand out on it.
const FLOOR_DIM: float = 0.07
## How much one stone of the floor differs from the next, in light and warmth.
const FLOOR_WEAR: float = 0.08
## Chance of each plain tile, in 100.
const PLAIN_CHANCE: Array[int] = [48, 24, 12, 16]
## Scenery higher than this is hidden while it is between the board and the camera.
const TALL: float = 1.8
## "sky": surroundings. "ambient": light of the shadows. "water": around the board. "lake": in the holes, which then form one lake.
## "peaks": shape of the far rocks (Horizon), their color in the mist, on the sides, on the top. "haze": the mist.
## "grade": what the dark, then the bright parts of the picture lean to.
## "drift": what falls from the sky. "scenery": see the arrays below.
const THEMES: Dictionary[StringName, Dictionary] = {
	&"temple": {
		"kit": KIT, "sky": Color("173d43"), "ambient": Color("7f9fc4"), "sun": Color("ffe0ac"),
		"peaks": [&"mesa", Color("2f666c"), Color("6f7d6c"), Color("6d9150")], "haze": Color("3f7c80"), "foam": 1.0, "grade": [Color(0.9, 1.0, 1.06), Color(1.05, 1.0, 0.93)],
		"water": [Color("1a474f"), Color("337375")],
		"plain": [&"tile_plain_01", &"tile_plain_02", &"tile_cracked", &"tile_mossy"],
		"obstacles": [&"obstacle_blocks", &"obstacle_pillar", &"obstacle_obelisk", &"obstacle_idol"],
		"scenery": TEMPLE_SCENERY},
	&"frost": {
		"kit": "res://assets/props/frost/props_frost.glb", "sky": Color("2b4760"), "ambient": Color("8fabd8"), "sun": Color("ffe9cf"),
		"peaks": [&"peak", Color("7b9dbb"), Color("5d7390"), Color("eef5fb")], "haze": Color("7b9dbb"), "foam": 0.6, "grade": [Color(0.9, 0.97, 1.1), Color(1.02, 1.01, 0.98)],
		"water": [Color("2f506b"), Color("4a7390")], "lake": [Color("0d2c42"), Color("1c4a66")], "drift": Color("f4f8fb"),
		"plain": [&"tile_plain_01", &"tile_plain_02", &"tile_plain_03", &"tile_plain_04"],
		"obstacles": [&"obstacle_rock", &"obstacle_pine", &"obstacle_waystone", &"obstacle_logs"],
		"scenery": FROST_SCENERY},
	&"ash": {
		"kit": "res://assets/props/ash/props_ash.glb", "sky": Color("241b1a"), "ambient": Color("8f86a8"), "sun": Color("ffc890"),
		"peaks": [&"spire", Color("6a4a42"), Color("5a4748"), Color("6b5450")], "haze": Color("6a4a42"), "foam": 0.0, "grade": [Color(0.94, 0.92, 1.08), Color(1.0, 0.99, 0.97)],
		"water": [Color("2b2120"), Color("41201a")], "drift": Color("8d8580"),
		"plain": [&"tile_plain_01", &"tile_plain_02", &"tile_plain_03", &"tile_plain_04"],
		"obstacles": [&"obstacle_corner", &"obstacle_wall", &"obstacle_pillar", &"obstacle_beams"],
		"scenery": ASH_SCENERY},
}
## Piece, side of the board, place along the side (-1 to 1), distance from the board, scale.
const TEMPLE_SCENERY: Array[Array] = [
	[&"column_whole", 0, -0.75, 2.4, 0.8], [&"column_whole", 0, 0.1, 2.4, 0.8], [&"column_broken", 0, 0.8, 2.3, 0.9],
	[&"column_broken", 1, -0.7, 2.5, 0.9], [&"column_whole", 1, 0.0, 2.4, 0.8], [&"column_whole", 1, 0.85, 2.4, 0.8],
	[&"column_whole", 2, -0.8, 2.4, 0.8], [&"column_broken", 2, -0.1, 2.4, 0.9], [&"column_whole", 2, 0.75, 2.4, 0.8],
	[&"column_whole", 3, -0.8, 2.4, 0.8], [&"column_whole", 3, 0.0, 2.4, 0.8], [&"column_broken", 3, 0.7, 2.5, 0.9],
	[&"column_fallen", 0, -0.35, 2.6, 0.9], [&"column_fallen", 2, 0.35, 3.0, 0.9], [&"column_fallen", 3, -0.4, 3.0, 0.9],
	[&"rocks", 0, 0.45, 2.0, 1.0], [&"rocks", 1, -0.35, 2.2, 1.0], [&"rocks", 2, -0.5, 2.0, 1.0], [&"rocks", 3, 0.35, 2.2, 1.0],
	[&"lilies", 0, 0.6, 3.6, 1.2], [&"lilies", 1, 0.45, 2.4, 1.2], [&"lilies", 2, 0.1, 3.8, 1.2], [&"lilies", 3, -0.15, 3.8, 1.2],
	[&"lilies", 0, -1.2, 2.4, 1.2], [&"lilies", 1, -1.25, 3.0, 1.2], [&"lilies", 2, 1.25, 3.0, 1.2], [&"lilies", 3, 1.2, 2.4, 1.2],
]
const FROST_SCENERY: Array[Array] = [
	[&"pine_tall", 0, -0.85, 2.8, 0.9], [&"pine_small", 0, -0.55, 3.4, 0.9], [&"pine_tall", 0, 0.75, 2.9, 0.8], [&"crag", 0, 0.15, 3.2, 1.0],
	[&"crag", 1, -0.75, 3.0, 1.1], [&"pine_tall", 1, 0.1, 2.9, 0.9], [&"pine_small", 1, 0.5, 2.6, 0.9], [&"pine_small", 1, 1.1, 2.8, 1.0],
	[&"pine_tall", 2, -0.7, 2.8, 0.85], [&"pine_small", 2, -0.3, 3.2, 1.0], [&"crag", 2, 0.5, 3.1, 1.0], [&"pine_tall", 2, 1.0, 2.9, 0.9],
	[&"pine_small", 3, -0.9, 2.7, 1.0], [&"pine_tall", 3, -0.4, 3.0, 0.9], [&"crag", 3, 0.3, 3.1, 1.1], [&"pine_small", 3, 0.85, 2.7, 0.9],
	[&"rocks", 0, 0.45, 2.1, 1.0], [&"rocks", 1, -0.3, 2.2, 1.0], [&"rocks", 2, 0.1, 2.2, 1.0], [&"rocks", 3, 0.0, 2.2, 1.0],
	[&"snowdrift", 0, -0.2, 2.6, 1.0], [&"snowdrift", 1, 0.3, 3.6, 1.3], [&"snowdrift", 2, -1.0, 2.6, 1.0], [&"snowdrift", 3, 0.6, 3.4, 1.2],
	[&"snowdrift", 0, 1.2, 2.8, 1.3], [&"snowdrift", 2, 0.75, 3.8, 1.2],
]
const ASH_SCENERY: Array[Array] = [
	[&"arch", 0, -0.65, 3.0, 0.85], [&"tree_tall", 0, 0.05, 2.9, 0.9], [&"ruin", 0, 0.7, 2.9, 0.9], [&"tree_small", 0, 1.15, 2.8, 1.0],
	[&"tree_tall", 1, -0.8, 2.8, 0.9], [&"ruin", 1, -0.2, 3.0, 0.9], [&"arch", 1, 0.6, 3.1, 0.8],
	[&"ruin", 2, -0.75, 2.9, 0.9], [&"tree_small", 2, -0.25, 2.8, 1.0], [&"arch", 2, 0.45, 3.0, 0.85], [&"tree_tall", 2, 1.05, 2.8, 0.9],
	[&"tree_small", 3, -0.85, 2.7, 1.0], [&"arch", 3, -0.25, 3.1, 0.85], [&"tree_tall", 3, 0.4, 2.8, 0.9], [&"ruin", 3, 0.95, 3.0, 0.9],
	[&"rubble", 0, 0.35, 2.3, 1.0], [&"rubble", 1, 0.15, 2.3, 1.0], [&"rubble", 2, 0.05, 2.4, 1.0], [&"rubble", 3, 0.1, 2.3, 1.0],
	[&"ash_heap", 0, -0.25, 2.5, 1.0], [&"ash_heap", 1, 1.1, 2.6, 1.2], [&"ash_heap", 2, 0.8, 3.0, 1.2], [&"ash_heap", 3, -0.6, 2.6, 1.0],
	[&"ash_heap", 1, -1.2, 2.8, 1.2],
]

var _kit: Dictionary
var _colors: Dictionary
## Scenery standing out of the water (x, z, radius): the water foams around it.
var _rocks: PackedVector3Array = []
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
## Tall things around the board, hidden while they are between it and the camera.
var _tall: Array[MeshInstance3D] = []


func reveal(points: Array[Vector3], camera: Vector3) -> void:
	super.reveal(points, camera)
	for node: MeshInstance3D in _tall:
		node.visible = Vector2(node.position.x, node.position.z).dot(Vector2(camera.x, camera.z).normalized()) < 0.0


func grade_tints() -> Array[Color]:
	var tints: Array = _colors["grade"]
	return [tints[0], tints[1]]


func _build() -> void:
	_random.seed = hash(map.id)
	_colors = THEMES.get(map.theme, THEMES[&"temple"])
	_kit = PropKit.load_kit(_colors["kit"])
	_build_floor()
	_build_border()
	for piece: Array in _colors["scenery"]:
		_add_scenery(piece[0], piece[1], piece[2], piece[3], piece[4])
	_build_horizon()
	_build_water()
	if _colors.has("drift") and not GameSettings.reduce_motion:
		_build_drift()
	_add_light(_colors["haze"], 1.3, _colors["ambient"], 0.62, _colors["sun"])


func _build_floor() -> void:
	var spots: Dictionary[StringName, Array] = {}
	var colors: Dictionary[StringName, Array] = {}
	var obstacles: Array = _colors["obstacles"]
	for tile: Vector2i in map.all_tiles():
		var at: Vector3 = place(tile, map.size)
		var floor_piece: StringName = _pick_plain()
		match MapDef.CHASM if _is_hole(tile) else map.at(tile):
			MapDef.CHASM:
				if _colors.has("lake"):
					_add_shore(spots, colors, tile)
					continue
				floor_piece = &"chasm"
			MapDef.CENTER:
				floor_piece = &"tile_center"
			MapDef.WALL:
				var obstacle: MeshInstance3D = Toon.instance(_kit[obstacles[_random.randi() % obstacles.size()]], null, at)
				obstacle.rotation.y = _quarter()
				_add_obstacle(tile, obstacle)
			MapDef.GRASS:
				floor_piece = &"tile_soil"
				_put(spots, colors, &"grass_01" if _random.randf() < 0.5 else &"grass_02", at, _quarter())
		# Light and dark tiles in turn, to count distances at a glance.
		var tone: float = FLOOR_DIM + (0.0 if (tile.x + tile.y) % 2 == 0 else 0.12)
		if floor_piece == &"chasm":
			_put(spots, colors, floor_piece, at, 0.0)
		else:
			# Each stone a little lighter or darker, a little warmer or colder: laid by hand, not printed.
			var wear: float = float(hash(tile) % 1000) / 1000.0 - 0.5
			var stone: Color = Color.WHITE.darkened(tone + wear * FLOOR_WEAR)
			_put(spots, colors, floor_piece, at, _quarter(), Color(stone.r, stone.g, stone.b * (1.0 - wear * FLOOR_WEAR)))
	var grass: ShaderMaterial = Toon.material(Color.WHITE, 0.0, false)
	grass.set_shader_parameter("sway", 0.08)
	_grass = grass
	for piece: StringName in spots:
		var is_grass: bool = piece.begins_with("grass")
		_add_many(_kit[piece], grass if is_grass else null, _typed(spots[piece]), _typed_colors(colors[piece]), is_grass)


## A tile of the lake: water, and ice along the sides that touch the ground.
func _add_shore(spots: Dictionary[StringName, Array], colors: Dictionary[StringName, Array], tile: Vector2i) -> void:
	var at: Vector3 = place(tile, map.size)
	var water: MeshInstance3D = Toon.instance(Toon.square(0.5), _water(_colors["lake"]), at + Vector3.UP * LAKE_LEVEL)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	for side: int in 4:
		if not _is_hole(tile + SIDES[side]):
			_put(spots, colors, &"shore_01" if _random.randf() < 0.5 else &"shore_02", at, side * PI / 2.0)
	if _random.randf() < 0.45:
		_put(spots, colors, &"floe", at + Vector3.UP * LAKE_LEVEL, _quarter())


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
	_add_many(_kit[&"border_01"], null, _typed(steps[0]))
	_add_many(_kit[&"border_02"], null, _typed(steps[1]))
	_add_many(_kit[&"border_corner"], null, corners, [], true)


func _add_scenery(piece: StringName, side: int, along: float, distance: float, size: float) -> void:
	var half: Vector2 = Vector2(map.size) * 0.5
	var turn: Basis = Basis(Vector3.UP, side * PI / 2.0)
	var at: Vector3 = Vector3(along * (half.x if side % 2 == 0 else half.y), WATER_LEVEL, (half.y if side % 2 == 0 else half.x) + distance)
	var node: MeshInstance3D = Toon.instance(_kit[piece], null, turn * at)
	node.rotation.y = _random.randf() * TAU
	node.scale = Vector3.ONE * size
	add_child(node)
	var bounds: AABB = (_kit[piece] as Mesh).get_aabb()
	if bounds.end.y * size > ROCK and _rocks.size() < ROCKS:
		_rocks.append(Vector3(node.position.x, node.position.z, minf(bounds.size.x, bounds.size.z) * 0.5 * size * 0.85))
	if (_kit[piece] as Mesh).get_aabb().end.y * size > TALL:
		_tall.append(node)
	else:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Far rocks on the four sides. Those between the board and the camera are hidden.
func _build_horizon() -> void:
	var half: Vector2 = Vector2(map.size) * 0.5
	var look: ShaderMaterial = Toon.far()
	_far.append(look)
	var peaks: Array = _colors["peaks"]
	for spot: Array in Horizon.PLACES:
		var turn: Basis = Basis(Vector3.UP, spot[0] * PI / 2.0)
		var is_long: bool = spot[0] % 2 == 0
		var at: Vector3 = Vector3(spot[1] * (half.x if is_long else half.y), WATER_LEVEL, (half.y if is_long else half.x) + spot[2])
		var rock: MeshInstance3D = Toon.instance(Horizon.mesh(peaks[0], spot[3], spot[4], peaks.slice(1), _random), look, turn * at)
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rock)
		_tall.append(rock)


## Four sheets around the board: the holes stay dry.
func _build_water() -> void:
	var half: Vector2 = Vector2(map.size) * 0.5 + Vector2.ONE * 0.3
	var far: float = 60.0
	var water: ShaderMaterial = _water(_colors["water"])
	water.set_shader_parameter("haze", _colors["haze"])
	water.set_shader_parameter("board", half + Vector2.ONE * 0.35)
	water.set_shader_parameter("foam", _colors["foam"])
	_build_foam()
	for side: float in [-1.0, 1.0]:
		for sheet: Array in [
			[Vector2(far * 2.0, far), Vector3(0, WATER_LEVEL, side * (half.y + far * 0.5))],
			[Vector2(far, half.y * 2.0), Vector3(side * (half.x + far * 0.5), WATER_LEVEL, 0)]]:
			var mesh: PlaneMesh = PlaneMesh.new()
			mesh.size = sheet[0]
			var node: MeshInstance3D = Toon.instance(mesh, water, sheet[1])
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)


## A ring of foam around each rock standing in the water.
func _build_foam() -> void:
	if _rocks.is_empty() or _colors["foam"] <= 0.0:
		return
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = Toon.square(1.0)
	many.instance_count = _rocks.size()
	for i: int in _rocks.size():
		var rock: Vector3 = _rocks[i]
		var half: float = rock.z + FOAM_REACH
		many.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * half), Vector3(rock.x, WATER_LEVEL + 0.01, rock.y)))
		many.set_instance_custom_data(i, Color(rock.z, half, 0.0, 0.0))
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = FOAM_SHADER
	var band: Color = _colors["water"][1]
	look.set_shader_parameter("color", band.lightened(0.35))
	look.set_shader_parameter("strength", 0.55 * _colors["foam"])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _water(tones: Array) -> ShaderMaterial:
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = WATER_SHADER
	water.set_shader_parameter("deep", tones[0])
	water.set_shader_parameter("light_band", tones[1])
	_far.append(water)
	return water


## Flakes of snow or ash. The shader moves them.
func _build_drift() -> void:
	var flakes: ShaderMaterial = ShaderMaterial.new()
	flakes.shader = DRIFT_SHADER
	flakes.set_shader_parameter("color", _colors["drift"])
	var spots: Array[Transform3D] = []
	for i: int in FLAKES:
		spots.append(Transform3D(Basis.IDENTITY, Vector3(_random.randf_range(-13.0, 13.0), WATER_LEVEL, _random.randf_range(-11.0, 11.0))))
	_add_many(Toon.square(0.035), flakes, spots)


func _pick_plain() -> StringName:
	var roll: int = _random.randi() % 100
	for i: int in PLAIN_CHANCE.size():
		roll -= PLAIN_CHANCE[i]
		if roll < 0:
			return _colors["plain"][i]
	return _colors["plain"][0]


func _quarter() -> float:
	return (_random.randi() % 4) * PI / 2.0


func _put(spots: Dictionary[StringName, Array], colors: Dictionary[StringName, Array], piece: StringName, at: Vector3, turn: float,
		color: Color = Color.WHITE) -> void:
	if not spots.has(piece):
		spots[piece] = []
		colors[piece] = []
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
