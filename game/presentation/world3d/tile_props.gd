class_name TileProps
extends Node3D
## Barrels, cracked pillars and cracked slabs in 3D. They leave by themselves when the state changes.

const KIT: String = "res://assets/props/living/props_living.glb"
const PILLAR_HEIGHT: float = 2.2
const HEIGHTS: Dictionary[String, float] = {MapDef.BARREL: 0.8, MapDef.PILLAR: PILLAR_HEIGHT, MapDef.SLAB: 0.0}
## In the tactical mode a slab is a plain tile of its own: sand, cracked.
## Walkable like the floor, but not grey like it, and not black like a chasm.
const PLAIN_SLAB: Color = Color("b8935a")
const PLAIN_CRACK: Color = Color("3a2c1c")
## Just over the black square of the chasm that waits under it (TacticalMap), level with the floor.
const PLAIN_SLAB_TOP: float = 0.015
## Cracks of the plain slab: middle, length, angle.
const PLAIN_CRACKS: Array[Vector3] = [Vector3(-0.08, 0.05, 0.62), Vector3(0.14, -0.1, 0.34), Vector3(-0.2, -0.16, 0.26)]
const PLAIN_ANGLES: Array[float] = [0.6, -0.9, 1.9]
## Where the ruins of a pillar go: under the floor.
const DEEP: float = -1.6
const SINK: float = 0.5

## No animation: views opened in the middle of a match, and tests.
var instant: bool = false

var _size: Vector2i
var _theme: StringName
var _nodes: Dictionary[Vector2i, MeshInstance3D] = {}
var _kinds: Dictionary[Vector2i, String] = {}


static func create(map: MapDef) -> TileProps:
	var props: TileProps = TileProps.new()
	props._size = map.size
	props._theme = map.theme
	return props


func update(board: BoardState) -> void:
	for tile: Vector2i in _nodes.keys():
		if not board.props.has(tile) or board.props[tile]["kind"] != _kinds[tile]:
			_remove(tile)
	for tile: Vector2i in board.props:
		if not _nodes.has(tile):
			_add(tile, board.props[tile]["kind"])


func count(kind: String) -> int:
	return _kinds.values().count(kind)


## The pillar of this tile tips over, then breaks on the ground.
func topple(tile: Vector2i, direction: Vector2i, duration: float) -> void:
	if not _nodes.has(tile) or duration <= 0.0:
		return
	var pillar: MeshInstance3D = _nodes[tile]
	_nodes.erase(tile)
	_kinds.erase(tile)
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
	var slab: MeshInstance3D = Toon.instance(Toon.box(Vector3(0.9, 0.12, 0.9)), Toon.material(PLAIN_SLAB),
		WorldMap.place(tile, _size) + Vector3.UP * (PLAIN_SLAB_TOP - 0.06))
	var crack: StandardMaterial3D = Toon.flat(PLAIN_CRACK)
	for i: int in PLAIN_CRACKS.size():
		var line: MeshInstance3D = Toon.instance(Toon.box(Vector3(PLAIN_CRACKS[i].z, 0.01, 0.035)), crack,
			Vector3(PLAIN_CRACKS[i].x, 0.061, PLAIN_CRACKS[i].y))
		line.rotation.y = PLAIN_ANGLES[i]
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slab.add_child(line)
	return slab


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
