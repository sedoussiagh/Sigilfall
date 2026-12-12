extends GutTest

var engine: GameEngine
var state: MatchState


func before_each() -> void:
	engine = Fixture.engine()
	state = Fixture.duel([&"pyra", &"kael"], Vector2i(1, 1), Vector2i(7, 7))


func _end_turn() -> Array[GameEvent]:
	return engine.apply(state, Command.end_turn(state.active_player))


func test_new_match_picks_spawns_second_player_first() -> void:
	var match_state: MatchState = engine.new_match(Fixture.data().maps[&"graybox_01"], [&"pyra", &"kael"], 1)
	var second: int = match_state.active_player
	assert_eq(second, 1 - match_state.first_player)
	engine.apply(match_state, Command.pick_spawn(second, engine.legal_spawns(match_state, second)[0]))
	assert_eq(match_state.active_player, match_state.first_player)
	assert_eq(match_state.phase, MatchState.Phase.SPAWN_PICK)
	var first: int = match_state.first_player
	engine.apply(match_state, Command.pick_spawn(first, engine.legal_spawns(match_state, first)[0]))
	assert_eq(match_state.phase, MatchState.Phase.TURN)
	assert_eq(match_state.active_player, first)
	assert_eq(match_state.move_left, 4)


func test_start_1_shards_step_only_for_second_player() -> void:
	assert_true(&"ShardBeam" in Fixture.types(_end_turn()))
	assert_false(&"ShardSpawned" in Fixture.types(_end_turn()))
	assert_true(&"ShardSpawned" in Fixture.types(_end_turn()))


func test_start_2_burn_ignores_shield() -> void:
	state.round_turn = 14
	state.units[1].shield = 5
	state.units[1].shield_expires_in = 2
	_end_turn()
	assert_eq(state.units[1].hp, 20)
	assert_eq(state.units[1].shield, 5)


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


func test_start_4_charge_is_capped() -> void:
	state.units[1].ult_charge = 5
	_end_turn()
	assert_eq(state.units[1].ult_charge, 6)
	_end_turn()
	_end_turn()
	assert_eq(state.units[1].ult_charge, 6)


func test_start_5_shield_covers_two_enemy_turns() -> void:
	engine.apply(state, Command.ability(0, &"ember_shield", state.units[0].pos))
	_end_turn()
	assert_eq(state.units[0].shield, 3)
	_end_turn()
	_end_turn()
	assert_eq(state.units[0].shield, 3, "still up on the second enemy turn")
	assert_true(&"ShieldExpired" in Fixture.types(_end_turn()))
	assert_eq(state.units[0].shield, 0)


func test_start_6_walls_and_smoke_of_the_player_tick() -> void:
	state.board.walls[Vector2i(3, 3)] = {"hp": 3, "owner": 1, "timer": 1}
	state.board.smoke[Vector2i(4, 4)] = {"owner": 0, "timer": 1}
	_end_turn()
	assert_eq(state.board.walls.size(), 0)
	assert_eq(state.board.smoke.size(), 1)


func test_start_7_move_with_haste_slow_and_root() -> void:
	state.units[1].haste = 3
	state.units[1].slow = 1
	_end_turn()
	assert_eq(state.move_left, 6)
	assert_eq(state.units[1].haste, 0)
	state.units[0].root = 1
	_end_turn()
	assert_eq(state.move_left, 0)


func test_start_8_turn_flags_reset() -> void:
	state.action_used = true
	state.swift_used = true
	state.damage_charge_gained = true
	_end_turn()
	assert_false(state.action_used or state.swift_used or state.damage_charge_gained)


func test_end_1_collects_under_the_unit() -> void:
	state.board.shards[Vector2i(1, 1)] = {"type": "mend", "greater": false}
	state.units[0].hp = 10
	_end_turn()
	assert_eq(state.units[0].hp, 13)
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
