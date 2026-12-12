extends GutTest

var engine: GameEngine
var state: MatchState


func before_each() -> void:
	engine = Fixture.engine()
	state = Fixture.duel([&"pyra", &"kael"], Vector2i(2, 6), Vector2i(14, 6), Fixture.data().maps[&"graybox_01"])


func _pass_round_turn() -> Array[GameEvent]:
	var events: Array[GameEvent] = engine.apply(state, Command.end_turn(0))
	events.append_array(engine.apply(state, Command.end_turn(1)))
	return events


func test_timeline_over_12_round_turns() -> void:
	var beams: Array[int] = []
	var landings: Array[int] = []
	var greater: Array[bool] = []
	var tiles: Array[Vector2i] = []
	var round_types: Array[StringName] = []
	for turn: int in range(1, 13):
		for event: GameEvent in _pass_round_turn():
			if event.type == &"ShardBeam":
				beams.append(turn)
				tiles.append(event.data["tile"])
				round_types.append(event.data["type"])
			elif event.type == &"ShardSpawned":
				landings.append(turn)
				greater.append(event.data["greater"])
		# Free the board, so every beam can appear.
		state.board.shards.clear()
	assert_eq(beams, [1, 4, 7, 10] as Array[int])
	assert_eq(landings, [2, 5, 8, 11] as Array[int])
	assert_eq(greater, [false, false, false, true] as Array[bool])
	assert_eq(round_types[0], &"power")
	var center: Vector2i = state.board.map.center
	assert_eq(tiles[0], center)
	assert_true(tiles[1] in state.board.map.shard_spots)
	assert_eq(tiles[2], center)


func test_never_more_than_two_shards() -> void:
	for turn: int in 12:
		_pass_round_turn()
		assert_lt(state.board.shards.size(), 3)
	assert_eq(state.board.shards.size(), 2)
	assert_true(state.board.beam.is_empty())
	assert_eq(state.board.beam_count, 4, "the alternation advances without a beam")


func test_walking_over_a_shard_does_nothing() -> void:
	state.board.shards[Vector2i(3, 6)] = {"type": "ward", "greater": false}
	engine.apply(state, Command.move(0, [Vector2i(3, 6), Vector2i(4, 6)]))
	engine.apply(state, Command.end_turn(0))
	assert_eq(state.units[0].sigil_stacks, 0)
	assert_eq(state.board.shards.size(), 1)


func test_each_type_and_stack_cap() -> void:
	var unit: UnitState = state.units[0]
	unit.sigil_stacks = 2
	unit.hp = 5
	for type: String in ["power", "haste", "charge", "ward", "mend"]:
		state.board.shards[unit.pos] = {"type": type, "greater": true}
		var events: Array[GameEvent] = []
		engine.shards.collect(state, unit, events)
	assert_eq([unit.power, unit.haste, unit.ult_charge, unit.shield, unit.hp], [4, 5, 4, 6, 11])
	assert_eq(unit.sigil_stacks, 3)


func test_haste_applies_next_turn() -> void:
	state.board.shards[state.units[0].pos] = {"type": "haste", "greater": false}
	_pass_round_turn()
	assert_eq(state.move_left, 7)
	_pass_round_turn()
	assert_eq(state.move_left, 4)
