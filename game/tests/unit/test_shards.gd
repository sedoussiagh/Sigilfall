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
	var round_types: Array[StringName] = []
	for turn: int in range(1, 13):
		for event: GameEvent in _pass_round_turn():
			if event.type == &"ShardBeam":
				beams.append(turn)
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


func test_never_more_than_two_shards() -> void:
	for turn: int in 12:
		_pass_round_turn()
		assert_lt(state.board.shards.size(), 3)
	assert_eq(state.board.shards.size(), 2)
	assert_true(state.board.beam.is_empty())


func test_shards_land_everywhere_but_not_near_the_heroes() -> void:
	var quarters: Dictionary[Vector2i, int] = {}
	for i: int in 200:
		state.board.beam = {}
		state.board.first_type_given = true
		engine.shards._create_beam(state, [])
		var tile: Vector2i = state.board.beam["pos"]
		assert_true(state.is_free(tile))
		for unit: UnitState in state.units:
			assert_gt(MapDef.distance(unit.pos, tile), 2)
		var quarter: Vector2i = Vector2i(tile.x * 4 / 17, tile.y * 3 / 13)
		quarters[quarter] = quarters.get(quarter, 0) + 1
	assert_eq(quarters.size(), 12, "every part of the map")


func test_walking_over_a_shard_takes_it() -> void:
	state.board.shards[Vector2i(3, 6)] = {"type": "ward", "greater": false}
	var events: Array[GameEvent] = engine.apply(state, Command.move(0, [Vector2i(3, 6), Vector2i(4, 6)]))
	assert_eq(Fixture.types(events), [
		&"UnitMoved", &"ShardCollected", &"ShieldGained", &"SigilStackGained", &"UnitMoved"] as Array[StringName])
	assert_eq(state.units[0].pos, Vector2i(4, 6), "the walk goes on")
	assert_eq(state.units[0].sigil_stacks, 1)
	assert_eq(state.board.shards.size(), 0)


func test_the_stack_counts_at_once() -> void:
	state.units[1].pos = Vector2i(7, 6)
	state.board.shards[Vector2i(3, 6)] = {"type": "power", "greater": false}
	engine.apply(state, Command.move(0, [Vector2i(3, 6)]))
	engine.apply(state, Command.ability(0, &"basic", Vector2i(7, 6)))
	assert_eq(state.units[1].hp, 300 - 23 - 10 - 20)


func test_a_dash_takes_the_shards_on_the_way_in_order() -> void:
	state.board.shards[Vector2i(3, 6)] = {"type": "energy", "greater": false}
	state.board.shards[Vector2i(4, 6)] = {"type": "haste", "greater": false}
	var events: Array[GameEvent] = engine.apply(state, Command.ability(0, &"flame_dash", Vector2i(4, 6)))
	var taken: Array = events.filter(func(event: GameEvent) -> bool: return event.type == &"ShardCollected").map(
		func(event: GameEvent) -> Vector2i: return event.data["tile"])
	assert_eq(taken, [Vector2i(3, 6), Vector2i(4, 6)])
	assert_eq(state.board.shards.size(), 0)
	assert_gt(state.units[0].energy, 0)
	assert_gt(state.units[0].haste, 0)
	assert_eq(state.units[0].sigil_stacks, 2)


func test_a_dash_leaves_the_shard_under_the_enemy() -> void:
	state.units[1].pos = Vector2i(4, 6)
	state.board.shards[Vector2i(4, 6)] = {"type": "energy", "greater": false}
	engine.apply(state, Command.ability(0, &"flame_dash", Vector2i(5, 6)))
	assert_eq(state.units[0].pos, Vector2i(5, 6))
	assert_eq(state.board.shards.keys(), [Vector2i(4, 6)])


func test_a_pushed_unit_takes_the_shard_before_the_fire_hurts() -> void:
	state = Fixture.duel([&"kael", &"pyra"], Vector2i(3, 4), Vector2i(4, 4))
	state.units[1].hp = 100
	state.board.shards[Vector2i(5, 4)] = {"type": "ward", "greater": false}
	state.board.fire[Vector2i(5, 4)] = {"owner": 0, "timer": 2}
	engine.apply(state, Command.ability(0, &"shield_bash", Vector2i(4, 4)))
	assert_eq(state.units[1].pos, Vector2i(6, 4))
	assert_eq(state.units[1].hp, 70)
	assert_eq(state.units[1].shield, 20)
	assert_eq(state.units[1].sigil_stacks, 1)


func test_a_hero_who_starts_the_turn_on_a_shard_takes_it_at_once() -> void:
	state.active_player = 0
	engine.apply(state, Command.end_turn(0))
	state.board.beam = {"pos": state.units[0].pos, "type": &"power"}
	engine.apply(state, Command.end_turn(1))
	engine.apply(state, Command.end_turn(0))
	assert_eq(state.units[0].sigil_stacks, 0, "it has just landed: the enemy can still push")
	assert_true(state.board.shards.has(state.units[0].pos))
	engine.apply(state, Command.end_turn(1))
	assert_eq([state.units[0].sigil_stacks, state.units[0].power], [1, 20], "taken as the turn starts")
	assert_true(state.board.shards.is_empty())


func test_a_shard_landing_on_the_hero_whose_turn_starts_is_taken_at_once() -> void:
	state.active_player = 0
	engine.apply(state, Command.end_turn(0))
	engine.apply(state, Command.end_turn(1))
	state.board.beam = {"pos": state.units[1].pos, "type": &"haste"}
	var events: Array[GameEvent] = engine.apply(state, Command.end_turn(0))
	assert_true(&"ShardCollected" in Fixture.types(events))
	assert_eq(state.units[1].sigil_stacks, 1)
	assert_eq(state.move_left, state.units[1].move + 3, "haste counts for this turn")


func test_each_type_and_stack_cap() -> void:
	var unit: UnitState = state.units[0]
	unit.sigil_stacks = 2
	unit.hp = 50
	for type: String in ["power", "haste", "energy", "ward", "mend"]:
		state.board.shards[unit.pos] = {"type": type, "greater": true}
		var events: Array[GameEvent] = []
		engine.shards.collect(state, unit, events)
	assert_eq([unit.power, unit.haste, unit.energy, unit.shield, unit.hp], [40, 5, 4, 80, 140])
	assert_eq(unit.sigil_stacks, 3)


func test_haste_applies_next_turn() -> void:
	state.board.shards[state.units[0].pos] = {"type": "haste", "greater": false}
	_pass_round_turn()
	assert_eq(state.move_left, 7)
	_pass_round_turn()
	assert_eq(state.move_left, 4)
