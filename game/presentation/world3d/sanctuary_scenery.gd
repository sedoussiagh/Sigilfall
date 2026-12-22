class_name SanctuaryScenery
extends ScenicMap
## The Sanctuary of Sigils (doc 19 §4): one scene made in Blender (tools/blender/plaza.sh game), not built from tiles.
## Its walk mask, game/data/plaza.map.json, comes from the same script. Colors are on the vertices, as for every prop;
## objects named water_* get the water of the maps, spin_* turn slowly and float.

const SCENE: String = "res://assets/props/plaza/sanctuary.glb"
const SKY: Color = Color("173d43")
const AMBIENT: Color = Color("7f9fc4")
const SUN_COLOR: Color = Color("ffe0ac")
const WATER_TONES: Array[Color] = [Color("1d5560"), Color("4a9594")]
const SEA_TONES: Array[Color] = [Color("17414a"), Color("2f6f73")]
## Height of the sea under the island (SEA in build_plaza.py).
const SEA_LEVEL: float = -8.2
const SEA_SIZE: float = 420.0
## Turns a second and float of what turns.
const SPIN: float = 0.35
const FLOAT: float = 0.12

var life: PlazaLife = PlazaLife.new()
var _spinning: Array[Node3D] = []
var _clock: float = 0.0


func _build() -> void:
	_colors = THEMES[&"temple"]
	var scene: PackedScene = load(SCENE)
	if scene != null:
		var root: Node3D = scene.instantiate()
		add_child(root)
		for part: Node in root.find_children("*", "MeshInstance3D", true, false):
			_dress(part)
		# Where life goes: mark_<kind>_<n>, empties of the scene.
		var marks: Dictionary[String, Array] = {}
		for node: Node in root.find_children("mark_*", "Node3D", true, false):
			var kind: String = String(node.name).get_slice("_", 1)
			if not marks.has(kind):
				marks[kind] = []
			marks[kind].append((node as Node3D).global_transform.origin if node.is_inside_tree() else (node as Node3D).position)
		add_child(life)
		life.setup(marks)
	var sea: PlaneMesh = PlaneMesh.new()
	sea.size = Vector2.ONE * SEA_SIZE
	var water: MeshInstance3D = Toon.instance(sea, _water(SEA_TONES), Vector3(0.0, SEA_LEVEL, 0.0))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	_add_light(SKY, 1.3, AMBIENT, 0.62, SUN_COLOR)


func _dress(part: MeshInstance3D) -> void:
	var holder: Node3D = part if part.name.begins_with("water") or part.name.begins_with("spin") else part.get_parent() as Node3D
	var name_of: String = part.name if part.name.contains("_") else String(holder.name)
	if name_of.begins_with("water"):
		part.material_override = _water(WATER_TONES)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	PropKit.use_game_materials(part.mesh)
	if name_of.begins_with("spin"):
		_spinning.append(part)
		part.set_meta("rest", part.position)
	if name_of in ["ground", "paths", "sigil_floor", "gate_floor", "ring_floor", "flowers", "pond_shore"]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What turns turns around its own middle, not the middle of the island.
func _ready() -> void:
	for part: Node3D in _spinning:
		var middle: Vector3 = (part as MeshInstance3D).get_aabb().get_center()
		var pivot: Node3D = Node3D.new()
		pivot.position = Vector3(middle.x, 0.0, middle.z)
		part.get_parent().add_child(pivot)
		part.reparent(pivot, false)
		part.position = Vector3(-middle.x, 0.0, -middle.z)
		pivot.set_meta("rest", pivot.position)
		_spinning[_spinning.find(part)] = pivot


func _process(delta: float) -> void:
	if GameSettings.reduce_motion:
		return
	_clock += delta
	for pivot: Node3D in _spinning:
		pivot.rotate_y(delta * SPIN)
		pivot.position = pivot.get_meta("rest") + Vector3.UP * sin(_clock * 1.3) * FLOAT
