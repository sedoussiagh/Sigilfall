extends GutTest
## Docs/15 sections 4 to 8. Player 0 is active.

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


func test_basic_damage_and_single_action() -> void:
	_pyra_attacks(Vector2i(6, 4))
	_use(&"basic", kael.pos)
	assert_eq(kael.hp, 19)
	assert_eq(engine.why_unusable(state, 0, &"fireball"), "action_used")


func test_minimum_range() -> void:
	_pyra_attacks(Vector2i(4, 4))
	assert_eq(engine.legal_targets(state, 0, &"fireball").size(), 0)


func test_grass_hides_from_distance_2() -> void:
	var rows: Array[String] = [".....", "\"....", "\"....", "....."]
	state = Fixture.duel([&"pyra", &"kael"], Vector2i(3, 1), Vector2i(0, 1), Fixture.board_map(rows))
	assert_eq(engine.legal_targets(state, 0, &"basic").size(), 0)
	state = Fixture.duel([&"kael", &"pyra"], Vector2i(1, 1), Vector2i(0, 1), Fixture.board_map(rows))
	assert_eq(engine.legal_targets(state, 0, &"basic").size(), 1)


func test_stacks_and_power_add_up_and_power_is_consumed() -> void:
	_pyra_attacks(Vector2i(6, 4))
	pyra.sigil_stacks = 2
	pyra.power = 4
	_use(&"fireball", kael.pos)
	assert_eq(kael.hp, 22 - 5 - 2 - 4)
	assert_eq(pyra.power, 0)


func test_shield_absorbs_after_bonuses() -> void:
	_pyra_attacks(Vector2i(6, 4))
	pyra.sigil_stacks = 1
	kael.shield = 4
	kael.shield_expires_in = 2
	var events: Array[GameEvent] = _use(&"fireball", kael.pos)
	assert_eq(kael.hp, 20)
	assert_eq(kael.shield, 0)
	assert_true(&"ShieldBroken" in Fixture.types(events))


func test_iron_skin_boosts_the_next_basic_only() -> void:
	_kael_attacks(Vector2i(4, 4))
	_use(&"iron_skin", kael.pos)
	assert_eq(kael.shield, 3)
	state.action_used = false
	_use(&"shield_bash", pyra.pos)
	assert_eq(pyra.hp, 14, "not used by another ability")
	pyra.pos = Vector2i(4, 4)
	state.action_used = false
	_use(&"basic", pyra.pos)
	assert_eq(pyra.hp, 14 - 5)
	assert_eq(kael.next_basic_bonus, 0)


func test_weaker_shield_does_not_replace() -> void:
	_kael_attacks(Vector2i(8, 8))
	kael.shield = 4
	kael.shield_expires_in = 1
	_use(&"iron_skin", kael.pos)
	assert_eq(kael.shield, 4)
	assert_eq(kael.shield_expires_in, 1)


func test_ember_shield_reflects_at_distance_1() -> void:
	_kael_attacks(Vector2i(4, 4))
	pyra.shield = 3
	pyra.shield_break_damage = 2
	_use(&"basic", pyra.pos)
	assert_eq(pyra.hp, 18)
	assert_eq(kael.hp, 20)


func test_ember_shield_does_not_reflect_from_afar() -> void:
	state = Fixture.duel([&"pyra", &"pyra"], A, Vector2i(6, 4))
	state.units[1].shield = 3
	state.units[1].shield_break_damage = 2
	_use(&"basic", Vector2i(6, 4))
	assert_eq(state.units[0].hp, 18)


func test_ember_shield_can_eliminate_the_attacker() -> void:
	_kael_attacks(Vector2i(4, 4))
	kael.hp = 2
	pyra.shield = 1
	pyra.shield_break_damage = 2
	_use(&"shield_bash", pyra.pos)
	assert_eq(state.score, [0, 1] as Array[int])


func test_ult_charge_once_per_turn_even_if_absorbed() -> void:
	_pyra_attacks(Vector2i(6, 4))
	kael.shield = 9
	_use(&"basic", kael.pos)
	assert_eq(pyra.ult_charge, 1)
	state.action_used = false
	_use(&"fireball", kael.pos)
	assert_eq(pyra.ult_charge, 1)


func test_push_free() -> void:
	_kael_attacks(Vector2i(4, 4))
	_use(&"shield_bash", pyra.pos)
	assert_eq(pyra.pos, Vector2i(6, 4))
	assert_eq(pyra.hp, 14)


func test_push_into_map_edge() -> void:
	state = Fixture.duel([&"kael", &"pyra"], Vector2i(7, 4), Vector2i(8, 4))
	_use(&"shield_bash", Vector2i(8, 4))
	assert_eq(state.units[1].pos, Vector2i(8, 4))
	assert_eq(state.units[1].hp, 18 - 4 - 2)


func test_push_into_wall_after_one_tile() -> void:
	_kael_attacks(Vector2i(1, 0), Fixture.board_map(["...#."]))
	kael.pos = Vector2i(0, 0)
	_use(&"shield_bash", pyra.pos)
	assert_eq(pyra.pos, Vector2i(2, 0))
	assert_eq(pyra.hp, 12)


func test_push_into_chasm() -> void:
	_kael_attacks(Vector2i(1, 0), Fixture.board_map(["..~.."]))
	kael.pos = Vector2i(0, 0)
	kael.sigil_stacks = 1
	_use(&"shield_bash", pyra.pos)
	assert_eq(pyra.pos, Vector2i(1, 0))
	assert_eq(pyra.hp, 18 - 5 - 3, "no stack on the chasm damage")


func test_push_direction_uses_x_when_equal() -> void:
	assert_eq(Combat.push_direction(Vector2i(0, 0), Vector2i(1, 1)), Vector2i.RIGHT)
	assert_eq(Combat.push_direction(Vector2i(0, 0), Vector2i(1, -2)), Vector2i.UP)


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


func test_flame_dash_crosses_enemy_and_chasm() -> void:
	_pyra_attacks(Vector2i(1, 0), Fixture.board_map([".....", "~....", ".....", "#....", "....."]))
	pyra.pos = Vector2i(0, 0)
	pyra.sigil_stacks = 3
	var targets: Array[Vector2i] = engine.legal_targets(state, 0, &"flame_dash")
	assert_eq(targets, [Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 2)] as Array[Vector2i])
	_use(&"flame_dash", Vector2i(2, 0))
	assert_eq(kael.hp, 21, "1 damage, no stack")
	assert_eq(pyra.pos, Vector2i(2, 0))
	assert_false(state.action_used)
	assert_eq(engine.why_unusable(state, 0, &"flame_dash"), "swift_used")


func test_bull_rush_stops_and_slows() -> void:
	_kael_attacks(Vector2i(6, 4))
	assert_false(Vector2i(6, 4) in engine.legal_targets(state, 0, &"bull_rush"))
	_use(&"bull_rush", Vector2i(5, 4))
	assert_eq(pyra.slow, 1)
	assert_eq(pyra.hp, 18)


func test_bull_rush_away_does_not_slow() -> void:
	_kael_attacks(Vector2i(6, 4))
	_use(&"bull_rush", Vector2i(3, 2))
	assert_eq(pyra.slow, 0)


func test_inferno_goes_through_everything() -> void:
	_pyra_attacks(Vector2i(5, 0), Fixture.board_map([".#.\"..."]))
	pyra.pos = Vector2i(0, 0)
	pyra.ult_charge = 6
	pyra.sigil_stacks = 1
	state.board.walls[Vector2i(2, 0)] = {"hp": 3, "owner": 1, "timer": 3}
	_use(&"inferno", Vector2i(1, 0))
	assert_eq(kael.hp, 22 - 7)
	assert_eq(state.board.walls.size(), 0)
	assert_eq(pyra.ult_charge, 1, "reset, then 1 for the damage")


func test_inferno_can_miss() -> void:
	_pyra_attacks(Vector2i(6, 5))
	pyra.ult_charge = 6
	_use(&"inferno", Vector2i(4, 4))
	assert_eq(kael.hp, 22)
	assert_eq(pyra.ult_charge, 0)


func test_earthbreaker_order() -> void:
	_kael_attacks(Vector2i(4, 4))
	kael.ult_charge = 6
	var events: Array[GameEvent] = _use(&"earthbreaker", pyra.pos)
	assert_eq(pyra.hp, 12)
	assert_eq(pyra.pos, Vector2i(5, 4))
	assert_eq(kael.shield, 4)
	assert_eq(Fixture.types(events), [
		&"AbilityCast", &"DamageDealt", &"UltCharged", &"UnitPushed", &"ShieldGained"] as Array[StringName])


func test_earthbreaker_shields_even_if_the_enemy_dies() -> void:
	_kael_attacks(Vector2i(4, 4))
	kael.ult_charge = 6
	pyra.hp = 3
	var types: Array[StringName] = Fixture.types(_use(&"earthbreaker", pyra.pos))
	assert_true(&"ShieldGained" in types)
	assert_false(&"UnitPushed" in types)


func test_preview_changes_nothing() -> void:
	_pyra_attacks(Vector2i(6, 4))
	var before: int = state.state_hash()
	assert_true(&"DamageDealt" in Fixture.types(engine.preview(state, Command.ability(0, &"basic", kael.pos))))
	assert_eq(state.state_hash(), before)
