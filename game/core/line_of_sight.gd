class_name LineOfSight
extends RefCounted
## Symmetric line of sight. Algorithm and test values: docs/15 sections 3 and 12.


## The tiles a straight line crosses, from the one after `a` to `b`. A line that goes exactly through a corner touches neither side.
static func tiles(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var count: Vector2i = (b - a).abs()
	var step: Vector2i = (b - a).sign()
	var tile: Vector2i = a
	var done: Vector2i = Vector2i.ZERO
	var crossed: Array[Vector2i] = []
	while done.x < count.x or done.y < count.y:
		var side: int = (1 + 2 * done.x) * count.y - (1 + 2 * done.y) * count.x
		if side <= 0:
			tile.x += step.x
			done.x += 1
		if side >= 0:
			tile.y += step.y
			done.y += 1
		crossed.append(tile)
	return crossed


static func is_clear(board: BoardState, a: Vector2i, b: Vector2i) -> bool:
	var count: Vector2i = (b - a).abs()
	var step: Vector2i = (b - a).sign()
	var tile: Vector2i = a
	var done: Vector2i = Vector2i.ZERO
	while done.x < count.x or done.y < count.y:
		var side: int = (1 + 2 * done.x) * count.y - (1 + 2 * done.y) * count.x
		if side == 0:
			if board.is_opaque(tile + Vector2i(step.x, 0)) and board.is_opaque(tile + Vector2i(0, step.y)):
				return false
			tile += step
			done += Vector2i.ONE
		elif side < 0:
			tile.x += step.x
			done.x += 1
		else:
			tile.y += step.y
			done.y += 1
		if tile != b and board.is_opaque(tile):
			return false
	return true
