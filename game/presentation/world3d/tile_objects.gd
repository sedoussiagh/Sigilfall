class_name TileObjects
extends Node3D
## What the spells of Warden and Shade leave on the board: ice walls, smoke and the shadow.
## They appear and disappear by themselves when the state changes.

const ICE: Color = Color("8fd6f7")
const FROST: Color = Color("dff6ff")
const SMOKE: Color = Color("54467c")
const DARK: Color = Color("3a1f78")
const TRAP: Color = Color("b48cff")
const TEETH: int = 8
const RISE: float = 0.28
const BREAK: float = 0.3
const WALL_HEIGHT: float = 1.25
## Place, height, radius and lean of each crystal of a wall tile.
const CRYSTALS: Array[Array] = [
	[Vector2(0.0, 0.0), 1.25, 0.3, Vector2(0.0, 0.04)], [Vector2(-0.28, 0.1), 0.95, 0.22, Vector2(-0.12, 0.05)],
	[Vector2(0.28, -0.08), 1.05, 0.23, Vector2(0.12, -0.06)], [Vector2(-0.12, -0.28), 0.7, 0.18, Vector2(-0.06, -0.16)],
	[Vector2(0.14, 0.3), 0.75, 0.19, Vector2(0.05, 0.16)]]
## x, height, z and size of each puff of a smoke tile.
const PUFFS: Array[Vector4] = [
	Vector4(-0.24, 0.32, 0.18, 1.05), Vector4(0.26, 0.42, -0.2, 1.0), Vector4(0.0, 0.85, 0.02, 0.9)]

## No animation: views opened in the middle of a match, and tests.
var instant: bool = false

var _size: Vector2i
var _walls: Dictionary[Vector2i, MeshInstance3D] = {}
var _wall_hp: Dictionary[Vector2i, int] = {}
const SPEAR_LINE: Color = Color("5fe6d6")

var _wall_mesh: ArrayMesh
var _ice: ShaderMaterial
var _smoke: MultiMesh
var _smoke_node: MultiMeshInstance3D
var _shadows: Array[HeroModel] = [null, null]
var _traps: Array[Node3D] = []
## Per player: the planted spear and the line it would follow back. Null until it is first planted.
var _spears: Array[MeshInstance3D] = [null, null]
var _lines: Array[MeshInstance3D] = [null, null]
var _rings: Array[MeshInstance3D] = [null, null]


static func create(size: Vector2i) -> TileObjects:
	var objects: TileObjects = TileObjects.new()
	objects._size = size
	objects._wall_mesh = _crystal_mesh()
	objects._ice = Toon.material(ICE, 0.35, false)
	objects._smoke = MultiMesh.new()
	objects._smoke.transform_format = MultiMesh.TRANSFORM_3D
	objects._smoke.mesh = QuadMesh.new()
	objects._smoke.instance_count = size.x * size.y * 2 * PUFFS.size()
	objects._smoke.visible_instance_count = 0
	objects._smoke_node = MultiMeshInstance3D.new()
	objects._smoke_node.multimesh = objects._smoke
	objects._smoke_node.material_override = SpellFx.look(SpellFx.Shape.PUFF)
	objects._smoke_node.set_instance_shader_parameter("tint", Color(SMOKE, 0.5))
	objects._smoke_node.set_instance_shader_parameter("life", 0.0)
	objects._smoke_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	objects._smoke_node.custom_aabb = AABB(Vector3(-size.x, -1.0, -size.y), Vector3(size.x * 2.0, 4.0, size.y * 2.0))
	objects.add_child(objects._smoke_node)
	return objects


## `traps`: only those this window may show.
## `heroes`: where the heroes are drawn, in tiles.
func update(shown: MatchState, traps: Array[Dictionary] = [], heroes: Array[Vector2] = []) -> void:
	_show_traps(traps)
	for tile: Vector2i in _walls.keys():
		if not shown.board.walls.has(tile):
			_break(tile)
	for tile: Vector2i in shown.board.walls:
		_show_wall(tile, shown.board.walls[tile]["hp"])
	var smoke: Array = shown.board.smoke.keys()
	_smoke.visible_instance_count = smoke.size() * PUFFS.size()
	for i: int in smoke.size():
		var turn: Basis = Basis(Vector3.UP, PI / 2.0 * posmod(smoke[i].x * 3 + smoke[i].y, 4))
		for j: int in PUFFS.size():
			var puff: Vector4 = PUFFS[j]
			var at: Vector3 = WorldMap.place(smoke[i], _size) + turn * Vector3(puff.x, puff.y, puff.z)
			_smoke.set_instance_transform(i * PUFFS.size() + j, Transform3D(Basis.from_scale(Vector3.ONE * puff.w), at))
	for unit: UnitState in shown.units:
		_show_shadow(unit)
		_show_spear(unit, heroes[unit.player] if unit.player < heroes.size() else Vector2(unit.pos))


func _show_traps(traps: Array[Dictionary]) -> void:
	while _traps.size() < traps.size():
		_traps.append(_new_trap())
		add_child(_traps.back())
	for i: int in _traps.size():
		_traps[i].visible = i < traps.size()
		if _traps[i].visible:
			_traps[i].position = WorldMap.place(traps[i]["pos"], _size) + Vector3.UP * 0.03


## A ring of teeth on the ground.
static func _new_trap() -> Node3D:
	var trap: Node3D = Node3D.new()
	trap.add_child(Toon.instance(Toon.ring(0.28, 0.36), Toon.flat(TRAP), Vector3.ZERO))
	for i: int in TEETH:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / TEETH)
		var tooth: MeshInstance3D = Toon.instance(Toon.cylinder(0.06, 0.0, 0.26, 4), Toon.material(FROST, 0.1), way * 0.32 + Vector3.UP * 0.12)
		tooth.basis = Basis(way.cross(Vector3.UP).normalized(), 0.5)
		trap.add_child(tooth)
	return trap


func traps_shown() -> int:
	return _traps.filter(func(trap: Node3D) -> bool: return trap.visible).size()


## Number of ice walls standing.
func walls() -> int:
	return _walls.size()


func smoke_tiles() -> int:
	@warning_ignore("integer_division")
	return _smoke.visible_instance_count / PUFFS.size()


func shadow_of(player: int) -> HeroModel:
	return _shadows[player]


## Ring that spreads on the ground, then fades.
func wave(tile: Vector2, radius: float, color: Color, duration: float) -> void:
	if duration <= 0.0:
		return
	var ring: MeshInstance3D = Toon.instance(
		Toon.ring(0.82, 1.0), Toon.flat(Color(color, 0.9)), WorldMap.place(tile, _size) + Vector3.UP * 0.08)
	ring.scale = Vector3.ONE * 0.2
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var tween: Tween = ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3.ONE * radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring.material_override, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ring.queue_free)


## Frost left on the ground by a slide.
func trail(from: Vector2, to: Vector2, duration: float) -> void:
	if duration <= 0.0 or from.is_equal_approx(to):
		return
	var along: bool = absf(to.x - from.x) > absf(to.y - from.y)
	var length: float = from.distance_to(to) + 0.6
	var strip: MeshInstance3D = Toon.instance(
		Toon.box(Vector3(length if along else 0.5, 0.02, 0.5 if along else length)), Toon.flat(Color(FROST, 0.65)),
		WorldMap.place((from + to) * 0.5, _size) + Vector3.UP * 0.03)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
	var tween: Tween = strip.create_tween()
	tween.tween_interval(duration)
	tween.tween_property(strip.material_override, "albedo_color:a", 0.0, duration * 2.0)
	tween.tween_callback(strip.queue_free)


## Two crossed cuts over a unit.
func slash(tile: Vector2, color: Color, delay: float, duration: float) -> void:
	if duration <= 0.0:
		return
	for lean: float in [0.7, -0.7]:
		var cut: MeshInstance3D = Toon.instance(
			Toon.box(Vector3(0.07, 1.5, 0.07)), Toon.flat(Color(color, 0.95)), WorldMap.place(tile, _size) + Vector3.UP * 1.0)
		cut.rotation = Vector3(lean, 0.0, lean)
		cut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cut.scale = Vector3(1.0, 0.01, 1.0)
		cut.hide()
		add_child(cut)
		var tween: Tween = cut.create_tween()
		tween.tween_interval(delay)
		tween.tween_callback(cut.show)
		tween.tween_property(cut, "scale", Vector3.ONE, duration * 0.25)
		tween.tween_property(cut.material_override, "albedo_color:a", 0.0, duration)
		tween.tween_callback(cut.queue_free)


func _show_wall(tile: Vector2i, hp: int) -> void:
	if not _walls.has(tile):
		var wall: MeshInstance3D = Toon.instance(_wall_mesh, _ice, WorldMap.place(tile, _size))
		wall.rotation.y = PI / 2.0 * posmod(tile.x + tile.y * 2, 4)
		add_child(wall)
		_walls[tile] = wall
		if not instant:
			wall.scale.y = 0.05
			wall.create_tween().tween_property(wall, "scale:y", 1.0, RISE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif hp < _wall_hp[tile]:
		# Cracked: it leans, and turns white.
		_walls[tile].material_override = Toon.material(FROST, 0.15, false)
		_walls[tile].rotation.z = 0.1
	_wall_hp[tile] = hp


func _break(tile: Vector2i) -> void:
	var wall: MeshInstance3D = _walls[tile]
	_walls.erase(tile)
	_wall_hp.erase(tile)
	if instant:
		wall.queue_free()
		return
	wave(Vector2(tile), 1.4, FROST, BREAK * 1.5)
	var tween: Tween = wall.create_tween()
	tween.tween_property(wall, "scale", Vector3(1.5, 0.02, 1.5), BREAK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(wall.queue_free)


## Building a hero takes several frames: better before the fight than in it.
func prepare_shadow(unit: UnitState) -> void:
	if _shadows[unit.player] == null:
		_shadows[unit.player] = HeroModel.create(unit.class_id, unit.player, true)
		_shadows[unit.player].make_shadow(DARK)
		_shadows[unit.player].hide()
		add_child(_shadows[unit.player])


func _show_shadow(unit: UnitState) -> void:
	if not unit.has_shadow():
		if _shadows[unit.player] != null:
			_shadows[unit.player].hide()
		return
	prepare_shadow(unit)
	_shadows[unit.player].show()
	_shadows[unit.player].position = WorldMap.place(unit.shadow, _size)


## Both players see it, and the line on the ground: whoever stands on it when it is called back is hurt.
func _show_spear(unit: UnitState, hero: Vector2) -> void:
	var i: int = unit.player
	if unit.is_spear_planted() and _spears[i] == null:
		_spears[i] = MeshInstance3D.new()
		_spears[i].mesh = CharacterAssembler.part(&"acc_spear")
		add_child(_spears[i])
		var ring: MeshInstance3D = Toon.instance(Toon.ring(0.24, 0.33), Toon.flat(SPEAR_LINE), Vector3.ZERO)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings[i] = ring
		add_child(ring)
		_lines[i] = Toon.instance(Toon.box(Vector3(0.16, 0.012, 1.0)), Toon.flat(Color(SPEAR_LINE, 0.8)), Vector3.ZERO)
		_lines[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_lines[i])
	if _spears[i] == null:
		return
	_spears[i].visible = unit.is_spear_planted()
	_rings[i].visible = unit.is_spear_planted()
	_lines[i].visible = unit.is_spear_planted() and not hero.is_equal_approx(Vector2(unit.spear))
	if not unit.is_spear_planted():
		return
	var foot: Vector3 = WorldMap.place(unit.spear, _size)
	_spears[i].position = foot + Vector3.UP * 1.15
	_rings[i].position = foot + Vector3.UP * 0.04
	# Point down, the shaft leans towards whoever threw it.
	var gap: Vector3 = WorldMap.place(hero, _size) - foot
	_spears[i].basis = Basis(Vector3.UP, atan2(gap.x, gap.z)) * Basis(Vector3.RIGHT, PI / 2.0 + 0.3) * Basis.from_scale(Vector3(1.5, 1.5, 1.1))
	if _lines[i].visible:
		_lines[i].position = foot + gap * 0.5 + Vector3.UP * 0.035
		_lines[i].basis = Basis(Vector3.UP, atan2(gap.x, gap.z)) * Basis.from_scale(Vector3(1.0, 1.0, gap.length()))


func _process(_delta: float) -> void:
	if _smoke.visible_instance_count > 0:
		_smoke_node.position.y = sin(Time.get_ticks_msec() * 0.0012) * 0.05


## Pointed six-sided crystals.
static func _crystal_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for crystal: Array in CRYSTALS:
		var foot: Vector3 = Vector3(crystal[0].x, 0.0, crystal[0].y)
		var lean: Vector3 = Vector3(crystal[3].x, 0.0, crystal[3].y)
		var neck: Vector3 = foot + lean * 0.7 + Vector3.UP * crystal[1] * 0.72
		var tip: Vector3 = foot + lean + Vector3.UP * crystal[1]
		for i: int in 6:
			var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0) * crystal[2]
			var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 6.0) * crystal[2]
			# Sides in turn lighter and darker, so the crystal shows its edges.
			tool.set_color(Color.WHITE.darkened(0.16 * (i % 3)))
			for corner: Vector3 in [foot + a, neck + a * 0.9, foot + b, foot + b, neck + a * 0.9, neck + b * 0.9,
					neck + a * 0.9, tip, neck + b * 0.9]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()
