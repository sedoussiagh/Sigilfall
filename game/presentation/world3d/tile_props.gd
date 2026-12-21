class_name TileProps
extends Node3D
## Barrels, cracked pillars and cracked slabs in 3D. They leave by themselves when the state changes.

const KIT: String = "res://assets/props/living/props_living.glb"
const PILLAR_HEIGHT: float = 2.2
const HEIGHTS: Dictionary[String, float] = {MapDef.BARREL: 0.8, MapDef.PILLAR: PILLAR_HEIGHT, MapDef.SLAB: 0.0}
## In the tactical mode a slab is a floor tile, a little smaller (the dark of the chasm shows around it) and cracked all over.
const PLAIN_CRACK: Color = Color("2b2f38")
const PLAIN_CHIP: Color = Color("c3c8cf")
const PLAIN_SLAB_SIZE: float = 0.86
## Just over the black square of the chasm that waits under it (TacticalMap), level with the floor.
const PLAIN_SLAB_TOP: float = 0.015
## Cracks of the plain slab, from near the middle to the edges: angle of each branch, then its zigzag.
const PLAIN_BRANCHES: Array[float] = [0.3, 1.5, 2.6, 3.7, 5.0]
const PLAIN_ZIGZAG: Array[float] = [0.35, -0.45, 0.3]
## Where the ruins of a pillar go: under the floor.
const DEEP: float = -1.6
const SINK: float = 0.5
## Half the width of the dark patch at the foot of a barrel or a pillar.
const CONTACT: float = 0.6

## No animation: views opened in the middle of a match, and tests.
var instant: bool = false

var _size: Vector2i
var _theme: StringName
var _nodes: Dictionary[Vector2i, MeshInstance3D] = {}
var _kinds: Dictionary[Vector2i, String] = {}
## The dark patches at the foot of the barrels and pillars: one draw for all.
var _contacts: MultiMeshInstance3D


static func create(map: MapDef) -> TileProps:
	var props: TileProps = TileProps.new()
	props._size = map.size
	props._theme = map.theme
	props._contacts = MultiMeshInstance3D.new()
	props._contacts.multimesh = MultiMesh.new()
	props._contacts.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	props._contacts.multimesh.mesh = Toon.square(CONTACT)
	props._contacts.material_override = Toon.contact_material(false)
	props._contacts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.add_child(props._contacts)
	return props


func update(board: BoardState) -> void:
	for tile: Vector2i in _nodes.keys():
		if not board.props.has(tile) or board.props[tile]["kind"] != _kinds[tile]:
			_remove(tile)
	for tile: Vector2i in board.props:
		if not _nodes.has(tile):
			_add(tile, board.props[tile]["kind"])
	_place_contacts()


func count(kind: String) -> int:
	return _kinds.values().count(kind)


## The pillar of this tile tips over, then breaks on the ground.
func topple(tile: Vector2i, direction: Vector2i, duration: float) -> void:
	if not _nodes.has(tile) or duration <= 0.0:
		return
	var pillar: MeshInstance3D = _nodes[tile]
	_nodes.erase(tile)
	_kinds.erase(tile)
	_place_contacts()
	var axis: Vector3 = Vector3.UP.cross(Vector3(direction.x, 0.0, direction.y)).normalized()
	var foot: Vector3 = pillar.position + Vector3(direction.x, 0.0, direction.y) * 0.3
	var start: Transform3D = pillar.transform
	var lean: Callable = func(angle: float) -> void:
		var turn: Basis = Basis(axis, angle)
		pillar.transform = Transform3D(turn * start.basis, foot + turn * (start.origin - foot))
	var tween: Tween = pillar.create_tween()
	tween.tween_method(lean, 0.0, PI * 0.48, duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(duration * 0.8)
	tween.tween_property(pillar, "position:y", DEEP, SINK).set_ease(Tween.EASE_IN)
	tween.tween_callback(pillar.queue_free)


## A pillar in front of a hero becomes see-through.
func reveal(points: Array[Vector3], camera: Vector3) -> void:
	for tile: Vector2i in _nodes:
		if _kinds[tile] == MapDef.PILLAR:
			Toon.fade(_nodes[tile], WorldMap.SEE_THROUGH if WorldMap.hides(tile, _size, PILLAR_HEIGHT, points, camera) else 1.0)


func _add(tile: Vector2i, kind: String) -> void:
	var piece: StringName = kind if kind == MapDef.BARREL else "%s_%s" % [kind, _theme]
	var node: MeshInstance3D = _plain_slab(tile) if kind == MapDef.SLAB and GameSettings.tactical \
		else Toon.instance(PropKit.load_kit(KIT)[piece], null, WorldMap.place(tile, _size))
	node.rotation.y = PI / 2.0 * posmod(tile.x * 3 + tile.y, 4)
	add_child(node)
	_nodes[tile] = node
	_kinds[tile] = kind


func _plain_slab(tile: Vector2i) -> MeshInstance3D:
	var floor: Color = TacticalMap.FLOOR[(tile.x + tile.y) % 2]
	var slab: MeshInstance3D = Toon.instance(Toon.box(Vector3(PLAIN_SLAB_SIZE, 0.12, PLAIN_SLAB_SIZE)), Toon.material(floor.darkened(0.06)),
		WorldMap.place(tile, _size) + Vector3.UP * (PLAIN_SLAB_TOP - 0.06))
	var crack: StandardMaterial3D = Toon.flat(PLAIN_CRACK)
	var chip: StandardMaterial3D = Toon.flat(PLAIN_CHIP)
	var turn: float = float(posmod(tile.x * 5 + tile.y * 3, 8)) * 0.4
	var heart: Vector2 = Vector2(0.06, -0.04).rotated(turn)
	for i: int in PLAIN_BRANCHES.size():
		# Each branch zigzags from the heart to the edge, thinner as it goes.
		var way: float = PLAIN_BRANCHES[i] + turn
		var from: Vector2 = heart
		var reach: float = 0.44 if i % 2 == 0 else 0.34
		for step: int in PLAIN_ZIGZAG.size():
			var to: Vector2 = heart + Vector2.from_angle(way + PLAIN_ZIGZAG[step] * (1.0 if i % 2 == 0 else -1.0)) * reach * (step + 1) / PLAIN_ZIGZAG.size()
			slab.add_child(_crack_line(from, to, 0.055 - step * 0.012, crack))
			from = to
	# Bright chips along the main branch: the edge of the broken stone catches the light.
	for i: int in 2:
		slab.add_child(_crack_line(heart + Vector2(0.03, 0.03), heart + Vector2.from_angle(PLAIN_BRANCHES[i * 2] + turn) * 0.2 + Vector2(0.03, 0.03), 0.012, chip))
	return slab


func _crack_line(from: Vector2, to: Vector2, width: float, look: Material) -> MeshInstance3D:
	var middle: Vector2 = (from + to) * 0.5
	var line: MeshInstance3D = Toon.instance(Toon.box(Vector3(from.distance_to(to) + width, 0.01, width)), look, Vector3(middle.x, 0.061, middle.y))
	line.rotation.y = -(to - from).angle()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return line


func _place_contacts() -> void:
	var feet: Array[Vector2i] = []
	for tile: Vector2i in _nodes:
		if HEIGHTS[_kinds[tile]] > 0.0:
			feet.append(tile)
	_contacts.multimesh.instance_count = feet.size()
	for i: int in feet.size():
		_contacts.multimesh.set_instance_transform(i, Transform3D(Basis(), WorldMap.place(feet[i], _size) + Vector3.UP * Toon.CONTACT_HEIGHT))


## The slabs again, for the mode that is on now (tactical or not).
func rebuild(board: BoardState) -> void:
	for tile: Vector2i in _nodes:
		_nodes[tile].queue_free()
	_nodes.clear()
	_kinds.clear()
	update(board)


func _remove(tile: Vector2i) -> void:
	var node: MeshInstance3D = _nodes[tile]
	var kind: String = _kinds[tile]
	_nodes.erase(tile)
	_kinds.erase(tile)
	if instant or kind != MapDef.SLAB:
		node.queue_free()
		return
	var tween: Tween = node.create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(node, "position:y", DEEP, SINK)
	tween.tween_property(node, "rotation:x", 0.7, SINK)
	tween.chain().tween_callback(node.queue_free)
