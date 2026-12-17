extends GutTest
## Docs/15 sections 7 to 9: Chill, Frozen Wall, Glide, Blizzard. Player 0 is the Warden, and active.

const A: Vector2i = Vector2i(3, 4)

var engine: GameEngine
var state: MatchState
var warden: UnitState
var enemy: UnitState


func before_each() -> void:
	engine = Fixture.engine()


func _duel(enemy_class: StringName, enemy_at: Vector2i, map: MapDef = null) -> void:
	state = Fixture.duel([&"warden", enemy_class], A, enemy_at, map)
	warden = state.units[0]
	enemy = state.units[1]


func _use(ability: StringName, target: Vector2i, second: Vector2i = UnitState.NO_POS) -> Array[GameEvent]:
	var cmd: Command = Command.ability(state.active_player, ability, target, second)
	assert_eq(engine.validate(state, cmd), GameEngine.OK, ability)
	return engine.apply(state, cmd)


func _end_turn() -> Array[GameEvent]:
	return engine.apply(state, Command.end_turn(state.active_player))


func _wall(tiles: Array[Vector2i], owner_player: int = 0) -> void:
	for tile: Vector2i in tiles:
		state.board.walls[tile] = {"hp": 30, "owner": owner_player, "timer": 3}


func test_three_ice_darts_root_for_one_turn() -> void:
	_duel(&"pyra", Vector2i(6, 4))
	for i: int in 2:
		_use(&"basic", enemy.pos)
		_end_turn()
		assert_eq(state.move_left, 4)
		assert_eq(enemy.chill, i + 1)
		_end_turn()
	_use(&"basic", enemy.pos)
	assert_eq(enemy.hp, 300 - 3 * 20)
	assert_eq(engine.move_next_turn(enemy), 0, "shown before it happens")
	assert_has(Fixture.types(_end_turn()), &"UnitFrozen")
	assert_eq([state.move_left, enemy.chill], [0, 0])
	assert_eq(engine.why_unusable(state, 1, &"flame_dash"), "rooted")
	_end_turn()
	_end_turn()
	assert_eq(state.move_left, 4)


func test_chill_past_the_limit_is_lost() -> void:
	_duel(&"pyra", Vector2i(6, 4))
	enemy.chill = 5
	_end_turn()
	assert_eq([state.move_left, enemy.chill], [0, 0])


func test_an_attack_that_breaks_frost_ward_chills_at_any_distance() -> void:
	_duel(&"pyra", Vector2i(7, 4))
	_use(&"frost_ward", A)
	assert_eq(warden.shield, 35)
	_end_turn()
	enemy.chill = 1
	_use(&"basic", A)
	assert_eq(enemy.chill, 1, "not broken yet")
	_use(&"fireball", A)
	assert_eq(enemy.chill, 3)
	assert_eq(state.move_left, 4, "the root is for the next turn")
	_end_turn()
	_end_turn()
	assert_eq(state.move_left, 0)


func test_fire_and_comets_break_frost_ward_without_chill() -> void:
	_duel(&"pyra", Vector2i(7, 4))
	_use(&"frost_ward", A)
	warden.shield = 20
	state.board.fire[A] = {"owner": 1, "timer": 2}
	_end_turn()
	assert_eq([warden.shield, enemy.chill], [0, 0])


func test_frozen_wall_takes_two_neighbor_tiles() -> void:
	_duel(&"pyra", Vector2i(6, 4))
	assert_eq(engine.validate(state, Command.ability(0, &"frozen_wall", Vector2i(5, 4))), "bad_target", "one tile")
	assert_eq(engine.validate(state, Command.ability(0, &"frozen_wall", Vector2i(5, 4), Vector2i(5, 6))), "bad_target", "apart")
	assert_eq(engine.validate(state, Command.ability(0, &"frozen_wall", Vector2i(5, 4), enemy.pos)), "bad_target", "on a unit")
	assert_eq(engine.validate(state, Command.ability(0, &"basic", enemy.pos, A)), "bad_target", "only walls have two tiles")
	state.board.shards[Vector2i(5, 3)] = {"type": "power", "greater": false}
	assert_eq(engine.validate(state, Command.ability(0, &"frozen_wall", Vector2i(5, 4), Vector2i(5, 3))), "bad_target", "on a shard")
	state.board.fire[Vector2i(5, 4)] = {"owner": 1, "timer": 2}
	_use(&"frozen_wall", Vector2i(5, 4), Vector2i(5, 5))
	assert_eq(state.board.walls.size(), 2)
	assert_false(state.board.fire.has(Vector2i(5, 4)), "puts the fire out")


func test_a_wall_blocks_steps_and_sight() -> void:
	_duel(&"pyra", Vector2i(6, 4))
	_wall([Vector2i(5, 4), Vector2i(5, 5)])
	assert_false(state.board.is_walkable(Vector2i(5, 4)))
	assert_false(LineOfSight.is_clear(state.board, A, enemy.pos))
	assert_does_not_have(engine.legal_targets(state, 0, &"basic"), enemy.pos)
	_end_turn()
	assert_does_not_have(engine.legal_targets(state, 1, &"flame_dash"), Vector2i(4, 4))


func test_a_wall_stays_for_three_enemy_turns() -> void:
	_duel(&"pyra", Vector2i(7, 4))
	_use(&"frozen_wall", Vector2i(5, 4), Vector2i(5, 5))
	for i: int in 2:
		_end_turn()
		_end_turn()
		assert_eq(state.board.walls.size(), 2)
	_end_turn()
	_end_turn()
	assert_eq(state.board.walls.size(), 0)


func test_the_enemy_can_break_a_wall() -> void:
	_duel(&"kael", Vector2i(6, 4))
	_wall([Vector2i(5, 4), Vector2i(5, 5)])
	state.board.walls[Vector2i(5, 4)]["hp"] = 60
	_end_turn()
	enemy.power = 10
	enemy.next_basic_bonus = 30
	var events: Array[GameEvent] = _use(&"shield_bash", Vector2i(5, 4))
	assert_eq(Fixture.types(events), [&"AbilityCast", &"WallDamaged"] as Array[StringName], "a wall can't be pushed")
	assert_eq(state.board.walls[Vector2i(5, 4)]["hp"], 20)
	assert_eq(enemy.power, 0)
	events = _use(&"basic", Vector2i(5, 4))
	assert_eq(Fixture.types(events), [&"AbilityCast", &"WallDamaged", &"WallMelted"] as Array[StringName])
	assert_eq(enemy.next_basic_bonus, 30, "kept for the hero")
	assert_true(state.board.is_walkable(Vector2i(5, 4)))


func test_fireball_breaks_a_wall_and_lights_the_tile() -> void:
	_duel(&"pyra", Vector2i(7, 4))
	_wall([Vector2i(5, 4), Vector2i(5, 5)])
	state.board.walls[Vector2i(5, 4)]["hp"] = 20
	_end_turn()
	_use(&"fireball", Vector2i(5, 4))
	assert_false(state.board.walls.has(Vector2i(5, 4)))
	assert_true(state.board.walls.has(Vector2i(5, 5)))
	assert_eq(state.board.fire.keys().size(), 4, "not under the wall that stands")


func test_inferno_destroys_walls() -> void:
	_duel(&"pyra", Vector2i(7, 4))
	_wall([Vector2i(5, 4), Vector2i(6, 4)])
	_end_turn()
	enemy.cooldowns[&"inferno"] = 0
	_use(&"inferno", Vector2i(6, 4))
	assert_eq(state.board.walls.size(), 0)
	assert_eq(warden.hp, 230)


func test_a_comet_spares_a_wall() -> void:
	_duel(&"pyra", Vector2i(7, 4))
	_wall([Vector2i(5, 4), Vector2i(5, 5)])
	_end_turn()
	_use(&"comet", Vector2i(5, 4))
	_end_turn()
	_end_turn()
	assert_eq(state.board.walls[Vector2i(5, 4)]["hp"], 30)


func test_a_push_into_a_wall_is_a_collision() -> void:
	_duel(&"kael", Vector2i(4, 4))
	_wall([Vector2i(2, 4), Vector2i(2, 5)])
	_end_turn()
	_use(&"shield_bash", A)
	assert_eq(warden.hp, 300 - 30 - 30)


func test_shatter_hits_and_chills_the_enemy_next_to_the_tile() -> void:
	_duel(&"pyra", Vector2i(6, 4))
	_wall([Vector2i(5, 4), Vector2i(5, 5)])
	warden.sigil_stacks = 1
	_use(&"shatter", Vector2i(5, 4))
	assert_eq([enemy.hp, enemy.chill], [300 - 50 - 10, 1])
	assert_eq(state.board.walls.keys(), [Vector2i(5, 5)] as Array[Vector2i])


func test_shatter_far_from_the_enemy_only_opens_the_way() -> void:
	_duel(&"pyra", Vector2i(6, 4))
	_wall([Vector2i(5, 4), Vector2i(5, 5)])
	_wall([Vector2i(4, 4)], 1)
	warden.power = 20
	assert_does_not_have(engine.legal_targets(state, 0, &"shatter"), Vector2i(4, 4), "not his wall")
	_use(&"shatter", Vector2i(5, 5))
	assert_eq([enemy.hp, enemy.chill, warden.power], [300, 0, 20])


func test_shatter_threatens_the_tiles_around_the_walls() -> void:
	_duel(&"pyra", Vector2i(8, 8))
	warden.cooldowns[&"basic"] = 5
	_wall([Vector2i(5, 4)])
	assert_has(engine.threat_tiles(state, 0), Vector2i(6, 4))


func test_glide_goes_on_until_something_stops_it() -> void:
	_duel(&"pyra", Vector2i(3, 1), Fixture.board_map([
		".........", ".........", ".........", ".........", "......~..", ".........", "...#.....", ".........", "........."]))
	state.board.fire[Vector2i(4, 4)] = {"owner": 1, "timer": 2}
	state.board.shards[Vector2i(4, 4)] = {"type": "power", "greater": false}
	_use(&"glide", Vector2i(4, 4))
	assert_eq(warden.pos, Vector2i(5, 4), "before the chasm")
	assert_eq(warden.hp, 300, "over the fire")
	assert_false(state.board.shards.has(Vector2i(4, 4)), "the shard on the way is taken")
	assert_gt(warden.power, 0)
	warden.pos = A
	warden.cooldowns[&"glide"] = 0
	_use(&"glide", Vector2i(3, 3))
	assert_eq(warden.pos, Vector2i(3, 2), "before the enemy")
	warden.pos = Vector2i(3, 5)
	warden.cooldowns[&"glide"] = 0
	assert_does_not_have(engine.legal_targets(state, 0, &"glide"), Vector2i(3, 6), "nowhere to go")
	warden.root = 1
	assert_eq(engine.why_unusable(state, 0, &"glide"), "rooted")


func test_blizzard_ignores_walls_and_roots() -> void:
	_duel(&"kael", Vector2i(6, 4))
	_wall([Vector2i(5, 4), Vector2i(5, 5)])
	warden.cooldowns[&"blizzard"] = 0
	_use(&"blizzard", enemy.pos)
	assert_eq(enemy.hp, 250)
	_end_turn()
	assert_eq(state.move_left, 0)


func test_walls_and_chill_are_saved() -> void:
	_duel(&"pyra", Vector2i(6, 4))
	_use(&"frozen_wall", Vector2i(5, 4), Vector2i(5, 5))
	enemy.chill = 2
	var copy: MatchState = MatchState.from_dict(state.to_dict(), state.board.map)
	assert_eq(copy.state_hash(), state.state_hash())
	copy.units[1].chill = 1
	assert_ne(copy.state_hash(), state.state_hash())
	var cmd: Command = Command.ability(0, &"frozen_wall", Vector2i(5, 4), Vector2i(5, 5))
	assert_eq(Command.from_dict(JSON.parse_string(JSON.stringify(cmd.to_dict()))).second, Vector2i(5, 5))
