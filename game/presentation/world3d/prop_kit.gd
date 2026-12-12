class_name PropKit
extends RefCounted
## Meshes of a .glb made by tools/blender/, with the game's materials.

static var _kits: Dictionary[String, Dictionary] = {}
static var _solid: ShaderMaterial


## Every mesh of the file, by name.
static func load_kit(path: String) -> Dictionary:
	if not _kits.has(path):
		var meshes: Dictionary[StringName, Mesh] = {}
		var scene: Node = (load(path) as PackedScene).instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			use_game_materials(node.mesh)
			meshes[StringName(node.name)] = node.mesh
		scene.free()
		_kits[path] = meshes
	return _kits[path]


## The models only name their materials: M_Outline is the dark shell, everything else is toon.
static func use_game_materials(mesh: Mesh) -> void:
	if _solid == null:
		_solid = Toon.material(Color.WHITE, 0.0, false)
	for surface: int in mesh.get_surface_count():
		var source: Material = mesh.surface_get_material(surface)
		var is_outline: bool = source != null and source.resource_name == "M_Outline"
		mesh.surface_set_material(surface, Toon.shell() if is_outline else _solid)
