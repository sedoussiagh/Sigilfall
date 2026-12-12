class_name Pathfinding
extends RefCounted
## Walking on the board. Docs/15 section 2.


## tile -> path (start excluded). The start itself is included with an empty path.
## Each path crosses as little fire as `max_steps` allows, then is as short as possible.
static func reachable(state: MatchState, start: Vector2i, max_steps: int) -> Dictionary[Vector2i, Array]:
	var paths: Dictionary[Vector2i, Array] = {start: []}
	var fires: Dictionary[Vector2i, int] = {start: 0}
	var edge: Dictionary[Vector2i, Array] = {start: []}
	# Round n holds the tiles whose best path of n steps beats every shorter one.
	for i: int in max_steps:
		var next_edge: Dictionary[Vector2i, Array] = {}
		var next_fires: Dictionary[Vector2i, int] = {}
		for tile: Vector2i in edge:
			for step: Vector2i in MapDef.DIRECTIONS:
				var next: Vector2i = tile + step
				if not state.is_free(next):
					continue
				var burned: int = fires[tile] + (1 if state.board.fire.has(next) else 0)
				var known: int = mini(fires.get(next, burned + 1), next_fires.get(next, burned + 1))
				if burned < known:
					next_edge[next] = edge[tile] + [next]
					next_fires[next] = burned
		if next_edge.is_empty():
			break
		edge = next_edge
		paths.merge(next_edge, true)
		fires.merge(next_fires, true)
	return paths
