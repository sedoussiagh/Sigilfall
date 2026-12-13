class_name TileEffects
extends Node3D
## Burning tiles, and what waits in the sky over the tiles it will hit: comets, and the sword of Morgrave.

## x, z and size of each flame of a tile.
const FLAMES: Array[Vector3] = [
	Vector3(-0.26, -0.22, 0.62), Vector3(0.24, -0.27, 0.5), Vector3(0.02, 0.02, 0.86), Vector3(-0.29, 0.26, 0.52),
	Vector3(0.28, 0.22, 0.66),
]
const SKY: float = 4.2
const GLOW: Color = Color("ff7a2a")
## Where the hand of the sword in the sky would be, then when it is stuck in the ground.
const SWORD: Vector2 = Vector2(3.7, 1.35)

var _size: Vector2i
var _fire: MultiMesh
var _ground: MultiMesh
var _danger: MultiMesh
var _comets: Array[MeshInstance3D] = []
var _swords: Array[MeshInstance3D] = []
var _comet_material: ShaderMaterial


static func create(size: Vector2i) -> TileEffects:
	var effects: TileEffects = TileEffects.new()
	effects._size = size
	effects._fire = effects._add(QuadMesh.new(), SpellFx.look(SpellFx.Shape.FLAME), 0.0, GLOW, FLAMES.size())
	var coals: PlaneMesh = PlaneMesh.new()
	coals.size = Vector2.ONE * 1.5
	effects._ground = effects._add(coals, SpellFx.look(SpellFx.Shape.STAIN), 0.012, Color(GLOW, 0.8))
	effects._danger = effects._add(Toon.frame(0.47, 0.1), Toon.flat(Color("ff4d3a")), 0.02)
	effects._comet_material = Toon.material(GLOW, 1.2)
	return effects


func update(board: BoardState) -> void:
	_light_flames(board.fire.keys())
	_fill(_ground, board.fire.keys())
	var hit: Dictionary[Vector2i, bool] = {}
	for strike: Dictionary in board.strikes:
		for tile: Vector2i in board.tiles_under(strike):
			hit[tile] = true
	_fill(_danger, hit.keys())
	var comets: Array[Dictionary] = board.strikes.filter(func(strike: Dictionary) -> bool: return not strike.has("way"))
	_show_swords(board, board.strikes.filter(func(strike: Dictionary) -> bool: return strike.has("way")))
	while _comets.size() < comets.size():
		var comet: MeshInstance3D = Toon.instance(Toon.sphere(0.34, 10), _comet_material)
		comet.add_child(SpellFx.burning_tail(GLOW))
		_comets.append(comet)
		add_child(comet)
	for i: int in _comets.size():
		_comets[i].visible = i < comets.size()
		if _comets[i].visible:
			_comets[i].position = WorldMap.place(comets[i]["pos"], _size) + Vector3.UP * SKY


## Point down over the middle of its line, its edges along it.
func _show_swords(board: BoardState, strikes: Array[Dictionary]) -> void:
	while _swords.size() < strikes.size():
		var sword: MeshInstance3D = MeshInstance3D.new()
		sword.mesh = CharacterAssembler.part(&"acc_greatsword")
		_swords.append(sword)
		add_child(sword)
	for i: int in _swords.size():
		_swords[i].visible = i < strikes.size()
		if _swords[i].visible:
			var way: Vector2i = strikes[i]["way"]
			_swords[i].position = WorldMap.place(board.middle_of(strikes[i]), _size) + Vector3.UP * SWORD.x
			_swords[i].basis = Basis(Vector3.UP, 0.0 if way.x != 0 else PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.25)


func drop_sword(middle: Vector2i, duration: float) -> void:
	var ground: Vector3 = WorldMap.place(middle, _size)
	for sword: MeshInstance3D in _swords:
		if sword.visible and sword.position.is_equal_approx(ground + Vector3.UP * SWORD.x):
			var tween: Tween = sword.create_tween()
			tween.tween_property(sword, "position", ground + Vector3.UP * SWORD.y, duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
			return


## The comet over this tile falls. SpellFx makes it burst.
func fall(tile: Vector2i, duration: float) -> void:
	var ground: Vector3 = WorldMap.place(tile, _size)
	for comet: MeshInstance3D in _comets:
		if comet.visible and comet.position.is_equal_approx(ground + Vector3.UP * SKY):
			var tween: Tween = comet.create_tween()
			tween.tween_property(comet, "position", ground, duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			return


## Number of tiles drawn on fire.
func burning() -> int:
	return _ground.visible_instance_count


func _light_flames(tiles: Array) -> void:
	_fire.visible_instance_count = tiles.size() * FLAMES.size()
	for i: int in tiles.size():
		var turn: Basis = Basis(Vector3.UP, PI / 2.0 * posmod(tiles[i].x * 3 + tiles[i].y, 4))
		for j: int in FLAMES.size():
			var flame: Vector3 = FLAMES[j]
			var at: Vector3 = WorldMap.place(tiles[i], _size) + turn * Vector3(flame.x, 0.0, flame.y) + Vector3.UP * flame.z * 0.42
			_fire.set_instance_transform(i * FLAMES.size() + j, Transform3D(Basis.from_scale(Vector3(flame.z, flame.z * 1.15, 1.0)), at))


## `tint` is for the materials of SpellFx. `each`: pieces per tile.
func _add(mesh: Mesh, material: Material, height: float, tint: Color = Color.WHITE, each: int = 1) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = _size.x * _size.y * each
	many.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = height
	if material is ShaderMaterial:
		node.set_instance_shader_parameter("tint", tint)
		node.set_instance_shader_parameter("life", 0.0)
	node.custom_aabb = AABB(Vector3(-_size.x, -1.0, -_size.y), Vector3(_size.x * 2.0, 3.0, _size.y * 2.0))
	add_child(node)
	return many


func _fill(many: MultiMesh, tiles: Array) -> void:
	many.visible_instance_count = tiles.size()
	for i: int in tiles.size():
		var turn: Basis = Basis(Vector3.UP, PI / 2.0 * posmod(tiles[i].x * 3 + tiles[i].y, 4))
		many.set_instance_transform(i, Transform3D(turn, WorldMap.place(tiles[i], _size)))
