extends GutTest
## Docs/15 sections 7 and 9: the thirsty sword of Morgrave. Player 0 is Morgrave, and active.

const A: Vector2i = Vector2i(3, 4)
const NEXT: Vector2i = Vector2i(4, 4)

var engine: GameEngine
var state: MatchState
var knight: UnitState
var enemy: UnitState


func before_each() -> void:
	engine = Fixture.engine()


func _duel(enemy_at: Vector2i, style: StringName = &"morgrave") -> void:
	state = Fixture.duel([style, &"pyra"], A, enemy_at)
	knight = state.units[0]
	enemy = state.units[1]


func _use(ability: StringName, target: Vector2i) -> Array[GameEvent]:
	var cmd: Command = Command.ability(state.active_player, ability, target)
	assert_eq(engine.validate(state, cmd), GameEngine.OK, ability)
	return engine.apply(state, cmd)


func _end_turn() -> Array[GameEvent]:
	return engine.apply(state, Command.end_turn(state.active_player))


func test_a_blow_that_lands_feeds_the_sword() -> void:
	_duel(NEXT)
	var events: Array[GameEvent] = _use(&"basic", NEXT)
	assert_eq(Fixture.types(events), [&"AbilityCast", &"DamageDealt", &"ThirstChanged"] as Array[StringName])
	assert_eq([enemy.hp, knight.thirst], [262, 1])


func test_a_blow_on_a_shield_feeds_and_one_on_a_wall_does_not() -> void:
	_duel(NEXT)
	enemy.shield = 100
	_use(&"basic", NEXT)
	assert_eq([enemy.hp, knight.thirst], [300, 1])
	_duel(Vector2i(8, 8))
	state.board.walls[NEXT] = {"hp": 200, "owner": 1, "timer": 3}
	_use(&"basic", NEXT)
	assert_eq([state.board.walls[NEXT]["hp"], knight.thirst], [162, 0])


func test_red_waltz_hits_the_corners_and_feeds_only_if_it_hits() -> void:
	_duel(Vector2i(4, 5))
	_use(&"red_waltz", A)
	assert_eq([enemy.hp, knight.hp, knight.thirst], [255, 335, 1])
	_duel(Vector2i(8, 8))
	_use(&"red_waltz", A)
	assert_eq(knight.thirst, 0)


func test_black_rush_feeds_next_to_the_enemy() -> void:
	_duel(Vector2i(7, 4))
	_use(&"black_rush", Vector2i(6, 4))
	assert_eq([knight.pos, knight.thirst], [Vector2i(6, 4), 1])
	_duel(Vector2i(7, 4))
	_use(&"black_rush", Vector2i(5, 4))
	assert_eq(knight.thirst, 0)


func test_thirst_stops_at_three() -> void:
	assert_eq(BoardDisplay.THIRST_MAX, engine.rules.thirst_max)
	_duel(NEXT)
	knight.thirst = 2
	_use(&"blood_tithe", A)
	assert_eq([knight.thirst, knight.hp], [3, 315])


func test_blood_tithe_ignores_the_shield_and_never_kills_him() -> void:
	_duel(NEXT)
	knight.shield = 40
	_use(&"blood_tithe", A)
	assert_eq([knight.hp, knight.shield, knight.thirst], [315, 40, 2])
	_duel(NEXT)
	knight.hp = 20
	assert_eq(engine.why_unusable(state, 0, &"blood_tithe"), "not_enough_hp")


func test_quench_spends_the_thirst_when_it_hits() -> void:
	_duel(Vector2i(5, 4))
	knight.thirst = 3
	_use(&"quench", NEXT)
	assert_eq([enemy.hp, knight.thirst], [300 - 34 - 54, 0])


func test_quench_keeps_the_thirst_when_it_misses() -> void:
	_duel(Vector2i(6, 4))
	knight.thirst = 3
	_use(&"quench", NEXT)
	assert_eq([enemy.hp, knight.thirst], [300, 3])


func test_a_turn_without_a_hit_costs_one_thirst() -> void:
	_duel(NEXT)
	_use(&"basic", NEXT)
	_end_turn()
	assert_eq(knight.thirst, 1, "he has hit")
	_end_turn()
	_end_turn()
	assert_eq(knight.thirst, 0)


func test_tyrants_fall_lands_then_crashes() -> void:
	_duel(Vector2i(6, 5))
	knight.cooldowns[&"tyrants_fall"] = 0
	_use(&"tyrants_fall", Vector2i(5, 4))
	assert_eq([knight.pos, enemy.hp, knight.thirst], [Vector2i(5, 4), 220, 1])


func test_sentence_falls_on_its_line_at_his_next_turn() -> void:
	_duel(Vector2i(6, 4), &"morgrave:headsman")
	_use(&"sentence", NEXT)
	assert_eq(state.board.tiles_under(state.board.strikes[0]), [NEXT, Vector2i(5, 4), Vector2i(6, 4)] as Array[Vector2i])
	_end_turn()
	assert_eq(enemy.hp, 300)
	knight.pos = NEXT
	var events: Array[GameEvent] = _end_turn()
	assert_eq(Fixture.types(events).slice(2, 5), [&"StrikeLanded", &"DamageDealt", &"ThirstChanged"] as Array[StringName])
	assert_eq([enemy.hp, knight.hp, knight.thirst], [217, 335, 1], "it spares him")
	assert_true(state.board.strikes.is_empty())
	_end_turn()
	assert_eq(knight.thirst, 1, "the sword counts as a hit of this turn")


func test_a_dodged_sentence_can_still_give_thirst() -> void:
	_duel(Vector2i(6, 4), &"morgrave:headsman")
	_use(&"sentence", NEXT)
	state.board.strikes[0]["miss_thirst"] = 1
	var copy: MatchState = MatchState.from_dict(state.to_dict(), state.board.map)
	assert_eq(copy.board.strikes, state.board.strikes, "saved")
	_end_turn()
	enemy.pos = Vector2i(6, 6)
	_end_turn()
	assert_eq([enemy.hp, knight.thirst], [300, 1])
	_end_turn()
	assert_eq(knight.thirst, 1, "it counts as a hit of this turn")


func test_sentence_is_saved() -> void:
	_duel(Vector2i(8, 8), &"morgrave:headsman")
	knight.thirst = 2
	_use(&"sentence", NEXT)
	var copy: MatchState = MatchState.from_dict(state.to_dict(), state.board.map)
	assert_eq([copy.board.strikes, copy.units[0].thirst], [state.board.strikes, 2])
	assert_eq(state.duplicate_state().to_dict(), state.to_dict())


func test_crimson_harvest_heals_per_thirst() -> void:
	_duel(NEXT, &"morgrave:headsman")
	knight.hp = 200
	knight.thirst = 2
	_use(&"crimson_harvest", NEXT)
	assert_eq([enemy.hp, knight.hp, knight.thirst], [266, 230, 0])


func test_the_bot_plays_both_styles() -> void:
	for style: StringName in [&"morgrave", &"morgrave:headsman"]:
		_duel(Vector2i(7, 4), style)
		var bot: GreedyBot = GreedyBot.new(engine, 3)
		for i: int in 50:
			if state.phase != MatchState.Phase.TURN:
				break
			var cmd: Command = bot.choose(state)
			assert_eq(engine.validate(state, cmd), GameEngine.OK)
			engine.apply(state, cmd)
