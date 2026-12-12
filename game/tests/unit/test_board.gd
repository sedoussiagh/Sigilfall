extends GutTest
## Values of docs/15 section 12.


func _state() -> MatchState:
	var map: MapDef = Fixture.data().maps[&"graybox_01"]
	return Fixture.duel([&"pyra", &"kael"], UnitState.NO_POS, UnitState.NO_POS, map)


func test_line_of_sight_values() -> void:
	var cases: Array[Array] = [
		[8, 6, 8, 2, true], [2, 6, 14, 6, true], [8, 6, 7, 4, true], [7, 3, 9, 5, true], [8, 6, 5, 3, true],
		[7, 5, 7, 9, false], [8, 3, 9, 5, false], [11, 4, 14, 4, false], [4, 2, 6, 4, false], [10, 5, 8, 3, false],
	]
	var board: BoardState = _state().board
	for c: Array in cases:
		assert_eq(LineOfSight.is_clear(board, Vector2i(c[0], c[1]), Vector2i(c[2], c[3])), c[4], str(c))


func test_line_of_sight_is_symmetric() -> void:
	var board: BoardState = _state().board
	var tiles: Array[Vector2i] = board.map.all_tiles()
	var broken: int = 0
	for a: Vector2i in tiles:
		for b: Vector2i in tiles:
			if LineOfSight.is_clear(board, a, b) != LineOfSight.is_clear(board, b, a):
				broken += 1
	assert_eq(broken, 0)


func test_pathfinding_values() -> void:
	var state: MatchState = _state()
	var all: Dictionary[Vector2i, Array] = Pathfinding.reachable(state, Vector2i(2, 6), 99)
	assert_eq(all[Vector2i(8, 6)].size(), 6)
	assert_eq(all[Vector2i(8, 3)].size(), 9)
	assert_eq(Pathfinding.reachable(state, Vector2i(2, 6), 4).size(), 33)


func test_walls_chasms_and_enemy_block() -> void:
	var map: MapDef = Fixture.board_map([".#.", ".~.", "..."])
	var state: MatchState = Fixture.duel([&"pyra", &"kael"], Vector2i(0, 0), Vector2i(1, 2), map)
	assert_eq(Pathfinding.reachable(state, Vector2i(0, 0), 9).size(), 3)
	state.units[1].pos = Vector2i(2, 0)
	assert_eq(Pathfinding.reachable(state, Vector2i(0, 0), 9).size(), 6)
	state.board.walls[Vector2i(0, 1)] = {"hp": 30, "owner": 1, "timer": 3}
	assert_eq(Pathfinding.reachable(state, Vector2i(0, 0), 9).size(), 1)
