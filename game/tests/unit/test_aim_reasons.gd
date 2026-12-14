extends GutTest
## Why a click with a spell does nothing: the reason given to the player.

var engine: GameEngine = Fixture.engine()


func _why(rows: Array[String], enemy: Vector2i) -> String:
	var state: MatchState = Fixture.duel([&"shade", &"pyra"], Vector2i(0, 0), enemy, Fixture.board_map(rows))
	return engine.why_not_target(state, 0, &"basic", enemy)


func test_a_target_in_reach_has_no_reason() -> void:
	assert_eq(_why([".......", "......."], Vector2i(2, 0)), GameEngine.OK)


func test_too_far_or_too_close() -> void:
	assert_eq(_why([".......", "......."], Vector2i(5, 0)), "too_far")
	var state: MatchState = Fixture.duel([&"shade", &"pyra"], Vector2i(0, 0), Vector2i(3, 0), Fixture.board_map([".......", "......."]))
	assert_eq(engine.why_not_target(state, 0, &"basic", Vector2i(0, 0)), "too_close")


func test_what_blocks_the_view_is_named() -> void:
	assert_eq(_why(['.".....', "......."], Vector2i(2, 0)), "sight_grass")
	assert_eq(_why([".#.....", "......."], Vector2i(2, 0)), "sight_wall")
	var state: MatchState = Fixture.duel([&"shade", &"pyra"], Vector2i(0, 0), Vector2i(2, 0), Fixture.board_map([".......", "......."]))
	state.board.smoke[Vector2i(1, 0)] = {"owner": 1, "timer": 2, "reduction": 0}
	assert_eq(engine.why_not_target(state, 0, &"basic", Vector2i(2, 0)), "sight_smoke")


func test_an_enemy_hidden_in_the_grass() -> void:
	assert_eq(_why(['..".....', "........"], Vector2i(2, 0)), "hidden_in_grass")
	assert_eq(_why(['.".....', "......."], Vector2i(1, 0)), GameEngine.OK, "next to it, it is seen")


func test_tiles_in_range_but_out_of_sight_are_listed_apart() -> void:
	var state: MatchState = Fixture.duel([&"shade", &"pyra"], Vector2i(0, 0), Vector2i(6, 1), Fixture.board_map([".#.....", "......."]))
	var basic: AbilityDef = engine.class_of(state.units[0]).ability(&"basic")
	var blocked: Array[Vector2i] = Targeting.blocked_in_range(state, state.units[0], basic)
	assert_has(blocked, Vector2i(2, 0), "behind the wall")
	assert_has(blocked, Vector2i(3, 0))
	assert_does_not_have(blocked, Vector2i(1, 1), "seen")
	assert_does_not_have(blocked, Vector2i(4, 0), "out of range")
	for tile: Vector2i in blocked:
		assert_does_not_have(Targeting.tiles_in_range(state, state.units[0], basic), tile)
