class_name Pathfinding
extends RefCounted
## Walking on the board. Docs/15 section 2.


## tile -> path (start excluded). The start itself is included with an empty path.
## Each path crosses as little fire as `max_points` allows, then costs as few points as possible.
## A step costs 1, and `tackle` more when it leaves a tile next to `foe` (docs/15 section 2).
static func reachable(state: MatchState, start: Vector2i, max_points: int, foe: Vector2i = UnitState.NO_POS, tackle: int = 0) -> Dictionary[Vector2i, Array]:
	var paths: Dictionary[Vector2i, Array] = {start: []}
	var fires: Dictionary[Vector2i, int] = {start: 0}
	# Layer n: the tiles whose best path costing n points beats every cheaper one, with their fire.
	var layers: Array[Dictionary] = []
	for i: int in max_points + 1:
		layers.append({})
	layers[0][start] = [[], 0]
	for points: int in max_points + 1:
		for tile: Vector2i in layers[points]:
			var found: Array = layers[points][tile]
			if points > 0:
				if found[1] >= fires.get(tile, found[1] + 1):
					continue
				paths[tile] = found[0]
				fires[tile] = found[1]
			var cost: int = points + step_cost(tile, foe, tackle)
			if cost > max_points:
				continue
			for step: Vector2i in MapDef.DIRECTIONS:
				var next: Vector2i = tile + step
				if not state.is_free(next):
					continue
				var burned: int = found[1] + (1 if state.board.fire.has(next) else 0)
				if burned >= fires.get(next, burned + 1):
					continue
				var known: Array = layers[cost].get(next, [[], burned + 1])
				if burned < known[1]:
					layers[cost][next] = [found[0] + [next], burned]
	return paths


## Points to leave this tile on foot: 1, more next to the enemy.
static func step_cost(from: Vector2i, foe: Vector2i, tackle: int) -> int:
	return 1 + (tackle if foe != UnitState.NO_POS and MapDef.distance(from, foe) == 1 else 0)
