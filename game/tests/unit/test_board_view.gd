extends GutTest

var board: BoardView


func _open(isometric: bool) -> void:
	board = BoardView.new()
	board.size = Vector2(760, 564)
	board.isometric = isometric
	add_child_autofree(board)
	var map: MapDef = Fixture.data().maps[&"graybox_01"]
	board.show_state(Fixture.duel([&"pyra", &"kael"], Vector2i(7, 6), Vector2i(9, 6), map))


func test_every_tile_can_be_clicked_in_both_views() -> void:
	for isometric: bool in [true, false]:
		_open(isometric)
		var wrong: Array[Vector2i] = []
		for tile: Vector2i in board.shown.board.map.all_tiles():
			var pixel: Vector2 = board.center_of(tile)
			if board.tile_at(pixel) != tile or not Rect2(Vector2.ZERO, board.size).has_point(pixel):
				wrong.append(tile)
		assert_eq(wrong, [] as Array[Vector2i], "isometric: %s" % isometric)


func test_clicking_the_body_of_a_unit_picks_its_tile() -> void:
	_open(true)
	var chest: Vector2 = board.center_of(Vector2i(7, 6)) + board.projection.up(0.5)
	assert_eq(board.tile_at(chest), Vector2i(7, 6))


func test_outside_the_board_is_no_tile() -> void:
	_open(true)
	assert_eq(board.tile_at(Vector2(2, 2)), BoardView.NO_TILE)


func test_switching_view_keeps_the_state() -> void:
	_open(true)
	var before: int = board.shown.state_hash()
	board.set_isometric(false)
	assert_eq(board.shown.state_hash(), before)
	assert_false(board.projection.isometric)
