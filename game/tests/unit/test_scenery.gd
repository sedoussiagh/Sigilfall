extends GutTest
## Docs/15 section 15: barrels, cracked pillars, cracked slabs. Player 0 is active.

const A: Vector2i = Vector2i(2, 4)

var engine: GameEngine
var state: MatchState
var me: UnitState
var enemy: UnitState


func before_each() -> void:
	engine = Fixture.engine()


func _duel(hero: StringName, enemy_at: Vector2i, props: Dictionary, map: MapDef = null) -> void:
	state = Fixture.duel([hero, &"kael"], A, enemy_at, map)
	me = state.units[0]
	enemy = state.units[1]
	for tile: Vector2i in props:
		state.board.props[tile] = {"kind": props[tile], "hp": 40 if props[tile] == "pillar" else 0}


func _use(ability: StringName, target: Vector2i) -> Array[GameEvent]:
	var cmd: Command = Command.ability(state.active_player, ability, target)
	assert_eq(engine.validate(state, cmd), GameEngine.OK, ability)
	return engine.apply(state, cmd)


func _walk(path: Array[Vector2i]) -> Array[GameEvent]:
	return engine.apply(state, Command.move(state.active_player, path))


func test_a_barrel_hurts_everyone_around_and_burns() -> void:
	_duel(&"pyra", Vector2i(6, 5), {Vector2i(5, 4): "barrel"})
	var events: Array[GameEvent] = _use(&"basic", Vector2i(5, 4))
	assert_eq(Fixture.types(events), [&"AbilityCast", &"BarrelExploded", &"DamageDealt", &"FireLit"] as Array[StringName])
	assert_eq([enemy.hp, me.hp], [enemy.max_hp - 40, me.max_hp])
	assert_true(state.board.fire.has(Vector2i(5, 4)))
	assert_true(state.board.is_walkable(Vector2i(5, 4)))


func test_a_barrel_blocks_movement_but_not_sight() -> void:
	_duel(&"pyra", Vector2i(6, 4), {Vector2i(4, 4): "barrel"})
	assert_false(engine.legal_moves(state, 0).has(Vector2i(4, 4)))
	assert_true(enemy.pos in engine.legal_targets(state, 0, &"basic"))
	state.board.props[Vector2i(4, 4)]["kind"] = "pillar"
	assert_false(enemy.pos in engine.legal_targets(state, 0, &"basic"))


func test_barrels_chain_and_can_hurt_who_started_it() -> void:
	_duel(&"pyra", Vector2i(7, 7), {Vector2i(5, 4): "barrel", Vector2i(4, 3): "barrel", Vector2i(3, 3): "barrel"})
	_use(&"basic", Vector2i(5, 4))
	assert_eq(state.board.props.size(), 0)
	assert_eq(me.hp, me.max_hp - 40, "only the last one is next to Pyra")
	assert_eq(state.board.fire.size(), 3)


func test_only_one_hero_can_fall() -> void:
	_duel(&"pyra", Vector2i(4, 4), {Vector2i(3, 5): "barrel"})
	me.hp = 10
	enemy.hp = 10
	Scenery.explode(state, engine.rules, 0, Vector2i(3, 5), [])
	assert_eq([me.hp, enemy.hp], [10, 0], "the enemy of the one who did it goes first")


func test_pushed_into_a_barrel() -> void:
	_duel(&"kael", Vector2i(3, 4), {Vector2i(5, 4): "barrel"})
	var events: Array[GameEvent] = _use(&"shield_bash", enemy.pos)
	assert_eq(Fixture.types(events).slice(1), [&"DamageDealt", &"UnitPushed", &"DamageDealt", &"BarrelExploded", &"DamageDealt", &"FireLit"]
		as Array[StringName])
	assert_eq(enemy.hp, enemy.max_hp - 30 - 15 - 40)
	assert_eq(me.hp, me.max_hp, "two tiles away")


func test_a_pillar_falls_away_from_the_attacker() -> void:
	_duel(&"pyra", Vector2i(7, 4), {Vector2i(5, 4): "pillar"})
	var events: Array[GameEvent] = []
	for i: int in 2:
		me.uses[&"basic"] = 0
		events = _use(&"basic", Vector2i(5, 4))
		if i == 0:
			assert_eq(state.board.props[Vector2i(5, 4)]["hp"], 40 - events[1].data["amount"])
			state.board.props[Vector2i(5, 4)]["hp"] = 1
	assert_eq(Fixture.types(events).slice(1), [&"PillarDamaged", &"PillarFell", &"DamageDealt"] as Array[StringName])
	assert_eq(events[2].data["tiles"], [Vector2i(6, 4), Vector2i(7, 4)] as Array[Vector2i])
	assert_eq(enemy.hp, enemy.max_hp - 50)
	assert_true(state.board.is_walkable(Vector2i(5, 4)))


func test_a_pillar_stops_at_an_obstacle() -> void:
	var map: MapDef = Fixture.board_map([".........", ".......#.", "........."])
	var board: BoardState = BoardState.create(map)
	assert_eq(Scenery.fall_tiles(board, Vector2i(5, 1), Vector2i.RIGHT, 2), [Vector2i(6, 1)] as Array[Vector2i])
	assert_eq(Scenery.fall_tiles(board, Vector2i(5, 1), Vector2i.UP, 2), [Vector2i(5, 0)] as Array[Vector2i])


func test_an_explosion_brings_a_pillar_down_on_a_wall() -> void:
	_duel(&"pyra", Vector2i(8, 8), {Vector2i(5, 4): "barrel", Vector2i(6, 4): "pillar"})
	state.board.walls[Vector2i(7, 4)] = {"hp": 30, "owner": 1, "timer": 3}
	_use(&"basic", Vector2i(5, 4))
	assert_eq([state.board.props.size(), state.board.walls.size()], [0, 0])


func test_a_slab_falls_when_the_hero_leaves() -> void:
	_duel(&"pyra", Vector2i(8, 8), {Vector2i(3, 4): "slab"})
	var events: Array[GameEvent] = _walk([Vector2i(3, 4)])
	assert_eq(Fixture.types(events), [&"UnitMoved"] as Array[StringName])
	events = _walk([Vector2i(4, 4), Vector2i(5, 4)])
	assert_eq(Fixture.types(events), [&"UnitMoved", &"SlabFell", &"UnitMoved"] as Array[StringName])
	assert_true(state.board.is_chasm(Vector2i(3, 4)))
	assert_false(state.board.is_walkable(Vector2i(3, 4)))


func test_a_path_never_comes_back_on_a_slab() -> void:
	_duel(&"pyra", Vector2i(8, 8), {Vector2i(3, 4): "slab"})
	var back: Command = Command.move(0, [Vector2i(3, 4), Vector2i(4, 4), Vector2i(3, 4)])
	assert_eq(engine.validate(state, back), "bad_path")
	me.pos = Vector2i(3, 4)
	assert_eq(engine.validate(state, Command.move(0, [Vector2i(4, 4), Vector2i(3, 4)])), "bad_path")


func test_pushed_across_a_slab_then_against_the_hole() -> void:
	_duel(&"kael", Vector2i(3, 4), {Vector2i(4, 4): "slab"})
	_use(&"shield_bash", enemy.pos)
	assert_eq(enemy.pos, Vector2i(5, 4))
	assert_true(state.board.is_chasm(Vector2i(4, 4)))
	Combat.push(state, engine.shards, enemy, me, 3, [])
	enemy.pos = Vector2i(3, 4)
	var hp: int = enemy.hp
	Combat.push(state, engine.shards, me, enemy, 2, [])
	assert_eq([enemy.pos, hp - enemy.hp], [Vector2i(3, 4), 30])
	# Drawn: the lowest number with bad luck.
	state.rng.luck = SigilRng.Luck.LOW
	hp = enemy.hp
	Combat.push(state, engine.shards, me, enemy, 2, [])
	assert_eq(hp - enemy.hp, engine.rules.push_damage_per_tile[0] * 2)


func test_a_dash_from_a_slab_leaves_no_fire_on_it() -> void:
	_duel(&"pyra", Vector2i(8, 8), {A: "slab"})
	_use(&"flame_dash", Vector2i(5, 4))
	assert_true(state.board.is_chasm(A))
	assert_false(state.board.fire.has(A))


func test_a_comet_sets_off_a_barrel() -> void:
	_duel(&"pyra", Vector2i(8, 8), {Vector2i(5, 4): "barrel"})
	state.board.strikes.append({"pos": Vector2i(5, 5), "owner": 1, "amount": 30, "radius": 1})
	var events: Array[GameEvent] = engine.apply(state, Command.end_turn(0))
	assert_has(Fixture.types(events), &"BarrelExploded")


func test_a_beam_never_chooses_a_slab() -> void:
	_duel(&"pyra", Vector2i(8, 8), {Vector2i(6, 1): "slab"})
	assert_does_not_have(engine.shards.landing_tiles(state), Vector2i(6, 1))


func test_saved_copied_and_reset() -> void:
	_duel(&"pyra", Vector2i(8, 8), {Vector2i(5, 4): "pillar", Vector2i(3, 4): "slab"})
	_walk([Vector2i(3, 4)])
	_walk([Vector2i(4, 4)])
	var copy: MatchState = MatchState.from_dict(state.to_dict(), state.board.map)
	assert_eq(copy.state_hash(), state.state_hash())
	copy = state.duplicate_state()
	copy.board.props[Vector2i(5, 4)]["hp"] = 1
	copy.board.holes.clear()
	assert_eq([state.board.props[Vector2i(5, 4)]["hp"], state.board.holes.size()], [40, 1])


func test_every_map_has_its_objects() -> void:
	for map: MapDef in Fixture.data().maps.values():
		assert_gte(map.props.size(), 4, map.id)
		assert_eq(BoardState.create(map).props, map.props)


## Bots play whole matches: nothing gets stuck, and a replay ends in the same state.
func test_whole_matches_on_every_map() -> void:
	for map: MapDef in Fixture.data().maps.values():
		var live: MatchState = engine.new_match(map, [&"pyra", &"kael"], 7)
		var replay: MatchState = engine.new_match(map, [&"pyra", &"kael"], 7)
		var rng: SigilRng = SigilRng.new(3)
		for i: int in 400:
			if live.phase == MatchState.Phase.MATCH_END:
				break
			var cmd: Command = _random_command(live, rng)
			assert_eq(engine.validate(live, cmd), GameEngine.OK)
			engine.apply(live, cmd)
			engine.apply(replay, cmd)
		assert_eq(live.state_hash(), replay.state_hash(), map.id)


func _random_command(live: MatchState, rng: SigilRng) -> Command:
	var player: int = live.active_player
	if live.phase == MatchState.Phase.SPAWN_PICK:
		return Command.pick_spawn(player, engine.legal_spawns(live, player)[0])
	if live.phase == MatchState.Phase.BOON_PICK:
		return Command.pick_boon(player, live.offers[player][0])
	var options: Array[Command] = []
	for ability: AbilityDef in engine.class_of(live.units[player]).abilities:
		for target: Vector2i in engine.legal_targets(live, player, ability.id):
			options.append(Command.ability(player, ability.id, target))
	for path: Array in engine.legal_moves(live, player).values():
		var typed: Array[Vector2i] = []
		typed.assign(path)
		options.append(Command.move(player, typed))
	options.append(Command.end_turn(player))
	return options[rng.roll(options.size())]
