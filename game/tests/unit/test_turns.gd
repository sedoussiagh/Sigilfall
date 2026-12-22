extends GutTest

var engine: GameEngine
var state: MatchState


func before_each() -> void:
	engine = Fixture.engine()
	state = Fixture.duel([&"pyra", &"kael"], Vector2i(1, 1), Vector2i(7, 7))


func _end_turn() -> Array[GameEvent]:
	return engine.apply(state, Command.end_turn(state.active_player))


func test_both_players_pick_a_spawn_without_seeing_the_other_one() -> void:
	var match_state: MatchState = engine.new_match(Fixture.data().maps[&"graybox_01"], [&"pyra", &"kael"], 1)
	var second: int = match_state.active_player
	assert_eq(second, 1 - match_state.first_player)
	for unit: UnitState in match_state.units:
		assert_true(unit.pos in match_state.board.map.spawns[unit.player], "placed by default")
	var other_order: MatchState = match_state.duplicate_state()
	var first: int = match_state.first_player
	var picks: Array[Command] = [Command.pick_spawn(second, engine.legal_spawns(match_state, second)[0]),
		Command.pick_spawn(first, engine.legal_spawns(match_state, first)[0])]
	var before: Vector2i = match_state.units[second].pos
	assert_eq(engine.apply(match_state, picks[0]).size(), 0, "nothing is said")
	assert_eq(match_state.units[second].pos, before, "nor shown")
	assert_eq(match_state.phase, MatchState.Phase.SPAWN_PICK)
	assert_ne(engine.validate(match_state, picks[0]), GameEngine.OK, "only once")
	var events: Array[GameEvent] = engine.apply(match_state, picks[1])
	assert_eq(Fixture.types(events).slice(0, 5), [&"StyleShown", &"StyleShown", &"UnitSpawned", &"UnitSpawned", &"TurnStarted"])
	assert_eq(match_state.units[second].pos, picks[0].target)
	assert_eq(match_state.units[first].pos, picks[1].target)
	engine.apply(other_order, picks[1])
	engine.apply(other_order, picks[0])
	assert_eq(other_order.state_hash(), match_state.state_hash(), "the order doesn't matter")
	assert_eq(match_state.phase, MatchState.Phase.TURN)
	assert_eq(match_state.active_player, first)
	assert_eq(match_state.move_left, match_state.active_unit().move)
	assert_eq(match_state.ap, 6)


func test_start_1_shards_step_only_for_second_player() -> void:
	assert_true(&"ShardBeam" in Fixture.types(_end_turn()))
	assert_false(&"ShardSpawned" in Fixture.types(_end_turn()))
	assert_true(&"ShardSpawned" in Fixture.types(_end_turn()))


func test_start_2_burn_ignores_shield() -> void:
	state.round_turn = 14
	state.units[1].shield = 50
	state.units[1].shield_expires_in = 2
	_end_turn()
	assert_eq(state.units[1].hp, 280)
	assert_eq(state.units[1].shield, 50)


func test_start_3_cooldowns() -> void:
	state.units[1].cooldowns[&"shield_bash"] = 2
	_end_turn()
	assert_eq(state.units[1].cooldowns[&"shield_bash"], 1)
	assert_eq(state.units[1].cooldowns[&"basic"], 0)


func test_cooldown_2_is_usable_two_turns_later() -> void:
	state.units[1].pos = Vector2i(4, 1)
	engine.apply(state, Command.ability(0, &"fireball", Vector2i(4, 1)))
	for usable: bool in [false, true]:
		_end_turn()
		_end_turn()
		assert_eq(engine.why_unusable(state, 0, &"fireball") == GameEngine.OK, usable)


func test_the_ultimate_is_ready_on_the_third_turn() -> void:
	for usable: bool in [false, true]:
		_end_turn()
		_end_turn()
		assert_eq(engine.why_unusable(state, 1 - state.active_player, &"earthbreaker"), "not_your_turn")
		assert_eq(state.units[1].cooldowns[&"earthbreaker"] == 1, usable)
	_end_turn()
	assert_eq(engine.why_unusable(state, 1, &"earthbreaker"), GameEngine.OK)


func test_unused_points_are_kept_up_to_2() -> void:
	state.ap = 5
	_end_turn()
	assert_eq(state.ap, 6)
	engine.apply(state, Command.ability(1, &"iron_skin", state.units[1].pos))
	state.ap = 1
	_end_turn()
	assert_eq(state.ap, 8, "player 0 kept 2 of 5")
	_end_turn()
	assert_eq(state.ap, 7, "player 1 kept 1")


func test_energy_adds_points_next_turn_only() -> void:
	state.units[0].pos = Vector2i(1, 1)
	state.board.shards[Vector2i(1, 1)] = {"type": "energy", "greater": false}
	state.ap = 0
	for expected: int in [8, 8]:
		_end_turn()
		_end_turn()
		assert_eq(state.ap, expected, "2 from the shard, then 2 kept")
	assert_eq(state.units[0].energy, 0)


func test_start_5_shield_covers_two_enemy_turns() -> void:
	engine.apply(state, Command.ability(0, &"ember_shield", state.units[0].pos))
	_end_turn()
	assert_eq(state.units[0].shield, 35)
	_end_turn()
	_end_turn()
	assert_eq(state.units[0].shield, 35, "still up on the second enemy turn")
	assert_true(&"ShieldExpired" in Fixture.types(_end_turn()))
	assert_eq(state.units[0].shield, 0)


func test_start_6_walls_and_smoke_of_the_player_tick() -> void:
	state.board.walls[Vector2i(3, 3)] = {"hp": 30, "owner": 1, "timer": 1}
	state.board.smoke[Vector2i(4, 4)] = {"owner": 0, "timer": 1}
	_end_turn()
	assert_eq(state.board.walls.size(), 0)
	assert_eq(state.board.smoke.size(), 1)


func test_start_7_move_with_haste_slow_and_root() -> void:
	state.units[1].haste = 3
	state.units[1].slow = 1
	_end_turn()
	assert_eq(state.move_left, 5)
	assert_eq(state.units[1].haste, 0)
	state.units[0].root = 1
	_end_turn()
	assert_eq(state.move_left, 0)


func test_start_8_points_and_uses_reset() -> void:
	state.ap = 0
	state.units[1].uses[&"basic"] = 1
	_end_turn()
	assert_eq(state.ap, 6)
	assert_eq(state.units[1].uses[&"basic"], 0)


func test_end_1_collects_under_the_unit() -> void:
	state.board.shards[Vector2i(1, 1)] = {"type": "mend", "greater": false}
	state.units[0].hp = 100
	_end_turn()
	assert_eq(state.units[0].hp, 150)
	assert_eq(state.units[0].sigil_stacks, 1)


func test_end_2_slow_and_root_are_removed() -> void:
	state.units[0].slow = 2
	state.units[0].root = 1
	_end_turn()
	assert_eq(state.units[0].slow + state.units[0].root, 0)


func test_end_3_round_turn_after_second_player() -> void:
	_end_turn()
	assert_eq(state.round_turn, 1)
	_end_turn()
	assert_eq(state.round_turn, 2)


func test_moves_can_be_split() -> void:
	engine.apply(state, Command.move(0, [Vector2i(2, 1)]))
	engine.apply(state, Command.move(0, [Vector2i(3, 1), Vector2i(3, 2)]))
	assert_eq(state.units[0].pos, Vector2i(3, 2))
	assert_eq(state.move_left, 1)


func test_illegal_commands_change_nothing() -> void:
	state.units[1].pos = Vector2i(1, 2)
	var before: int = state.state_hash()
	var illegal: Array[Command] = [
		Command.end_turn(1),
		Command.pick_spawn(0, Vector2i(0, 0)),
		Command.move(0, []),
		Command.move(0, [Vector2i(3, 1)]),
		Command.move(0, [Vector2i(1, 2)]),
		Command.move(0, [Vector2i(1, 0), Vector2i(1, -1)]),
		Command.move(0, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1)]),
		Command.ability(0, &"basic", Vector2i(1, 2)),
		Command.ability(0, &"inferno", Vector2i(1, 2)),
		Command.ability(0, &"shield_bash", Vector2i(1, 2)),
	]
	for cmd: Command in illegal:
		assert_ne(engine.validate(state, cmd), GameEngine.OK, str(cmd.to_dict()))
		assert_eq(engine.apply(state, cmd).size(), 0)
	assert_eq(state.state_hash(), before)


func test_leaving_the_enemy_costs_one_more_move() -> void:
	state.units[1].pos = Vector2i(1, 2)
	engine.apply(state, Command.move(0, [Vector2i(2, 1), Vector2i(3, 1)]))
	assert_eq(state.units[0].pos, Vector2i(3, 1))
	assert_eq(state.move_left, 1, "2 for the first step, next to the enemy, then 1")


func test_tackle_limits_the_walk() -> void:
	state.units[1].pos = Vector2i(1, 2)
	var far: Command = Command.move(0, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1)])
	assert_ne(engine.validate(state, far), GameEngine.OK, "4 steps cost 5")
	var moves: Dictionary[Vector2i, Array] = engine.legal_moves(state, 0)
	assert_false(moves.has(Vector2i(5, 1)))
	assert_true(moves.has(Vector2i(4, 1)))
	assert_eq(moves[Vector2i(4, 1)].size(), 3)
	state.units[1].pos = Vector2i(7, 7)
	assert_true(engine.legal_moves(state, 0).has(Vector2i(5, 1)), "free when not in contact")


func test_tackle_only_counts_steps_that_start_next_to_the_enemy() -> void:
	state.units[1].pos = Vector2i(3, 2)
	# (1,1) and (2,1) are not next to (3,2); (3,1) is: the step from it costs 2.
	engine.apply(state, Command.move(0, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]))
	assert_eq(state.move_left, 0)
