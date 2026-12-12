extends GutTest
## The design rules of docs/03 section 5, on every map. The loader already checks symmetry, spawns and connections.

## A walker stays out of sight of the center until this distance, at least on one side.
const HIDDEN_UNTIL: int = 6


func _each_map(check: Callable) -> void:
	for map: MapDef in Fixture.data().maps.values():
		check.call(map, String(map.id))


func _tiles(map: MapDef, kind: String) -> Array[Vector2i]:
	return map.all_tiles().filter(func(tile: Vector2i) -> bool: return map.at(tile) == kind)


## Tiles joined to `start` through tiles accepted by `accepts`.
func _joined(start: Vector2i, accepts: Callable) -> Dictionary[Vector2i, bool]:
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var tile: Vector2i = queue.pop_front()
		for step: Vector2i in MapDef.DIRECTIONS:
			if not seen.has(tile + step) and accepts.call(tile + step):
				seen[tile + step] = true
				queue.append(tile + step)
	return seen


func test_the_center_has_two_ways_in() -> void:
	_each_map(func(map: MapDef, id: String) -> void:
		var ways: int = 0
		for step: Vector2i in MapDef.DIRECTIONS:
			# Without going through the center.
			var around: Dictionary[Vector2i, bool] = _joined(map.center + step,
				func(tile: Vector2i) -> bool: return map.is_floor(tile) and tile != map.center)
			if map.is_floor(map.center + step) and around.has(map.spawns[0][0]):
				ways += 1
		assert_gte(ways, 2, id))


func test_one_way_to_the_center_is_hidden() -> void:
	_each_map(func(map: MapDef, id: String) -> void:
		var board: BoardState = BoardState.create(map)
		var is_hidden: Callable = func(tile: Vector2i) -> bool:
			return map.is_floor(tile) and not LineOfSight.is_clear(board, map.center, tile)
		var hidden: Dictionary[Vector2i, bool] = {}
		for start: Vector2i in map.spawns[0].filter(is_hidden):
			hidden.merge(_joined(start, is_hidden))
		var nearest: int = hidden.keys().map(
			func(tile: Vector2i) -> int: return MapDef.distance(tile, map.center)).min()
		assert_lte(nearest, HIDDEN_UNTIL, id))


func test_chokes_and_chasms() -> void:
	_each_map(func(map: MapDef, id: String) -> void:
		var chokes: int = 0
		for tile: Vector2i in map.all_tiles():
			for side: Vector2i in [Vector2i.UP, Vector2i.LEFT]:
				if map.is_floor(tile) and not map.is_floor(tile + side) and not map.is_floor(tile - side):
					chokes += 1
		assert_gte(chokes, 2, id)
		assert_gte(_tiles(map, MapDef.CHASM).size(), 1, id))


func test_obstacles_to_be_pushed_into() -> void:
	_each_map(func(map: MapDef, id: String) -> void:
		var open: Array = _tiles(map, MapDef.WALL).filter(func(tile: Vector2i) -> bool:
			return MapDef.DIRECTIONS.any(func(step: Vector2i) -> bool: return map.is_floor(tile + step)))
		assert_gte(open.size(), 6, id))


func test_grass_patches() -> void:
	_each_map(func(map: MapDef, id: String) -> void:
		var left: Array[Vector2i] = _tiles(map, MapDef.GRASS)
		for tile: Vector2i in left:
			for step: Vector2i in MapDef.DIRECTIONS:
				assert_false(map.at(tile + step) in MapDef.SPAWNS, "%s: grass %s next to a spawn" % [id, tile])
		var patches: int = 0
		while not left.is_empty():
			patches += 1
			for tile: Vector2i in _joined(left[0], func(at: Vector2i) -> bool: return map.at(at) == MapDef.GRASS):
				left.erase(tile)
		assert_between(patches, 2, 4, id))


func test_an_obstacle_is_never_far() -> void:
	_each_map(func(map: MapDef, id: String) -> void:
		var walls: Array[Vector2i] = _tiles(map, MapDef.WALL)
		for tile: Vector2i in map.all_tiles():
			var gap: int = walls.map(func(wall: Vector2i) -> int: return MapDef.distance(tile, wall)).min()
			assert_lte(gap, 4, "%s: %s" % [id, tile]))
