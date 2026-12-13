extends GutTest
## The computer's three levels: docs/08 section 5.

var engine: GameEngine


func before_each() -> void:
	engine = Fixture.engine()


func test_each_level_has_its_bot() -> void:
	var apprentice: GreedyBot = BotLevel.make(BotLevel.APPRENTICE, engine, 1)
	var duelist: GreedyBot = BotLevel.make(BotLevel.DUELIST, engine, 1)
	var master: GreedyBot = BotLevel.make(BotLevel.MASTER, engine, 1)
	assert_false(apprentice is CarefulBot, "the apprentice doesn't foresee the answer")
	assert_true(duelist is CarefulBot)
	assert_true(master is CarefulBot)
	assert_eq([apprentice.noise, duelist.noise, master.noise], [30, 10, 0])
	assert_eq([apprentice.mistakes, duelist.mistakes, master.mistakes], [15, 5, 0])
	assert_eq(BotLevel.from_name("master"), BotLevel.MASTER)


func test_a_mistake_never_misses_a_kill() -> void:
	for level: int in [BotLevel.APPRENTICE, BotLevel.DUELIST]:
		var bot: GreedyBot = BotLevel.make(level, engine, 1)
		bot.mistakes = 100
		bot.noise = 0
		var state: MatchState = Fixture.duel([&"kael", &"pyra"], Vector2i(1, 4), Vector2i(6, 4))
		state.units[1].hp = 50
		for i: int in 20:
			if state.active_player != 0:
				break
			var cmd: Command = bot.choose(state)
			assert_eq(engine.validate(state, cmd), GameEngine.OK)
			engine.apply(state, cmd)
		assert_eq(state.score, [1, 0] as Array[int], BotLevel.NAMES[level])


func test_the_apprentice_keeps_its_ultimate_for_a_real_hit() -> void:
	var cast: Command = Command.ability(0, &"earthbreaker", Vector2i(2, 4))
	for hp: int in [10, 70]:
		var state: MatchState = Fixture.duel([&"kael", &"pyra"], Vector2i(1, 4), Vector2i(2, 4))
		state.ap = 10
		state.units[0].cooldowns[&"earthbreaker"] = 0
		state.units[1].hp = hp
		assert_eq(engine.validate(state, cast), GameEngine.OK)
		var wasted: bool = hp == 10
		assert_eq(BotLevel.make(BotLevel.APPRENTICE, engine, 1)._after(state, cast, 0) == null, wasted, "hp %d" % hp)
		assert_not_null(BotLevel.make(BotLevel.MASTER, engine, 1)._after(state, cast, 0))


func test_apprentice_and_master_play_a_whole_match() -> void:
	var state: MatchState = engine.new_match(engine.data.maps.values()[0], [&"kael", &"pyra"] as Array[StringName], 3)
	var bots: Array[GreedyBot] = [BotLevel.make(BotLevel.APPRENTICE, engine, 7), BotLevel.make(BotLevel.MASTER, engine, 8)]
	for i: int in 1500:
		if state.phase == MatchState.Phase.MATCH_END:
			break
		if state.phase == MatchState.Phase.SPAWN_PICK:
			state.active_player = 0 if engine.can_pick_spawn(state, 0) else 1
		var cmd: Command = bots[state.active_player].choose(state)
		assert_eq(engine.validate(state, cmd), GameEngine.OK)
		if engine.validate(state, cmd) != GameEngine.OK:
			return
		engine.apply(state, cmd)
	assert_eq(state.phase, MatchState.Phase.MATCH_END)
