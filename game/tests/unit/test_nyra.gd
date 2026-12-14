extends GutTest
## Docs/15 sections 4, 8 and 9: the spear of Nyra. Player 0 is Nyra, and active.

const A: Vector2i = Vector2i(1, 4)
const FOE: Vector2i = Vector2i(4, 4)

var engine: GameEngine
var state: MatchState
var nyra: UnitState
var enemy: UnitState


func before_each() -> void:
	engine = Fixture.engine()


func _duel(enemy_at: Vector2i, rows: Array[String] = []) -> void:
	state = Fixture.duel([&"nyra", &"pyra"], A, enemy_at, null if rows.is_empty() else Fixture.board_map(rows))
	nyra = state.units[0]
	enemy = state.units[1]


func _use(ability: StringName, target: Vector2i) -> Array[GameEvent]:
	var cmd: Command = Command.ability(state.active_player, ability, target)
	assert_eq(engine.validate(state, cmd), GameEngine.OK, ability)
	return engine.apply(state, cmd)


func _next_turn() -> void:
	engine.apply(state, Command.end_turn(0))
	engine.apply(state, Command.end_turn(1))


func test_throw_plants_the_spear_behind_the_enemy() -> void:
	_duel(FOE)
	var events: Array[GameEvent] = _use(&"spear_throw", FOE)
	assert_eq(Fixture.types(events), [&"AbilityCast", &"DamageDealt", &"SpearPlanted"] as Array[StringName])
	assert_eq([enemy.hp, nyra.spear], [250, Vector2i(5, 4)])


func test_the_spear_is_planted_under_an_enemy_with_their_back_to_something() -> void:
	for tile: String in ["#", "~"]:
		var rows: Array[String] = []
		for y: int in 9:
			rows.append("....." + (tile if y == 4 else ".") + "...")
		_duel(FOE, rows)
		_use(&"spear_throw", FOE)
		assert_eq(nyra.spear, FOE, tile)


func test_throw_on_an_empty_tile_hurts_nobody() -> void:
	_duel(Vector2i(4, 5))
	_use(&"spear_throw", Vector2i(4, 4))
	assert_eq([enemy.hp, nyra.spear], [300, Vector2i(4, 4)])


func test_throw_on_a_wall_stops_in_front_unless_it_breaks() -> void:
	for hp: int in [30, 200]:
		_duel(Vector2i(8, 8))
		state.board.walls[FOE] = {"hp": hp, "owner": 1, "timer": 3}
		_use(&"spear_throw", FOE)
		assert_eq(nyra.spear, FOE if hp == 30 else Vector2i(3, 4))


func test_throw_goes_straight_and_needs_the_spear() -> void:
	_duel(FOE)
	assert_false(Vector2i(3, 5) in engine.legal_targets(state, 0, &"spear_throw"))
	nyra.spear = Vector2i(8, 8)
	assert_eq(engine.why_unusable(state, 0, &"spear_throw"), "no_spear")


func test_recall_in_the_turn_of_the_throw_hurts_on_its_way() -> void:
	_duel(FOE)
	_use(&"spear_throw", FOE)
	var events: Array[GameEvent] = _use(&"recall", Vector2i(5, 4))
	assert_eq(Fixture.types(events), [&"AbilityCast", &"SpearBack", &"DamageDealt"] as Array[StringName])
	assert_eq([enemy.hp, nyra.is_spear_planted()], [196, false])


func test_recall_misses_an_enemy_who_left_the_line() -> void:
	_duel(FOE)
	_use(&"spear_throw", FOE)
	_next_turn()
	enemy.pos = Vector2i(4, 5)
	_use(&"recall", Vector2i(5, 4))
	assert_eq([enemy.hp, nyra.is_spear_planted()], [250, false])


func test_the_way_back_crosses_the_tiles_of_the_line_of_sight() -> void:
	_duel(FOE)
	nyra.spear = Vector2i(4, 5)
	assert_eq(Targeting.spear_path(nyra), [Vector2i(4, 5), Vector2i(3, 5), Vector2i(2, 4)] as Array[Vector2i])
	nyra.spear = Vector2i(3, 6)
	assert_eq(Targeting.spear_path(nyra), [Vector2i(3, 6), Vector2i(2, 5)] as Array[Vector2i], "a corner touches neither side")


func test_recall_goes_through_walls() -> void:
	_duel(FOE)
	nyra.spear = Vector2i(6, 4)
	state.board.walls[Vector2i(3, 4)] = {"hp": 30, "owner": 1, "timer": 3}
	_use(&"recall", Vector2i(6, 4))
	assert_eq([enemy.hp, state.board.walls[Vector2i(3, 4)]["hp"]], [246, 30])


func test_thrust_and_high_guard_are_weaker_without_the_spear() -> void:
	_duel(Vector2i(4, 4))
	nyra.spear = Vector2i(8, 8)
	assert_eq(engine.legal_targets(state, 0, &"basic"), [] as Array[Vector2i], "range 1 to 2 only")
	enemy.pos = Vector2i(3, 4)
	_use(&"basic", enemy.pos)
	_use(&"high_guard", A)
	assert_eq([enemy.hp, nyra.shield], [277, 35])
	_duel(Vector2i(3, 4))
	_use(&"basic", enemy.pos)
	_use(&"high_guard", A)
	assert_eq([enemy.hp, nyra.shield], [266, 45])


func test_vault_jumps_over_everything_and_takes_the_spear() -> void:
	_duel(Vector2i(2, 4))
	nyra.spear = FOE
	state.board.walls[Vector2i(3, 4)] = {"hp": 30, "owner": 1, "timer": 3}
	var events: Array[GameEvent] = _use(&"vault", FOE)
	assert_eq(Fixture.types(events), [&"AbilityCast", &"UnitMoved", &"SpearBack"] as Array[StringName])
	assert_eq([nyra.pos, nyra.is_spear_planted()], [FOE, false])


func test_vault_needs_a_free_tile_in_range_and_free_legs() -> void:
	_duel(FOE)
	nyra.spear = FOE
	assert_eq(engine.legal_targets(state, 0, &"vault"), [] as Array[Vector2i], "the enemy stands on it")
	nyra.spear = Vector2i(6, 4)
	assert_eq(engine.legal_targets(state, 0, &"vault"), [] as Array[Vector2i], "5 tiles away")
	nyra.spear = Vector2i(4, 5)
	nyra.root = 1
	assert_eq(engine.why_unusable(state, 0, &"vault"), "rooted")


func test_nyra_walks_over_her_spear_and_goes_on_with_it() -> void:
	_duel(Vector2i(8, 8))
	nyra.spear = Vector2i(2, 4)
	var events: Array[GameEvent] = engine.apply(state, Command.move(0, [Vector2i(2, 4), Vector2i(3, 4)] as Array[Vector2i]))
	assert_eq(Fixture.types(events), [&"UnitMoved", &"SpearBack", &"UnitMoved"] as Array[StringName])
	assert_eq([nyra.pos, nyra.is_spear_planted()], [Vector2i(3, 4), false])


func test_the_enemy_walks_over_the_spear_without_taking_it() -> void:
	_duel(FOE)
	nyra.spear = Vector2i(5, 4)
	engine.apply(state, Command.end_turn(0))
	engine.apply(state, Command.move(1, [Vector2i(5, 4)] as Array[Vector2i]))
	assert_eq([enemy.pos, nyra.spear], [Vector2i(5, 4), Vector2i(5, 4)])


func test_skylance_hits_the_line_and_pushes() -> void:
	_duel(FOE)
	nyra.cooldowns[&"skylance"] = 0
	nyra.spear = Vector2i(8, 8)
	_use(&"skylance", Vector2i(2, 4))
	assert_eq([enemy.hp, enemy.pos, nyra.spear], [230, Vector2i(6, 4), Vector2i(8, 8)])


func test_the_spear_is_saved_and_old_files_still_load() -> void:
	_duel(FOE)
	nyra.spear = Vector2i(5, 4)
	var saved: Dictionary = nyra.to_dict()
	assert_eq(UnitState.from_dict(saved).spear, Vector2i(5, 4))
	assert_eq(nyra.duplicate_state().spear, Vector2i(5, 4))
	saved.erase("spear")
	assert_false(UnitState.from_dict(saved).is_spear_planted())


func _tempest(enemy_at: Vector2i) -> void:
	state = Fixture.duel([&"nyra:tempest", &"pyra"], A, enemy_at)
	nyra = state.units[0]
	enemy = state.units[1]


func test_tempest_replaces_recall_and_high_guard() -> void:
	_tempest(FOE)
	var ids: Array = engine.class_of(nyra).abilities.map(func(ability: AbilityDef) -> StringName: return ability.id)
	assert_eq(ids, [&"basic", &"spear_throw", &"arc", &"vault", &"lightning_rod", &"skylance"])


func test_lightning_rod_strikes_around_the_planted_spear() -> void:
	_tempest(FOE)
	assert_eq(engine.legal_targets(state, 0, &"lightning_rod"), [] as Array[Vector2i], "needs a planted spear")
	nyra.spear = Vector2i(5, 5)
	assert_eq(engine.legal_targets(state, 0, &"lightning_rod"), [Vector2i(5, 5)] as Array[Vector2i])
	var events: Array[GameEvent] = _use(&"lightning_rod", Vector2i(5, 5))
	assert_eq(Fixture.types(events), [&"AbilityCast", &"DamageDealt"] as Array[StringName])
	assert_eq([enemy.hp, nyra.spear], [248, Vector2i(5, 5)])
	nyra.cooldowns[&"lightning_rod"] = 0
	enemy.pos = Vector2i(7, 5)
	_use(&"lightning_rod", Vector2i(5, 5))
	assert_eq(enemy.hp, 248, "two tiles away: missed")


func test_arc_hits_on_the_way_and_the_spear_stays() -> void:
	_tempest(FOE)
	_use(&"spear_throw", FOE)
	var events: Array[GameEvent] = _use(&"arc", Vector2i(5, 4))
	assert_eq(Fixture.types(events), [&"AbilityCast", &"DamageDealt"] as Array[StringName])
	assert_eq([enemy.hp, nyra.spear], [200, Vector2i(5, 4)])


func test_the_bot_plays_whole_matches_with_nyra() -> void:
	for match_seed: int in 4:
		state = Fixture.duel([&"nyra" if match_seed < 2 else &"nyra:tempest", &"nyra"], A, Vector2i(7, 4))
		var bot: GreedyBot = GreedyBot.new(engine, match_seed)
		for i: int in 60:
			if state.phase != MatchState.Phase.TURN:
				break
			var cmd: Command = bot.choose(state)
			assert_eq(engine.validate(state, cmd), GameEngine.OK)
			engine.apply(state, cmd)
