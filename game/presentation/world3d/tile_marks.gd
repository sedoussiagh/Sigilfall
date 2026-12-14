class_name TileMarks
extends Node3D
## Flat marks on the tiles: moves, range, targets, threat... One draw call per kind.

const HEIGHT: float = 0.015
const LOOK: Shader = preload("res://assets/shaders/mark.gdshader")
## How much each kind breathes; the others stay still.
## How much the middle of a tile is covered: the range must read on light sand.
const FILL: Dictionary[StringName, float] = {&"in_range": 0.8, &"blocked": 0.8}
const PULSE: Dictionary[StringName, float] = {&"reachable": 0.07, &"in_range": 0.06, &"area": 0.16, &"targets": 0.2, &"threat": 0.12}

var _size: Vector2i
var _kinds: Dictionary[StringName, MultiMeshInstance3D] = {}


static func create(size: Vector2i) -> TileMarks:
	var marks: TileMarks = TileMarks.new()
	marks._size = size
	marks._add(&"reachable", Toon.square(0.46), Color(Palette.REACH, 0.62))
	marks._add(&"enemy_moves", Toon.square(0.46), Color(Palette.REACH, 0.5))
	marks._add(&"enemy_moves_frame", Toon.frame(0.46, 0.05), Palette.REACH)
	marks._add(&"in_range", Toon.square(0.46), Color(Palette.SPELL_RANGE, 0.75))
	# Out of sight: a dark tile crossed out, apart from the range it would be in.
	marks._add(&"blocked", Toon.square(0.46), Color(0.05, 0.07, 0.12, 0.85))
	marks._add(&"blocked_cross", Toon.cross(0.26, 0.035), Color(0.85, 0.88, 0.95))
	marks._add(&"area", Toon.square(0.46), Color(Palette.DANGER, 0.6))
	marks._add(&"seen", Toon.square(0.4), Color(Palette.HEAL, 0.5))
	marks._add(&"unseen", Toon.cross(0.22, 0.03), Palette.DANGER)
	marks._add(&"targets", Toon.frame(0.46, 0.08), Color("ffb03b"))
	marks._add(&"threat", Toon.frame(0.46, 0.05), Palette.DANGER)
	marks._add(&"threat_cross", Toon.cross(0.16, 0.025), Palette.DANGER)
	# The way the hero will walk: the reach, in a darker green.
	marks._add(&"path", Toon.square(0.46), Color(Palette.REACH.darkened(0.55), 1.0))
	marks._add(&"hovered", Toon.frame(0.49, 0.04), Color(1, 1, 1, 0.9))
	return marks


func update(highlights: BoardHighlights, hovered: Vector2i) -> void:
	_fill(&"reachable", highlights.reachable.keys())
	_fill(&"enemy_moves", highlights.enemy_moves)
	_fill(&"enemy_moves_frame", highlights.enemy_moves)
	_fill(&"in_range", highlights.in_range)
	_fill(&"blocked", highlights.blocked)
	_fill(&"blocked_cross", highlights.blocked)
	_fill(&"area", highlights.area)
	_fill(&"seen", highlights.seen)
	_fill(&"unseen", highlights.unseen)
	_fill(&"targets", highlights.targets)
	_fill(&"threat", highlights.threat)
	_fill(&"threat_cross", highlights.threat)
	_fill(&"path", highlights.path)
	_fill(&"hovered", [] if hovered == BoardDisplay.NO_TILE else [hovered])


## Number of marks of this kind on the board.
func count(kind: StringName) -> int:
	return _kinds[kind].multimesh.visible_instance_count


func _add(kind: StringName, mesh: Mesh, color: Color) -> void:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = _size.x * _size.y
	many.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = LOOK
	paint.set_shader_parameter(&"color", color)
	paint.set_shader_parameter(&"style", 0 if mesh is PlaneMesh else 1)
	paint.set_shader_parameter(&"pulse", PULSE.get(kind, 0.0))
	paint.set_shader_parameter(&"fill", FILL.get(kind, 0.55))
	paint.render_priority = _kinds.size()
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = HEIGHT
	# The marks move around without the engine computing new bounds.
	node.custom_aabb = AABB(Vector3(-_size.x, -1.0, -_size.y), Vector3(_size.x * 2.0, 2.0, _size.y * 2.0))
	_kinds[kind] = node
	add_child(node)


func _fill(kind: StringName, tiles: Array) -> void:
	var many: MultiMesh = _kinds[kind].multimesh
	many.visible_instance_count = tiles.size()
	for i: int in tiles.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, WorldMap.place(tiles[i], _size)))
