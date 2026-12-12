class_name Horizon
extends RefCounted
## Far things around the board: rocks that come out of the mist. Made in code, different for each map seed.

## Broken lines from the foot to the top: height and radius, both as a share of the whole.
const SHAPES: Dictionary[StringName, Array] = {
	# Steep rock with a flat top.
	&"mesa": [Vector2(0.0, 1.0), Vector2(0.18, 0.78), Vector2(0.5, 0.66), Vector2(0.86, 0.6), Vector2(1.0, 0.42)],
	# Snowy mountain.
	&"peak": [Vector2(0.0, 1.0), Vector2(0.28, 0.66), Vector2(0.55, 0.38), Vector2(0.8, 0.17), Vector2(1.0, 0.0)],
	# Thin burnt spire.
	&"spire": [Vector2(0.0, 1.0), Vector2(0.12, 0.6), Vector2(0.4, 0.4), Vector2(0.72, 0.24), Vector2(1.0, 0.04)],
}
const SIDES: int = 9
## Side of the board, place along it (-1 to 1), distance from the board, height, radius.
const PLACES: Array[Array] = [
	[0, -1.35, 5.6, 5.4, 2.5], [0, -0.75, 8.4, 7.6, 3.2], [0, -0.1, 6.6, 5.2, 2.3], [0, 0.6, 8.0, 6.6, 2.9], [0, 1.3, 6.2, 4.8, 2.4],
	[1, -1.3, 6.4, 6.2, 2.6], [1, -0.5, 7.6, 7.4, 3.1], [1, 0.35, 6.0, 4.8, 2.2], [1, 1.2, 8.0, 6.8, 3.0],
	[2, -1.25, 6.0, 5.0, 2.4], [2, -0.6, 8.2, 7.4, 3.1], [2, 0.15, 6.4, 5.4, 2.3], [2, 0.8, 8.2, 6.8, 3.0], [2, 1.4, 5.8, 5.2, 2.4],
	[3, -1.2, 7.8, 7.0, 3.0], [3, -0.4, 6.0, 5.0, 2.2], [3, 0.45, 7.8, 7.2, 3.1], [3, 1.3, 6.2, 5.6, 2.5],
]


## `colors`: in the mist, on the sides, on the top.
static func mesh(shape: StringName, height: float, radius: float, colors: Array, random: RandomNumberGenerator) -> ArrayMesh:
	var rings: Array[PackedVector3Array] = []
	var lean: Vector2 = Vector2(random.randf_range(-0.12, 0.12), random.randf_range(-0.12, 0.12)) * height
	for level: Vector2 in SHAPES[shape]:
		var ring: PackedVector3Array = []
		for i: int in SIDES:
			var angle: float = TAU * (i + random.randf_range(-0.28, 0.28)) / SIDES
			var out: float = radius * level.y * random.randf_range(0.82, 1.16)
			var up: float = height * level.x + (random.randf_range(-0.05, 0.05) * height if level.x > 0.0 else 0.0)
			ring.append(Vector3(cos(angle) * out + lean.x * level.x, up, sin(angle) * out + lean.y * level.x))
		rings.append(ring)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for level: int in rings.size() - 1:
		for i: int in SIDES:
			var next: int = (i + 1) % SIDES
			_face(tool, [rings[level][i], rings[level + 1][i], rings[level][next]], height, colors, random)
			_face(tool, [rings[level][next], rings[level + 1][i], rings[level + 1][next]], height, colors, random)
	var top: PackedVector3Array = rings.back()
	var middle: Vector3 = Vector3.ZERO
	for corner: Vector3 in top:
		middle += corner / SIDES
	for i: int in SIDES:
		_face(tool, [top[i], middle, top[(i + 1) % SIDES]], height, colors, random)
	tool.generate_normals()
	return tool.commit()


static func _face(tool: SurfaceTool, corners: Array, height: float, colors: Array, random: RandomNumberGenerator) -> void:
	var tone: float = random.randf_range(-0.05, 0.05)
	var level: float = (corners[0].y + corners[1].y + corners[2].y) / 3.0 / height
	var body: Color = colors[2] if level > 0.7 + tone * 2.0 else colors[1]
	body = body.lightened(tone) if tone > 0.0 else body.darkened(-tone)
	corners.reverse()
	for corner: Vector3 in corners:
		# The foot melts into the mist.
		tool.set_color(body.lerp(colors[0], 1.0 - smoothstep(0.0, 0.42, corner.y / height)).srgb_to_linear())
		tool.add_vertex(corner)
