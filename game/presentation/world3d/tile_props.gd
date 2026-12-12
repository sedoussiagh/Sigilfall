class_name TileProps
extends Node3D
## Barrels, cracked pillars and cracked slabs in 3D. They leave by themselves when the state changes.

const KIT: String = "res://assets/props/living/props_living.glb"
const PILLAR_HEIGHT: float = 2.2
const HEIGHTS: Dictionary[String, float] = {MapDef.BARREL: 0.8, MapDef.PILLAR: PILLAR_HEIGHT, MapDef.SLAB: 0.0}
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
	var node: MeshInstance3D = Toon.instance(PropKit.load_kit(KIT)[piece], null, WorldMap.place(tile, _size))
	node.rotation.y = PI / 2.0 * posmod(tile.x * 3 + tile.y, 4)
	add_child(node)
	_nodes[tile] = node
	_kinds[tile] = kind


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
