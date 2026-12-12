class_name TileEffects
extends Node3D
## Burning tiles, and comets waiting in the sky over the tiles they will hit.

const FIRE: Shader = preload("res://assets/shaders/fire.gdshader")
## x, z and height of each flame of a tile.
const FLAMES: Array[Vector3] = [
	Vector3(-0.24, -0.2, 0.42), Vector3(0.22, -0.26, 0.34), Vector3(0.02, 0.04, 0.6), Vector3(-0.28, 0.24, 0.32),
	Vector3(0.26, 0.2, 0.46),
]
const SIDES: int = 6
const SKY: float = 4.2
const GLOW: Color = Color("ff7a2a")

var _size: Vector2i
var _fire: MultiMesh
var _ground: MultiMesh
var _danger: MultiMesh
var _comets: Array[MeshInstance3D] = []
var _comet_material: ShaderMaterial


static func create(size: Vector2i) -> TileEffects:
	var effects: TileEffects = TileEffects.new()
	effects._size = size
	var flames: ShaderMaterial = ShaderMaterial.new()
	flames.shader = FIRE
	effects._fire = effects._add(_flame_mesh(), flames, 0.0)
	effects._ground = effects._add(Toon.square(0.47), Toon.flat(Color(GLOW, 0.5)), 0.01)
	effects._danger = effects._add(Toon.frame(0.47, 0.1), Toon.flat(Color("ff4d3a")), 0.02)
	effects._comet_material = Toon.material(GLOW, 1.2)
	return effects


func update(board: BoardState) -> void:
	_fill(_fire, board.fire.keys())
	_fill(_ground, board.fire.keys())
	var hit: Dictionary[Vector2i, bool] = {}
	for strike: Dictionary in board.strikes:
		for tile: Vector2i in board.strike_tiles(strike["pos"], strike["radius"]):
			hit[tile] = true
	_fill(_danger, hit.keys())
	while _comets.size() < board.strikes.size():
		var comet: MeshInstance3D = Toon.instance(Toon.sphere(0.34, 10), _comet_material)
		_comets.append(comet)
		add_child(comet)
	for i: int in _comets.size():
		_comets[i].visible = i < board.strikes.size()
		if _comets[i].visible:
			_comets[i].position = WorldMap.place(board.strikes[i]["pos"], _size) + Vector3.UP * SKY


## The comet over this tile falls, then bursts.
func fall(tile: Vector2i, duration: float) -> void:
	var ground: Vector3 = WorldMap.place(tile, _size)
	for comet: MeshInstance3D in _comets:
		if comet.visible and comet.position.is_equal_approx(ground + Vector3.UP * SKY):
			var tween: Tween = comet.create_tween()
			tween.tween_property(comet, "position", ground, duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tween.tween_callback(_burst.bind(ground, duration))
			return


## Number of tiles drawn on fire.
func burning() -> int:
	return _fire.visible_instance_count


func _burst(at: Vector3, duration: float) -> void:
	var wave: MeshInstance3D = Toon.instance(Toon.ring(0.75, 1.0), Toon.flat(Color(GLOW, 0.9)), at + Vector3.UP * 0.1)
	wave.scale = Vector3.ONE * 0.3
	add_child(wave)
	var tween: Tween = wave.create_tween().set_parallel()
	tween.tween_property(wave, "scale", Vector3.ONE * 1.9, duration).set_ease(Tween.EASE_OUT)
	tween.tween_property(wave.material_override, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(wave.queue_free)


func _add(mesh: Mesh, material: Material, height: float) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = _size.x * _size.y
	many.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = height
	node.custom_aabb = AABB(Vector3(-_size.x, -1.0, -_size.y), Vector3(_size.x * 2.0, 3.0, _size.y * 2.0))
	add_child(node)
	return many


func _fill(many: MultiMesh, tiles: Array) -> void:
	many.visible_instance_count = tiles.size()
	for i: int in tiles.size():
		var turn: Basis = Basis(Vector3.UP, PI / 2.0 * posmod(tiles[i].x * 3 + tiles[i].y, 4))
		many.set_instance_transform(i, Transform3D(turn, WorldMap.place(tiles[i], _size)))


## Pointed flames. UV.y is the height: the shader colors and bends them with it.
static func _flame_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for flame: Vector3 in FLAMES:
		var root: Vector3 = Vector3(flame.x, 0.0, flame.y)
		var belly: float = flame.z * 0.28
		var middle: Vector3 = root + Vector3.UP * flame.z * 0.3
		for i: int in SIDES:
			var a: Vector3 = middle + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / SIDES) * belly
			var b: Vector3 = middle + Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / SIDES) * belly
			for corner: Array in [[root, 0.0], [a, 0.3], [b, 0.3], [a, 0.3], [root + Vector3.UP * flame.z, 1.0], [b, 0.3]]:
				tool.set_uv(Vector2(0.0, corner[1]))
				tool.add_vertex(corner[0])
	return tool.commit()
