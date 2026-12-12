class_name Pathfinding
extends RefCounted
## Walking distances on the board. Docs/15 section 2.


## tile -> path (start excluded). The start itself is included with an empty path.
static func reachable(state: MatchState, start: Vector2i, max_steps: int) -> Dictionary[Vector2i, Array]:
	var paths: Dictionary[Vector2i, Array] = {start: []}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var tile: Vector2i = queue.pop_front()
		var path: Array = paths[tile]
		if path.size() >= max_steps:
			continue
		for step: Vector2i in MapDef.DIRECTIONS:
			var next: Vector2i = tile + step
			if not paths.has(next) and state.is_free(next):
				paths[next] = path + [next]
				queue.append(next)
	return paths
