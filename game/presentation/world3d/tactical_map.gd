class_name TacticalMap
extends WorldMap
## Plain board without decoration: two floor tones, blocks for obstacles, holes, green for tall grass.

const FLOOR: Array[Color] = [Color("9aa0a8"), Color("8a9099")]
const GRASS_FLOOR: Color = Color("5f9a55")
const BLOCK: Color = Color("4a4f5b")
const BLOCK_HEIGHT: float = 0.7
const GRASS_HEIGHT: float = 0.45
const BACKGROUND: Color = Color("1b1e26")


func _build() -> void:
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	var holes: Array[Transform3D] = []
	var marks: Array[Transform3D] = []
	var grass: Array[Transform3D] = []
	var block: ShaderMaterial = Toon.material(BLOCK)
	for tile: Vector2i in map.all_tiles():
		var at: Vector3 = place(tile, map.size)
		var flat: Transform3D = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.006)
		match map.at(tile):
			MapDef.CHASM:
				holes.append(flat)
				continue
			MapDef.WALL:
				_add_obstacle(tile, Toon.instance(Toon.box(Vector3(0.94, BLOCK_HEIGHT, 0.94)), block, at + Vector3.UP * BLOCK_HEIGHT * 0.5))
			MapDef.GRASS:
				grass.append(Transform3D(Basis.IDENTITY, at + Vector3.UP * GRASS_HEIGHT * 0.5))
			MapDef.CENTER, MapDef.SHARD_SPOT:
				marks.append(flat)
		spots.append(Transform3D(Basis.IDENTITY, at + Vector3.DOWN * 0.15))
		colors.append(GRASS_FLOOR if map.at(tile) == MapDef.GRASS else FLOOR[(tile.x + tile.y) % 2])
	_add_many(Toon.box(Vector3(0.96, 0.3, 0.96)), Toon.material(Color.WHITE, 0.0, false), spots, colors)
	_add_many(Toon.square(0.48), Toon.flat(Color("07080b")), holes)
	_add_many(Toon.ring(0.24, 0.31), Toon.flat(Color("7d4fc4")), marks)
	_add_many(Toon.box(Vector3(0.9, GRASS_HEIGHT, 0.9)), Toon.flat(Color(GRASS_FLOOR.lightened(0.2), 0.4)), grass)
	_add_light(BACKGROUND, 0.8, Color("c8d0dc"), 0.75)
