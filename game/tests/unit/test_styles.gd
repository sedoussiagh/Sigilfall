extends GutTest
## Docs/15 sections 8 and 9: the spells of the second styles. Player 0 plays them, and is active.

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


func _end_turn() -> Array[GameEvent]:
	return engine.apply(state, Command.end_turn(state.active_player))


func _walk(path: Array[Vector2i]) -> Array[GameEvent]:
	var cmd: Command = Command.move(state.active_player, path)
	assert_eq(engine.validate(state, cmd), GameEngine.OK)
	return engine.apply(state, cmd)


func test_a_style_changes_two_spells_in_their_place() -> void:
	var data: GameData = Fixture.data()
	assert_eq(data.heroes.size(), 24)
	for first: ClassDef in data.classes.values():
		var styles: Array[ClassDef] = data.styles_of(first.id)
		assert_eq(styles.size(), 3)
		for style: ClassDef in styles.slice(1):
			assert_eq([styles[0], style.id, style.hp, style.move], [first, first.id, first.hp, first.move])
			var changed: int = 0
			for i: int in first.abilities.size():
				changed += int(first.abilities[i] != style.abilities[i])
			assert_eq(changed, 2, style.key)
			assert_true(AbilityResolver.supports(style))


func test_the_style_stays_in_copies_files_and_next_rounds() -> void:
	_duel(&"pyra:explosive", Vector2i(6, 4))
	assert_eq(me.class_id, &"pyra")
	assert_eq(state.duplicate_state().units[0].hero, &"pyra:explosive")
	assert_eq(MatchState.from_dict(state.to_dict(), state.board.map).units[0].hero, &"pyra:explosive")
	assert_eq(UnitState.create(0, engine.class_of(me)).hero, &"pyra:explosive")
	assert_eq(engine.why_unusable(state, 0, &"fireball"), "unknown_ability")


func test_detonation_hits_and_pushes() -> void:
	_duel(&"pyra:explosive", Vector2i(5, 4))
	_use(&"detonation", enemy.pos)
	assert_eq([enemy.hp, enemy.pos], [240, Vector2i(6, 4)])
	assert_true(state.board.fire.is_empty())
	_duel(&"pyra:explosive", Vector2i(8, 4))
	_use(&"detonation", enemy.pos)
	assert_eq(enemy.hp, 300 - 60 - 15, "against the edge")


func test_blast_jump_flies_over_everything_then_hits_around() -> void:
	_duel(&"pyra:explosive", Vector2i(5, 4), Fixture.board_map([
		".........", ".........", ".........", "....#....", "....~....", "....#....", ".........", ".........", "........."]))
	_use(&"blast_jump", Vector2i(6, 4))
	assert_eq([me.pos, enemy.hp, me.hp], [Vector2i(6, 4), 280, 300])
	me.cooldowns[&"blast_jump"] = 0
	me.root = 1
	assert_eq(engine.why_unusable(state, 0, &"blast_jump"), "rooted")


func test_blast_jump_sets_off_a_barrel() -> void:
	_duel(&"pyra:explosive", Vector2i(8, 8))
	state.board.props[Vector2i(6, 5)] = {"kind": MapDef.BARREL, "hp": 0}
	_use(&"blast_jump", Vector2i(5, 4))
	assert_eq(me.hp, 260)


func test_nova_then_ice_lance() -> void:
	_duel(&"warden:frost", Vector2i(4, 5))
	_use(&"nova", enemy.pos)
	assert_eq([enemy.hp, enemy.chill], [277, 2])
	_use(&"ice_lance", enemy.pos)
	assert_eq(enemy.hp, 277 - 40, "2 Chill: +10")
	assert_eq(enemy.chill, 2, "the lance doesn't use them")
	_duel(&"warden:frost", Vector2i(4, 5))
	enemy.chill = 1
	_use(&"ice_lance", enemy.pos)
	assert_eq(enemy.hp, 270)


func test_a_trap_stops_the_walk_and_takes_steps() -> void:
	_duel(&"shade:illusionist", Vector2i(8, 4))
	_use(&"trap", Vector2i(6, 4))
	_end_turn()
	enemy.move = 5
	state.move_left = 5
	var cmd: Command = Command.move(1, [Vector2i(7, 4), Vector2i(6, 4), Vector2i(5, 4)])
	assert_false(&"TrapSprung" in Fixture.types(engine.preview(state, cmd)), "the preview tells nothing")
	var types: Array[StringName] = Fixture.types(engine.apply(state, cmd))
	assert_true(&"TrapSprung" in types)
	assert_eq([enemy.pos, enemy.hp, state.move_left], [Vector2i(6, 4), 240, 1])
	assert_true(state.board.traps.is_empty())


func test_a_trap_spares_its_owner_and_slows_whoever_is_pushed_on_it() -> void:
	_duel(&"shade:illusionist", Vector2i(8, 8))
	_use(&"trap", Vector2i(4, 4))
	_walk([Vector2i(4, 4), Vector2i(5, 4)])
	assert_eq([me.hp, me.pos, state.board.traps.size()], [300, Vector2i(5, 4), 1])
	me.pos = Vector2i(2, 4)
	enemy.pos = Vector2i(3, 4)
	var events: Array[GameEvent] = []
	Combat.push(state, engine.shards, me, enemy, 1, events)
	assert_eq([enemy.hp, enemy.slow], [240, 2])


func test_two_traps_at_most() -> void:
	_duel(&"shade:illusionist", Vector2i(8, 8))
	for tile: Vector2i in [Vector2i(4, 4), Vector2i(5, 4), Vector2i(3, 5)]:
		me.cooldowns[&"trap"] = 0
		_use(&"trap", tile)
	assert_eq(state.board.traps.map(func(trap: Dictionary) -> Vector2i: return trap["pos"]), [Vector2i(5, 4), Vector2i(3, 5)])
	assert_eq(MatchState.from_dict(state.to_dict(), state.board.map).state_hash(), state.state_hash())


func test_the_shadow_bursts_even_under_the_enemy() -> void:
	_duel(&"shade:illusionist", Vector2i(8, 8))
	assert_eq(engine.legal_targets(state, 0, &"shadow_burst"), [] as Array[Vector2i])
	_use(&"shadow_step", Vector2i(5, 5))
	enemy.pos = A
	_use(&"shadow_burst", A)
	assert_eq(enemy.hp, 232)
	assert_false(me.has_shadow())


func test_war_cry() -> void:
	_duel(&"kael:breaker", Vector2i(4, 4))
	_use(&"war_cry", A)
	assert_eq([me.power, state.move_left], [30, 4])
	_use(&"basic", enemy.pos)
	assert_eq([enemy.hp, me.power], [240, 0])


func test_shockwave_only_pushes_who_it_hits() -> void:
	_duel(&"kael:breaker", Vector2i(6, 4))
	_use(&"shockwave", Vector2i(4, 4))
	assert_eq([enemy.hp, enemy.pos], [255, Vector2i(7, 4)])
	_duel(&"kael:breaker", Vector2i(6, 5))
	_use(&"shockwave", Vector2i(4, 4))
	assert_eq([enemy.hp, enemy.pos], [300, Vector2i(6, 5)])


func test_bonuses_for_a_spell_of_another_style_are_offered_too() -> void:
	_duel(&"warden:frost", Vector2i(6, 4))
	var seen: bool = false
	for i: int in 200:
		seen = seen or &"thick_ice" in engine.boons.draw(state, 0)
	assert_true(seen)


## Docs/15 section 13: the style is picked with the spawn, hidden until both are ready.
func _pick_both(styles: Array[StringName]) -> Array[GameEvent]:
	var events: Array[GameEvent] = []
	for i: int in 2:
		var player: int = state.active_player
		var cmd: Command = Command.pick_spawn(player, engine.legal_spawns(state, player)[0], styles[player])
		assert_eq(engine.validate(state, cmd), GameEngine.OK)
		events.append_array(engine.apply(state, cmd))
	return events


func test_the_style_is_picked_with_the_spawn_and_shown_when_both_are_ready() -> void:
	state = engine.new_match(Fixture.data().maps[&"graybox_01"], [&"pyra", &"ren"] as Array[StringName], 7)
	assert_eq(engine.legal_styles(state, 0), [&"pyra", &"pyra:explosive", &"pyra:ash"] as Array[StringName])
	var first: int = state.active_player
	engine.apply(state, Command.pick_spawn(first, engine.legal_spawns(state, first)[0], [&"pyra:ash", &"ren:iaido"][first]))
	assert_eq([state.units[0].hero, state.units[1].hero], [&"pyra", &"ren"], "hidden until both are ready")
	var other: int = state.active_player
	var events: Array[GameEvent] = engine.apply(state, Command.pick_spawn(other, engine.legal_spawns(state, other)[0], [&"pyra:ash", &"ren:iaido"][other]))
	assert_eq([state.units[0].hero, state.units[1].hero], [&"pyra:ash", &"ren:iaido"])
	assert_true(events.any(func(event: GameEvent) -> bool: return event.type == &"StyleShown" and event.data["style"] == &"ash"))
	assert_eq(state.units[0].cooldowns.has(&"ember_rain"), true)
	assert_eq(state.units[0].cooldowns.has(&"comet"), false)


func test_another_hero_style_or_no_style_at_all() -> void:
	state = engine.new_match(Fixture.data().maps[&"graybox_01"], [&"pyra:explosive", &"ren"] as Array[StringName], 7)
	var player: int = state.active_player
	assert_eq(engine.validate(state, Command.pick_spawn(player, engine.legal_spawns(state, player)[0], &"kael:breaker")), "bad_style")
	_pick_both([&"", &""])
	assert_eq([state.units[0].hero, state.units[1].hero], [&"pyra:explosive", &"ren"], "kept")


func test_the_style_travels_with_the_command_and_the_state() -> void:
	var cmd: Command = Command.from_dict(Command.pick_spawn(1, Vector2i(2, 3), &"ren:iaido").to_dict())
	assert_eq([cmd.style, cmd.target], [&"ren:iaido", Vector2i(2, 3)])
	state = engine.new_match(Fixture.data().maps[&"graybox_01"], [&"pyra", &"ren"] as Array[StringName], 7)
	state.style_picks[1] = &"ren:iaido"
	assert_eq(MatchState.from_dict(state.to_dict(), state.board.map).style_picks[1], &"ren:iaido")
	assert_eq(state.duplicate_state().style_picks[1], &"ren:iaido")


func test_the_computer_tries_another_style_after_a_lost_round() -> void:
	state = engine.new_match(Fixture.data().maps[&"graybox_01"], [&"pyra", &"ren"] as Array[StringName], 7)
	var bot: GreedyBot = GreedyBot.new(engine, 3)
	bot.changes_style = true
	state.round_index = 2
	state.first_player = 0
	state.active_player = 1
	var cmd: Command = bot.choose(state)
	assert_true(cmd.style in [&"ren:whirlwind", &"ren:iaido"])
	state.active_player = 0
	assert_eq(bot.choose(state).style, &"", "the winner keeps its style")
