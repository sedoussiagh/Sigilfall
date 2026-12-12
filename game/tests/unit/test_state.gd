extends GutTest


func test_rng_values() -> void:
	var expected: Dictionary = {
		1: [270369, 67634689, 2647435461, 307599695, 2398689233],
		42: [11355432, 2836018348, 476557059, 3648046016, 3759983556],
	}
	for match_seed: int in expected:
		var rng: SigilRng = SigilRng.new(match_seed)
		for value: int in expected[match_seed]:
			assert_eq(rng.next(), value)


func test_zero_seed_works() -> void:
	assert_ne(SigilRng.new(0).next(), 0)


func _full_state() -> MatchState:
	var state: MatchState = Fixture.duel([&"pyra", &"kael"], Vector2i(1, 1), Vector2i(5, 5))
	state.board.walls[Vector2i(3, 3)] = {"hp": 30, "owner": 0, "timer": 3}
	state.board.smoke[Vector2i(4, 4)] = {"owner": 1, "timer": 2}
	state.board.fire[Vector2i(5, 4)] = {"owner": 1, "timer": 2}
	state.board.strikes.append({"pos": Vector2i(6, 2), "owner": 0, "amount": 6, "radius": 1})
	state.board.shards[Vector2i(2, 2)] = {"type": "power", "greater": false}
	state.board.beam = {"pos": Vector2i(6, 6), "type": &"ward"}
	return state


func test_equal_states_have_equal_hashes() -> void:
	assert_eq(_full_state().state_hash(), _full_state().state_hash())
	assert_eq(_full_state().duplicate_state().to_dict(), _full_state().to_dict())


func test_changing_a_clone_keeps_the_original() -> void:
	var state: MatchState = _full_state()
	var before: int = state.state_hash()
	var clone: MatchState = state.duplicate_state()
	clone.units[0].hp = 10
	clone.units[1].cooldowns[&"shield_bash"] = 2
	clone.score[0] = 1
	clone.rng.next()
	clone.board.walls[Vector2i(3, 3)]["hp"] = 10
	clone.board.smoke[Vector2i(4, 4)]["timer"] = 1
	clone.board.fire[Vector2i(5, 4)]["timer"] = 1
	clone.board.strikes[0]["amount"] = 1
	clone.units[0].uses[&"basic"] = 1
	clone.board.shards[Vector2i(2, 2)]["greater"] = true
	clone.board.beam["type"] = &"mend"
	assert_eq(state.state_hash(), before)
	assert_ne(clone.state_hash(), before)
