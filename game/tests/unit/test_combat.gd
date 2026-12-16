extends GutTest
## Docs/15 sections 4 to 9. Player 0 is active.

const A: Vector2i = Vector2i(3, 4)

var engine: GameEngine
var state: MatchState
var kael: UnitState
var pyra: UnitState


func before_each() -> void:
	engine = Fixture.engine()


func _kael_attacks(enemy_at: Vector2i, map: MapDef = null) -> void:
	state = Fixture.duel([&"kael", &"pyra"], A, enemy_at, map)
	kael = state.units[0]
	pyra = state.units[1]


func _pyra_attacks(enemy_at: Vector2i, map: MapDef = null) -> void:
	state = Fixture.duel([&"pyra", &"kael"], A, enemy_at, map)
	pyra = state.units[0]
	kael = state.units[1]


func _use(ability: StringName, target: Vector2i) -> Array[GameEvent]:
	assert_eq(engine.validate(state, Command.ability(0, ability, target)), GameEngine.OK, ability)
	return engine.apply(state, Command.ability(0, ability, target))


func _light(tiles: Array[Vector2i], owner_player: int = 0) -> void:
	for tile: Vector2i in tiles:
		state.board.fire[tile] = {"owner": owner_player, "timer": 2}


func test_spells_share_the_action_points() -> void:
	_pyra_attacks(Vector2i(6, 4))
	_use(&"basic", kael.pos)
	assert_eq(kael.hp, 277)
	assert_eq(state.ap, 4)
	assert_eq(engine.why_unusable(state, 0, &"basic"), "used_up")
	_use(&"fireball", kael.pos)
	assert_eq(state.ap, 1)
	assert_eq(engine.why_unusable(state, 0, &"ember_shield"), "not_enough_ap")
	assert_eq(engine.why_unusable(state, 0, &"fireball"), "on_cooldown")


func test_the_ultimate_costs_a_whole_turn() -> void:
	_pyra_attacks(Vector2i(6, 4))
	assert_eq(engine.why_unusable(state, 0, &"inferno"), "on_cooldown", "not at the start of the round")
	pyra.cooldowns[&"inferno"] = 0
	state.ap = 5
	assert_eq(engine.why_unusable(state, 0, &"inferno"), "not_enough_ap")
	state.ap = 8
	_use(&"inferno", Vector2i(4, 4))
	assert_eq(state.ap, 2, "what was kept allows one more spell")
	_use(&"flame_dash", Vector2i(3, 2))


func test_minimum_range() -> void:
	_pyra_attacks(Vector2i(4, 4))
	assert_eq(engine.legal_targets(state, 0, &"basic").size(), 0)
	assert_false(kael.pos in engine.legal_targets(state, 0, &"fireball"))


func test_grass_hides_from_distance_2() -> void:
	var rows: Array[String] = [".....", "\"....", "\"....", "....."]
	state = Fixture.duel([&"pyra", &"kael"], Vector2i(3, 1), Vector2i(0, 1), Fixture.board_map(rows))
	assert_eq(engine.legal_targets(state, 0, &"basic").size(), 0)
	assert_true(Vector2i(0, 1) in engine.legal_targets(state, 0, &"fireball"), "a tile can be aimed at, even in grass")
	state = Fixture.duel([&"kael", &"pyra"], Vector2i(1, 1), Vector2i(0, 1), Fixture.board_map(rows))
	assert_eq(engine.legal_targets(state, 0, &"basic").size(), 1)


func test_stacks_and_power_add_up_and_power_is_consumed() -> void:
	_pyra_attacks(Vector2i(6, 4))
	pyra.sigil_stacks = 2
	pyra.power = 40
	_use(&"fireball", kael.pos)
	assert_eq(kael.hp, 300 - 32 - 20 - 40)
	assert_eq(pyra.power, 0)


func test_shield_absorbs_after_bonuses() -> void:
	_pyra_attacks(Vector2i(6, 4))
	pyra.sigil_stacks = 1
	kael.shield = 30
	kael.shield_expires_in = 2
	var events: Array[GameEvent] = _use(&"fireball", kael.pos)
	assert_eq(kael.hp, 288)
	assert_eq(kael.shield, 0)
	assert_true(&"ShieldBroken" in Fixture.types(events))


# Fire

func test_fireball_lights_a_cross_and_the_fire_bolt_hits_harder() -> void:
	_pyra_attacks(Vector2i(6, 4))
	_use(&"fireball", kael.pos)
	assert_eq(state.board.fire.size(), 5)
	assert_eq(kael.hp, 268, "fire doesn't hurt when it is lit")
	_use(&"basic", kael.pos)
	assert_eq(kael.hp, 268 - 23 - 15)


func test_fireball_on_an_empty_tile_only_lights_it() -> void:
	_pyra_attacks(Vector2i(6, 4), Fixture.board_map([".........", ".........", ".........", ".........", "....~....", "....#....", "........."]))
	_use(&"fireball", Vector2i(5, 4))
	assert_eq(kael.hp, 300)
	assert_false(state.board.fire.has(Vector2i(4, 4)), "no fire over a chasm")
	assert_true(state.board.fire.has(kael.pos), "the neighbor of the target burns")


func test_fire_burns_at_the_end_of_a_turn_and_on_each_step() -> void:
	_kael_attacks(Vector2i(8, 8))
	_light([Vector2i(4, 4), Vector2i(5, 4)])
	var events: Array[GameEvent] = engine.apply(state, Command.move(0, [Vector2i(4, 4), Vector2i(5, 4)]))
	assert_eq(Fixture.types(events), [&"UnitMoved", &"DamageDealt", &"UnitMoved", &"DamageDealt"] as Array[StringName])
	assert_eq(kael.hp, 260)
	engine.apply(state, Command.end_turn(0))
	assert_eq(kael.hp, 240)


func test_fire_can_kill_on_the_way() -> void:
	_kael_attacks(Vector2i(8, 8))
	kael.hp = 20
	_light([Vector2i(4, 4)])
	engine.apply(state, Command.move(0, [Vector2i(4, 4), Vector2i(5, 4)]))
	assert_eq(state.score, [0, 1] as Array[int])
	assert_eq(state.phase, MatchState.Phase.BOON_PICK)


func test_fire_lasts_two_enemy_turns() -> void:
	_pyra_attacks(Vector2i(6, 4))
	_use(&"fireball", Vector2i(6, 4))
	var lit: Array[int] = []
	for i: int in 4:
		engine.apply(state, Command.end_turn(state.active_player))
		lit.append(state.board.fire.size())
	assert_eq(lit, [5, 5, 5, 0] as Array[int])


func test_walking_avoids_fire_when_it_can() -> void:
	_kael_attacks(Vector2i(8, 8))
	_light([Vector2i(4, 4)])
	state.move_left = 4
	var moves: Dictionary[Vector2i, Array] = engine.legal_moves(state, 0)
	assert_eq(moves[Vector2i(5, 4)].size(), 4, "around the fire")
	assert_false(Vector2i(4, 4) in moves[Vector2i(5, 4)])
	state.move_left = 3
	assert_true(Vector2i(4, 4) in engine.legal_moves(state, 0)[Vector2i(5, 4)], "through it: too far around")


func test_flame_dash_leaves_fire_behind() -> void:
	_pyra_attacks(Vector2i(1, 0), Fixture.board_map([".....", "~....", ".....", "#....", "....."]))
	pyra.pos = Vector2i(0, 0)
	var targets: Array[Vector2i] = engine.legal_targets(state, 0, &"flame_dash")
	assert_eq(targets, [Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 2)] as Array[Vector2i])
	_use(&"flame_dash", Vector2i(2, 0))
	assert_eq(pyra.pos, Vector2i(2, 0))
	assert_eq(kael.hp, 300)
	assert_eq(state.board.fire.keys(), [Vector2i(0, 0), Vector2i(1, 0)])


func test_a_dash_flies_over_fire_but_can_land_in_it() -> void:
	_kael_attacks(Vector2i(8, 8))
	_light([Vector2i(4, 4), Vector2i(6, 4)])
	_use(&"bull_rush", Vector2i(5, 4))
	assert_eq(kael.hp, 300)
	kael.cooldowns[&"bull_rush"] = 0
	_use(&"bull_rush", Vector2i(6, 4))
	assert_eq(kael.hp, 280)


func test_inferno_goes_through_everything_and_burns_the_line() -> void:
	_pyra_attacks(Vector2i(5, 0), Fixture.board_map([".#.\"..."]))
	pyra.pos = Vector2i(0, 0)
	pyra.cooldowns[&"inferno"] = 0
	pyra.sigil_stacks = 1
	state.board.walls[Vector2i(2, 0)] = {"hp": 30, "owner": 1, "timer": 3}
	_use(&"inferno", Vector2i(1, 0))
	assert_eq(kael.hp, 300 - 80)
	assert_eq(state.board.walls.size(), 0)
	assert_eq(state.board.fire.size(), 4, "not on the obstacle")


func test_inferno_can_miss() -> void:
	_pyra_attacks(Vector2i(6, 5))
	pyra.cooldowns[&"inferno"] = 0
	_use(&"inferno", Vector2i(4, 4))
	assert_eq(kael.hp, 300)


# Comet

func test_comet_lands_on_the_next_turn_of_its_owner() -> void:
	_pyra_attacks(Vector2i(6, 4))
	pyra.sigil_stacks = 3
	_use(&"comet", Vector2i(7, 5))
	assert_eq(kael.hp, 300)
	engine.apply(state, Command.end_turn(0))
	assert_eq(state.board.strikes.size(), 1)
	var events: Array[GameEvent] = engine.apply(state, Command.end_turn(1))
	assert_true(&"StrikeLanded" in Fixture.types(events))
	assert_eq(kael.hp, 240, "no stack on the comet")
	assert_eq(state.board.strikes.size(), 0)


func test_comet_can_be_dodged_and_hits_its_owner() -> void:
	_pyra_attacks(Vector2i(6, 4))
	_use(&"comet", Vector2i(5, 4))
	engine.apply(state, Command.end_turn(0))
	engine.apply(state, Command.move(1, [Vector2i(7, 4)]))
	pyra.pos = Vector2i(4, 4)
	engine.apply(state, Command.end_turn(1))
	assert_eq(kael.hp, 300)
	assert_eq(pyra.hp, 240)


func test_a_dodged_comet_can_leave_fire() -> void:
	_pyra_attacks(Vector2i(6, 4))
	_use(&"comet", Vector2i(7, 5))
	state.board.strikes[0]["ignite"] = true
	var copy: MatchState = MatchState.from_dict(state.to_dict(), state.board.map)
	assert_eq(copy.board.strikes, state.board.strikes, "saved")
	engine.apply(state, Command.end_turn(0))
	engine.apply(state, Command.move(1, [Vector2i(5, 4)]))
	var events: Array[GameEvent] = engine.apply(state, Command.end_turn(1))
	assert_eq(kael.hp, 300)
	assert_true(&"FireLit" in Fixture.types(events))
	assert_true(state.board.fire.has(Vector2i(7, 5)) and state.board.fire.has(Vector2i(8, 6)))
	assert_eq(state.board.fire[Vector2i(7, 5)]["owner"], 0)


func test_comet_kills_the_enemy_first() -> void:
	_pyra_attacks(Vector2i(6, 4))
	_use(&"comet", Vector2i(5, 4))
	engine.apply(state, Command.end_turn(0))
	pyra.pos = Vector2i(4, 4)
	pyra.hp = 10
	kael.hp = 10
	engine.apply(state, Command.end_turn(1))
	assert_eq(state.score, [1, 0] as Array[int])


# Shields

func test_iron_skin_gives_the_bonus_when_an_attack_breaks_it() -> void:
	_pyra_attacks(Vector2i(6, 4))
	var events: Array[GameEvent] = []
	Combat.give_shield(engine.rules, kael, 25, {"on_break_basic_bonus": 30}, events)
	_use(&"fireball", kael.pos)
	assert_eq(kael.hp, 293)
	assert_eq(kael.next_basic_bonus, 30)
	engine.apply(state, Command.end_turn(0))
	pyra.pos = Vector2i(7, 4)
	engine.apply(state, Command.ability(1, &"basic", pyra.pos))
	assert_eq(pyra.hp, 240)
	assert_eq(kael.next_basic_bonus, 0)


func test_fire_breaks_a_shield_without_its_effect() -> void:
	_kael_attacks(Vector2i(8, 8))
	_use(&"iron_skin", kael.pos)
	kael.shield = 10
	_light([kael.pos])
	engine.apply(state, Command.end_turn(0))
	assert_eq(kael.shield, 0)
	assert_eq(kael.hp, 290)
	assert_eq(kael.next_basic_bonus, 0)


func test_weaker_shield_does_not_replace() -> void:
	_kael_attacks(Vector2i(8, 8))
	kael.shield = 50
	kael.shield_expires_in = 1
	_use(&"iron_skin", kael.pos)
	assert_eq(kael.shield, 50)
	assert_eq(kael.shield_expires_in, 1)


func test_ember_shield_reflects_at_distance_1() -> void:
	_kael_attacks(Vector2i(4, 4))
	pyra.shield = 30
	pyra.shield_break_damage = 30
	_use(&"basic", pyra.pos)
	assert_eq(pyra.hp, 300)
	assert_eq(kael.hp, 270)


func test_ember_shield_does_not_reflect_from_afar() -> void:
	state = Fixture.duel([&"pyra", &"pyra"], A, Vector2i(6, 4))
	state.units[1].shield = 20
	state.units[1].shield_break_damage = 30
	_use(&"basic", Vector2i(6, 4))
	assert_eq(state.units[1].shield, 0)
	assert_eq(state.units[0].hp, 300)


func test_ember_shield_can_eliminate_the_attacker() -> void:
	_kael_attacks(Vector2i(4, 4))
	kael.hp = 20
	pyra.shield = 10
	pyra.shield_break_damage = 30
	_use(&"shield_bash", pyra.pos)
	assert_eq(state.score, [0, 1] as Array[int])


# Push and pull

func test_push_free() -> void:
	_kael_attacks(Vector2i(4, 4))
	_use(&"shield_bash", pyra.pos)
	assert_eq(pyra.pos, Vector2i(6, 4))
	assert_eq(pyra.hp, 270)


func test_push_into_map_edge() -> void:
	state = Fixture.duel([&"kael", &"pyra"], Vector2i(7, 4), Vector2i(8, 4))
	_use(&"shield_bash", Vector2i(8, 4))
	assert_eq(state.units[1].pos, Vector2i(8, 4))
	assert_eq(state.units[1].hp, 300 - 30 - 30)


func test_push_into_wall_after_one_tile() -> void:
	_kael_attacks(Vector2i(1, 0), Fixture.board_map(["...#."]))
	kael.pos = Vector2i(0, 0)
	_use(&"shield_bash", pyra.pos)
	assert_eq(pyra.pos, Vector2i(2, 0))
	assert_eq(pyra.hp, 300 - 30 - 15, "one tile left: 15")


func test_push_into_chasm() -> void:
	_kael_attacks(Vector2i(1, 0), Fixture.board_map(["..~.."]))
	kael.pos = Vector2i(0, 0)
	kael.sigil_stacks = 1
	_use(&"shield_bash", pyra.pos)
	assert_eq(pyra.pos, Vector2i(1, 0))
	assert_eq(pyra.hp, 300 - 40 - 30, "no stack on the chasm damage")


func test_push_through_fire_burns_on_each_tile() -> void:
	_kael_attacks(Vector2i(4, 4))
	_light([Vector2i(5, 4), Vector2i(6, 4)])
	var events: Array[GameEvent] = _use(&"shield_bash", pyra.pos)
	assert_eq(pyra.pos, Vector2i(6, 4))
	assert_eq(pyra.hp, 300 - 30 - 40)
	assert_eq(Fixture.types(events).count(&"DamageDealt"), 3)


func test_push_direction_uses_x_when_equal() -> void:
	assert_eq(Combat.push_direction(Vector2i(0, 0), Vector2i(1, 1)), Vector2i.RIGHT)
	assert_eq(Combat.push_direction(Vector2i(0, 0), Vector2i(1, -2)), Vector2i.UP)


func test_chain_hook_pulls_in_a_straight_line_only() -> void:
	_kael_attacks(Vector2i(6, 5))
	assert_eq(engine.legal_targets(state, 0, &"chain_hook").size(), 0)
	pyra.pos = Vector2i(7, 4)
	_light([Vector2i(5, 4)])
	_use(&"chain_hook", pyra.pos)
	assert_eq(pyra.pos, Vector2i(4, 4))
	assert_eq(pyra.hp, 300 - 20 - 20)


func test_chain_hook_stops_at_a_chasm() -> void:
	_kael_attacks(Vector2i(4, 0), Fixture.board_map(["..~.."]))
	kael.pos = Vector2i(0, 0)
	_use(&"chain_hook", pyra.pos)
	assert_eq(pyra.pos, Vector2i(3, 0))
	assert_eq(pyra.hp, 300 - 20 - 30)


func test_bull_rush_stops_and_slows() -> void:
	_kael_attacks(Vector2i(6, 4))
	assert_false(Vector2i(6, 4) in engine.legal_targets(state, 0, &"bull_rush"))
	_use(&"bull_rush", Vector2i(5, 4))
	assert_eq(pyra.slow, 1)
	assert_eq(pyra.hp, 300)


func test_bull_rush_away_does_not_slow() -> void:
	_kael_attacks(Vector2i(6, 4))
	_use(&"bull_rush", Vector2i(3, 2))
	assert_eq(pyra.slow, 0)


func test_earthbreaker_order() -> void:
	_kael_attacks(Vector2i(4, 4))
	kael.cooldowns[&"earthbreaker"] = 0
	var events: Array[GameEvent] = _use(&"earthbreaker", pyra.pos)
	assert_eq(pyra.hp, 230)
	assert_eq(pyra.pos, Vector2i(7, 4))
	assert_eq(kael.shield, 35)
	assert_eq(Fixture.types(events), [&"AbilityCast", &"DamageDealt", &"UnitPushed", &"ShieldGained"] as Array[StringName])


func test_earthbreaker_shields_even_if_the_enemy_dies() -> void:
	_kael_attacks(Vector2i(4, 4))
	kael.cooldowns[&"earthbreaker"] = 0
	pyra.hp = 30
	var types: Array[StringName] = Fixture.types(_use(&"earthbreaker", pyra.pos))
	assert_true(&"ShieldGained" in types)
	assert_false(&"UnitPushed" in types)


# Statuses

func test_highest_status_wins() -> void:
	_kael_attacks(Vector2i(4, 4))
	var events: Array[GameEvent] = []
	Combat.apply_status(pyra, "slow", 2, events)
	Combat.apply_status(pyra, "slow", 1, events)
	assert_eq(pyra.slow, 2)


func test_slow_lasts_one_turn() -> void:
	_kael_attacks(Vector2i(4, 4))
	pyra.slow = 1
	var moves: Array[int] = []
	for i: int in 2:
		engine.apply(state, Command.end_turn(0))
		moves.append(state.move_left)
		engine.apply(state, Command.end_turn(1))
	assert_eq(moves, [3, 4] as Array[int])


func test_root_blocks_walking_and_dashes() -> void:
	_kael_attacks(Vector2i(8, 8))
	pyra.root = 1
	engine.apply(state, Command.end_turn(0))
	assert_eq(engine.legal_moves(state, 1).size(), 0)
	assert_eq(engine.why_unusable(state, 1, &"flame_dash"), "rooted")


func test_preview_changes_nothing() -> void:
	_pyra_attacks(Vector2i(6, 4))
	var before: int = state.state_hash()
	for ability: StringName in [&"basic", &"fireball", &"comet"]:
		assert_gt(engine.preview(state, Command.ability(0, ability, kael.pos)).size(), 1)
	assert_eq(state.state_hash(), before)
