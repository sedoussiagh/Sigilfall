extends GutTest
## Docs/15 section 9: Aëla, Ren and the third styles. Player 0 plays them, and is active. Damage is the middle of its range.

const A: Vector2i = Vector2i(3, 4)

var engine: GameEngine
var state: MatchState
var me: UnitState
var enemy: UnitState


func before_each() -> void:
	engine = Fixture.engine()


func _duel(mine: StringName, enemy_at: Vector2i, map: MapDef = null) -> void:
	state = Fixture.duel([mine, &"kael"], A, enemy_at, map)
	me = state.units[0]
	enemy = state.units[1]


func _use(ability: StringName, target: Vector2i) -> Array[GameEvent]:
	var cmd: Command = Command.ability(state.active_player, ability, target)
	assert_eq(engine.validate(state, cmd), GameEngine.OK, ability)
	return engine.apply(state, cmd)


func test_each_shot_of_aela_gives_two_steps() -> void:
	_duel(&"aela", Vector2i(6, 4))
	_use(&"basic", enemy.pos)
	assert_eq([enemy.hp, state.move_left], [275, 6])


func test_aela_cannot_shoot_next_to_her() -> void:
	_duel(&"aela", Vector2i(4, 4))
	assert_ne(engine.validate(state, Command.ability(0, &"basic", enemy.pos)), GameEngine.OK)


func test_the_falcon_arrow_crosses_the_whole_map() -> void:
	_duel(&"aela", Vector2i(8, 4))
	me.cooldowns[&"hawk_arrow"] = 0
	_use(&"hawk_arrow", Vector2i(4, 4))
	assert_eq(enemy.hp, 300 - 66)


func test_the_net_arrow_roots() -> void:
	_duel(&"aela:volley", Vector2i(6, 4))
	_use(&"net_arrow", enemy.pos)
	assert_eq([enemy.hp, enemy.root], [283, 1])


func test_the_rain_of_arrows_needs_no_sight() -> void:
	_duel(&"aela:volley", Vector2i(7, 4))
	_use(&"arrow_rain", Vector2i(6, 5))
	assert_eq(enemy.hp, 275)


func test_the_fire_arrow_sets_the_tiles_on_fire() -> void:
	_duel(&"aela:sentinel", Vector2i(6, 4))
	_use(&"fire_arrow", enemy.pos)
	assert_eq(enemy.hp, 275)
	assert_true(state.board.fire.has(Vector2i(6, 5)))


func test_the_crossing_goes_through_the_enemy_and_hurts_them() -> void:
	_duel(&"ren", Vector2i(4, 4))
	_use(&"crossing", Vector2i(5, 4))
	assert_eq([me.pos, enemy.hp], [Vector2i(5, 4), 268])


func test_a_crossing_beside_the_enemy_does_not_hurt() -> void:
	_duel(&"ren", Vector2i(4, 5))
	_use(&"crossing", Vector2i(6, 4))
	assert_eq([me.pos, enemy.hp], [Vector2i(6, 4), 300])


func test_no_crossing_without_a_free_tile_behind() -> void:
	var map: MapDef = Fixture.board_map([".........", ".........", ".........", ".........", ".....#...",
		".........", ".........", ".........", "........."])
	_duel(&"ren", Vector2i(4, 4), map)
	assert_false(Vector2i(5, 4) in Targeting.legal_targets(state, me, engine.class_of(me).ability(&"crossing")))


func test_the_dance_strikes_three_times_and_the_bonus_counts_once() -> void:
	_duel(&"ren", Vector2i(4, 4))
	me.power = 20
	_use(&"blade_dance", enemy.pos)
	assert_eq(enemy.hp, 300 - 16 * 3 - 20)


func test_the_last_breath_cuts_through() -> void:
	_duel(&"ren", Vector2i(5, 4))
	me.cooldowns[&"last_breath"] = 0
	_use(&"last_breath", Vector2i(7, 4))
	assert_eq([me.pos, enemy.hp], [Vector2i(7, 4), 230])


func test_the_whirlwind_hits_all_around() -> void:
	_duel(&"ren:whirlwind", Vector2i(4, 5))
	_use(&"whirlwind", A)
	assert_eq(enemy.hp, 250)


func test_the_flying_slash_reaches_far() -> void:
	_duel(&"ren:iaido", Vector2i(6, 4))
	_use(&"focus", A)
	_use(&"flying_slash", enemy.pos)
	assert_eq(enemy.hp, 300 - 45 - 30)


func test_third_styles() -> void:
	_duel(&"kael:colossus", Vector2i(4, 4))
	_use(&"maul", enemy.pos)
	assert_eq([enemy.hp, enemy.slow], [266, 2])
	_duel(&"warden:glacier", Vector2i(6, 4))
	_use(&"ice_prison", enemy.pos)
	assert_eq(enemy.root, 1)
	_duel(&"shade:blades", Vector2i(6, 4))
	_use(&"quickstep", A)
	assert_eq(state.move_left, me.move + 3)
	_duel(&"nyra:tide", Vector2i(5, 4))
	_use(&"tidal_wave", Vector2i(4, 4))
	assert_eq([enemy.hp, enemy.pos], [259, Vector2i(6, 4)])
	_duel(&"morgrave:jailer", Vector2i(6, 4))
	_use(&"chains", enemy.pos)
	assert_eq([enemy.pos, me.thirst], [Vector2i(4, 4), 1])
	_duel(&"pyra:ash", Vector2i(6, 6))
	_use(&"fire_wall", Vector2i(4, 4))
	assert_true(state.board.fire.has(Vector2i(6, 4)))
