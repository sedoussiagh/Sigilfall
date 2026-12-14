extends GutTest
## Docs/15 sections 5, 8 and 9: shadow, smoke, damage spells. Player 0 is the Shade, and active.

const A: Vector2i = Vector2i(3, 4)

var engine: GameEngine
var state: MatchState
var shade: UnitState
var enemy: UnitState


func before_each() -> void:
	engine = Fixture.engine()


func _duel(enemy_class: StringName, enemy_at: Vector2i, map: MapDef = null) -> void:
	state = Fixture.duel([&"shade", enemy_class], A, enemy_at, map)
	shade = state.units[0]
	enemy = state.units[1]


func _use(ability: StringName, target: Vector2i) -> Array[GameEvent]:
	var cmd: Command = Command.ability(state.active_player, ability, target)
	assert_eq(engine.validate(state, cmd), GameEngine.OK, ability)
	return engine.apply(state, cmd)


func _end_turn() -> Array[GameEvent]:
	return engine.apply(state, Command.end_turn(state.active_player))


func test_shadow_step_then_swap_comes_back() -> void:
	_duel(&"pyra", Vector2i(8, 8))
	assert_eq(engine.legal_targets(state, 0, &"shadow_swap"), [] as Array[Vector2i], "no shadow yet")
	var events: Array[GameEvent] = _use(&"shadow_step", Vector2i(5, 5))
	assert_eq(Fixture.types(events), [&"AbilityCast", &"UnitTeleported", &"ShadowPlaced"] as Array[StringName])
	assert_eq([shade.pos, shade.shadow], [Vector2i(5, 5), A])
	_use(&"shadow_swap", A)
	assert_eq([shade.pos, shade.shadow], [A, Vector2i(5, 5)])


func test_the_shadow_lasts_three_enemy_turns() -> void:
	_duel(&"pyra", Vector2i(8, 8))
	_use(&"shadow_step", Vector2i(5, 5))
	_end_turn()
	_end_turn()
	assert_eq(shade.shadow_timer, 2)
	_use(&"shadow_swap", A)
	assert_eq(shade.shadow_timer, 2, "swapping doesn't make it last longer")
	_end_turn()
	_end_turn()
	assert_eq(shade.shadow_timer, 1)
	_end_turn()
	assert_true(shade.has_shadow())
	assert_has(Fixture.types(_end_turn()), &"ShadowFaded")
	assert_false(shade.has_shadow())


func test_the_dagger_reaches_three_tiles_and_hurts_less_from_afar() -> void:
	_duel(&"kael", Vector2i(4, 4))
	_use(&"basic", enemy.pos)
	assert_eq(enemy.hp, 270, "next to her: 26 to 34")
	_duel(&"kael", Vector2i(6, 4))
	_use(&"basic", enemy.pos)
	assert_eq(enemy.hp, 278, "3 tiles away: 18 to 26")
	_duel(&"kael", Vector2i(7, 4))
	assert_eq(engine.legal_targets(state, 0, &"basic"), [] as Array[Vector2i], "4 tiles: too far")


func test_shadow_step_crosses_everything_but_lands_on_free_floor() -> void:
	_duel(&"pyra", Vector2i(5, 4), Fixture.board_map([
		".........", ".........", ".........", "...#.....", "..#.~....", "...~.....", ".........", ".........", "........."]))
	var landings: Array[Vector2i] = engine.legal_targets(state, 0, &"shadow_step")
	assert_has(landings, Vector2i(3, 2), "over an obstacle")
	assert_has(landings, Vector2i(6, 4), "over a chasm and the enemy")
	for tile: Vector2i in [Vector2i(3, 3), Vector2i(4, 4), Vector2i(5, 4), A, Vector2i(7, 4)]:
		assert_does_not_have(landings, tile)


func test_teleports_work_while_rooted_and_burn_on_landing() -> void:
	_duel(&"pyra", Vector2i(8, 8))
	shade.root = 1
	state.board.fire[Vector2i(5, 5)] = {"owner": 1, "timer": 2}
	_use(&"shadow_step", Vector2i(5, 5))
	assert_eq(shade.hp, 280)


func test_swap_needs_a_free_tile_and_the_shadow_blocks_nothing() -> void:
	_duel(&"pyra", Vector2i(8, 8))
	_use(&"shadow_step", Vector2i(5, 5))
	assert_true(state.is_free(A))
	enemy.pos = A
	assert_eq(engine.legal_targets(state, 0, &"shadow_swap"), [] as Array[Vector2i])
	enemy.pos = Vector2i(8, 8)
	state.board.walls[A] = {"hp": 30, "owner": 1, "timer": 3}
	assert_eq(engine.legal_targets(state, 0, &"shadow_swap"), [] as Array[Vector2i])


func test_smoke_stops_bolts_but_not_comets() -> void:
	_duel(&"pyra", Vector2i(7, 4))
	_use(&"smoke_bomb", A)
	assert_eq(state.board.smoke.size(), 9)
	_end_turn()
	assert_eq(engine.legal_targets(state, 1, &"basic"), [] as Array[Vector2i])
	assert_has(engine.legal_targets(state, 1, &"comet"), A)
	_end_turn()
	_end_turn()
	assert_eq(state.board.smoke.size(), 9, "two enemy turns")
	_end_turn()
	assert_eq(state.board.smoke.size(), 0)


func test_smoke_protects_only_its_owner() -> void:
	_duel(&"kael", Vector2i(4, 4))
	_use(&"smoke_bomb", A)
	_use(&"basic", enemy.pos)
	assert_eq(enemy.hp, 270, "the enemy is in the smoke too")
	_end_turn()
	var events: Array[GameEvent] = _use(&"basic", A)
	assert_eq(shade.hp, 290)
	assert_eq(events.back().data["smoke"], 20)
	state.board.fire[A] = {"owner": 1, "timer": 2}
	_end_turn()
	_end_turn()
	assert_eq(shade.hp, 290, "never below 0")


func test_the_preview_counts_the_smoke() -> void:
	_duel(&"kael", Vector2i(4, 4))
	_use(&"smoke_bomb", A)
	_end_turn()
	var events: Array[GameEvent] = engine.preview(state, Command.ability(1, &"basic", A), SigilRng.Luck.LOW)
	assert_eq(events.back().data["amount"], 6)


func test_backstab_hits_harder_near_the_shadow() -> void:
	_duel(&"kael", Vector2i(4, 4))
	_use(&"backstab", enemy.pos)
	assert_eq(enemy.hp, 260, "no shadow")
	shade.cooldowns[&"backstab"] = 0
	shade.shadow = Vector2i(5, 5)
	_use(&"backstab", enemy.pos)
	assert_eq(enemy.hp, 220, "a diagonal isn't next to it")
	state.ap = 6
	for tile: Vector2i in [Vector2i(5, 4), Vector2i(4, 4)]:
		enemy.hp = 300
		shade.cooldowns[&"backstab"] = 0
		shade.shadow = tile
		_use(&"backstab", enemy.pos)
		assert_eq(enemy.hp, 230)


func test_step_behind_and_backstab_in_one_turn() -> void:
	_duel(&"pyra", Vector2i(4, 4))
	_use(&"shadow_step", Vector2i(5, 4))
	_use(&"backstab", enemy.pos)
	assert_eq(enemy.hp, 230)


func test_assassinate_finishes_below_forty_percent() -> void:
	for hp: int in [120, 121]:
		_duel(&"kael", Vector2i(4, 4))
		shade.cooldowns[&"assassinate"] = 0
		enemy.hp = hp
		enemy.shield = 200
		enemy.shield_expires_in = 2
		_use(&"assassinate", enemy.pos)
		assert_eq(enemy.shield, 80 if hp == 120 else 130)


func test_shadow_and_smoke_are_saved() -> void:
	_duel(&"pyra", Vector2i(8, 8))
	_use(&"shadow_step", Vector2i(5, 5))
	_use(&"smoke_bomb", Vector2i(5, 5))
	var copy: MatchState = MatchState.from_dict(state.to_dict(), state.board.map)
	assert_eq(copy.state_hash(), state.state_hash())
	copy.units[0].shadow = Vector2i(0, 0)
	assert_ne(copy.state_hash(), state.state_hash())
