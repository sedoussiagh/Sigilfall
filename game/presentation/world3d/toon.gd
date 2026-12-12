class_name Toon
extends RefCounted
## Makes the materials and simple meshes of the 3D view.

const SHADER: Shader = preload("res://assets/shaders/toon.gdshader")
const OUTLINE: Shader = preload("res://assets/shaders/outline.gdshader")
const SHELL: Shader = preload("res://assets/shaders/shell.gdshader")
## The same ones, for what is partly see-through.
const FADING: Dictionary[Shader, Shader] = {
	SHADER: preload("res://assets/shaders/toon_fade.gdshader"), SHELL: preload("res://assets/shaders/shell_fade.gdshader")}
const ARC_STEPS: int = 48

static var _outline: ShaderMaterial
static var _shell: ShaderMaterial
## Solid material to fading one, and back.
static var _twins: Dictionary[ShaderMaterial, ShaderMaterial] = {}


static func material(color: Color, glow: float = 0.0, outlined: bool = true) -> ShaderMaterial:
	var result: ShaderMaterial = ShaderMaterial.new()
	result.shader = SHADER
	result.set_shader_parameter("albedo", color)
	result.set_shader_parameter("glow", color)
	result.set_shader_parameter("glow_energy", glow)
	if outlined:
		if _outline == null:
			_outline = ShaderMaterial.new()
			_outline.shader = OUTLINE
		result.next_pass = _outline
	return result


## Outline already in the mesh (material M_Outline of the Blender models).
static func shell() -> ShaderMaterial:
	if _shell == null:
		_shell = ShaderMaterial.new()
		_shell.shader = SHELL
	return _shell


## Flat color, not affected by light.
static func flat(color: Color, additive: bool = false) -> StandardMaterial3D:
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	result.albedo_color = color
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0 or additive:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		result.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return result


## 1 = solid. Below, part of the pixels are left out.
static func fade(part: MeshInstance3D, value: float) -> void:
	part.set_instance_shader_parameter("fade", value)
	if part.material_override is ShaderMaterial:
		part.material_override = _twin(part.material_override, value < 1.0)
		return
	for i: int in part.get_surface_override_material_count():
		var now: ShaderMaterial = part.get_active_material(i) as ShaderMaterial
		if now != null and _twin(now, value < 1.0) != now:
			part.set_surface_override_material(i, _twin(now, value < 1.0))


static func _twin(now: ShaderMaterial, fading: bool) -> ShaderMaterial:
	if FADING.has(now.shader) != fading:
		return now
	if not _twins.has(now):
		var twin: ShaderMaterial = now.duplicate()
		twin.shader = FADING[now.shader]
		_twins[now] = twin
		_twins[twin] = now
	return _twins[now]


static func instance(mesh: Mesh, mesh_material: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mesh_material
	node.position = at
	return node


static func box(size: Vector3) -> BoxMesh:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return mesh


static func cylinder(bottom: float, top: float, height: float, sides: int = 16) -> CylinderMesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


static func sphere(radius: float, sides: int = 16) -> SphereMesh:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = maxi(1, sides / 2)
	return mesh


## Flat ring on the ground, in `dashes` pieces (1 = closed).
static func ring(inner: float, outer: float, dashes: int = 1) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i: int in ARC_STEPS:
		if dashes > 1 and fmod(float(i) * dashes / ARC_STEPS, 1.0) >= 0.6:
			continue
		var a: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / ARC_STEPS)
		var b: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 1) / ARC_STEPS)
		_quad(tool, a * inner, b * inner, b * outer, a * outer)
	return tool.commit()


## Square outline on the ground.
static func frame(half: float, thickness: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for side: int in 4:
		var turn: Basis = Basis(Vector3.UP, side * PI / 2.0)
		var inner: float = half - thickness
		_quad(tool, turn * Vector3(-half, 0, -half), turn * Vector3(half, 0, -half),
			turn * Vector3(inner, 0, -inner), turn * Vector3(-inner, 0, -inner))
	return tool.commit()


static func cross(half: float, thickness: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for turn: Basis in [Basis(Vector3.UP, PI / 4.0), Basis(Vector3.UP, -PI / 4.0)]:
		_quad(tool, turn * Vector3(-half, 0, -thickness), turn * Vector3(half, 0, -thickness),
			turn * Vector3(half, 0, thickness), turn * Vector3(-half, 0, thickness))
	return tool.commit()


static func square(half: float) -> PlaneMesh:
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = Vector2.ONE * half * 2.0
	return mesh


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(corner)
