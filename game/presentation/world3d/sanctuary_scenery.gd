class_name SanctuaryScenery
extends WorldMap
## The Sanctuary of Sigils (doc 19 §4): one scene made in Blender (tools/blender/plaza.sh game), not built from tiles.
## Its walk mask, game/data/plaza.map.json, comes from the same script. Block-out: plain shapes in the colors of their use.

const SCENE: String = "res://assets/props/plaza/sanctuary.glb"
## The sky and the sea far below.
const SKY: Color = Color("173d43")
const AMBIENT: Color = Color("7f9fc4")
const SUN_COLOR: Color = Color("ffe0ac")
## What glows in Blender glows here (Sigil, braziers): a little, under the halo of high quality.
const GLOW: float = 1.5


func _build() -> void:
	var scene: PackedScene = load(SCENE)
	if scene == null:
		return
	var root: Node3D = scene.instantiate()
	add_child(root)
	_toon(root)
	_add_light(SKY, 1.3, AMBIENT, 0.62, SUN_COLOR)


## The colors of Blender with the two light bands of the game, shared by color.
func _toon(node: Node) -> void:
	var made: Dictionary[String, ShaderMaterial] = {}
	for part: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_part: MeshInstance3D = part
		for surface: int in mesh_part.mesh.get_surface_count():
			var source: BaseMaterial3D = mesh_part.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null:
				continue
			var glow: float = GLOW if source.emission_enabled else 0.0
			var key: String = source.albedo_color.to_html() + str(glow)
			if not made.has(key):
				made[key] = Toon.material(source.albedo_color, glow, false)
			mesh_part.set_surface_override_material(surface, made[key])
