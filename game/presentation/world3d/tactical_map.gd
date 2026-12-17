class_name TacticalMap
extends WorldMap
## Plain board without decoration: two floor tones, blocks for obstacles, holes, tufts of blades for tall grass.

const FLOOR: Array[Color] = [Color("9aa0a8"), Color("8a9099")]
const GRASS_FLOOR: Color = Color("5f9a55")
const BLOCK: Color = Color("4a4f5b")
const BLOCK_HEIGHT: float = 0.7
const GRASS_HEIGHT: float = 0.45
## Two greens, so a tuft reads as many blades.
const BLADES: Array[Color] = [Color("7fc46a"), Color("4f8f45")]
## Blades in each tuft: where on the tile, height.
const TUFT: Array[Vector3] = [Vector3(-0.26, -0.24, 1.0), Vector3(0.05, -0.3, 0.8), Vector3(0.28, -0.18, 0.95), Vector3(-0.3, 0.06, 0.85),
	Vector3(-0.02, 0.0, 1.1), Vector3(0.27, 0.1, 0.8), Vector3(-0.2, 0.3, 0.9), Vector3(0.1, 0.28, 1.0), Vector3(0.32, 0.34, 0.7)]
const BACKGROUND: Color = Color("1b1e26")


func _build() -> void:
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	var holes: Array[Transform3D] = []
	var marks: Array[Transform3D] = []
	var grass: Array[Transform3D] = []
	var grass_colors: Array[Color] = []
	var block: ShaderMaterial = Toon.material(BLOCK)
	for tile: Vector2i in map.all_tiles():
		var at: Vector3 = place(tile, map.size)
		var flat: Transform3D = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.006)
		match MapDef.CHASM if _is_hole(tile) else map.at(tile):
			MapDef.CHASM:
				holes.append(flat)
				continue
			MapDef.WALL:
				_add_obstacle(tile, Toon.instance(Toon.box(Vector3(0.94, BLOCK_HEIGHT, 0.94)), block, at + Vector3.UP * BLOCK_HEIGHT * 0.5))
			MapDef.GRASS:
				_tuft(tile, at, grass, grass_colors)
		spots.append(Transform3D(Basis.IDENTITY, at + Vector3.DOWN * 0.15))
		colors.append(GRASS_FLOOR if map.at(tile) == MapDef.GRASS else FLOOR[(tile.x + tile.y) % 2])
	_add_many(Toon.box(Vector3(0.96, 0.3, 0.96)), Toon.material(Color.WHITE, 0.0, false), spots, colors)
	_add_many(Toon.square(0.48), Toon.flat(Color("07080b")), holes)
	_add_many(Toon.ring(0.24, 0.31), Toon.flat(Color("7d4fc4")), marks)
	# A cone of 4 sides, its foot at the origin: a blade.
	var blade: CylinderMesh = Toon.cylinder(0.075, 0.0, GRASS_HEIGHT, 4)
	_add_many(blade, Toon.material(Color.WHITE, 0.0, false), grass, grass_colors)
	_add_light(BACKGROUND, 0.8, Color("c8d0dc"), 0.75)


## Blades leaning a little each their own way, the same on every view of this tile.
func _tuft(tile: Vector2i, at: Vector3, spots: Array[Transform3D], colors: Array[Color]) -> void:
	var seed: int = tile.x * 7 + tile.y * 13
	for i: int in TUFT.size():
		var spot: Vector3 = TUFT[i]
		var lean: float = 0.12 + 0.1 * float((seed + i * 5) % 3)
		var turn: float = float((seed * 3 + i * 7) % 12) / 12.0 * TAU
		var shape: Basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(1.0, spot.z, 1.0))
		spots.append(Transform3D(shape, at + Vector3(spot.x, GRASS_HEIGHT * spot.z * 0.5, spot.y)))
		colors.append(BLADES[(seed + i) % 2].lerp(Color.WHITE, 0.08 * float(i % 3)))
