extends GutTest

const FUZZ_MATCHES: int = 240
const MAX_COMMANDS: int = 3000

var engine: GameEngine


func before_each() -> void:
	engine = Fixture.engine()


func test_round_end_resets_and_helps_the_loser() -> void:
	var map: MapDef = Fixture.data().maps[&"graybox_01"]
	var state: MatchState = Fixture.duel([&"pyra", &"kael"], Vector2i(2, 6), Vector2i(5, 6), map)
	state.units[1].hp = 10
	state.units[0].sigil_stacks = 2
	engine.apply(state, Command.ability(0, &"basic", Vector2i(5, 6)))
	assert_eq(state.score, [1, 0] as Array[int])
	for player: int in [1, 0]:
		engine.apply(state, Command.pick_boon(player, &"keen_eye" if &"keen_eye" in state.offers[player] else state.offers[player][0]))
	assert_eq(state.phase, MatchState.Phase.SPAWN_PICK)
	assert_eq(state.active_player, 1, "the loser plays second, so picks first")
	assert_eq(state.first_player, 0)
	assert_eq(state.units[1].saved_ap, 2)
	assert_eq(state.units[1].hp, state.units[1].max_hp)
	assert_eq(state.units[0].sigil_stacks + state.units[0].saved_ap, 0)
	assert_eq(state.round_index, 2)


func test_the_next_turn_says_how_many_points_were_kept() -> void:
	var state: MatchState = Fixture.duel([&"pyra", &"kael"], Vector2i(2, 6), Vector2i(5, 6), Fixture.data().maps[&"graybox_01"])
	engine.apply(state, Command.end_turn(0))
	var events: Array[GameEvent] = engine.apply(state, Command.end_turn(1))
	var ready: GameEvent = events.filter(func(event: GameEvent) -> bool: return event.type == &"TurnReady")[0]
	assert_eq(ready.data["saved"], 2)
	assert_eq(ready.data["ap"], engine.rules.ap_per_turn + 2)


func test_match_ends_at_two_eliminations() -> void:
	var state: MatchState = Fixture.duel([&"pyra", &"kael"], Vector2i(2, 4), Vector2i(5, 4))
	state.score = [1, 1]
	state.units[1].hp = 10
	var types: Array[StringName] = Fixture.types(engine.apply(state, Command.ability(0, &"basic", Vector2i(5, 4))))
	assert_eq(types.back(), &"MatchEnded")
	assert_eq(state.winner, 0)
	assert_eq(engine.validate(state, Command.end_turn(0)), "wrong_phase")


func test_passing_players_always_finish() -> void:
	var state: MatchState = engine.new_match(Fixture.data().maps[&"graybox_01"], [&"pyra", &"kael"], 7)
	var commands: int = 0
	while state.phase != MatchState.Phase.MATCH_END and commands < MAX_COMMANDS:
		var player: int = state.active_player
		if state.phase == MatchState.Phase.SPAWN_PICK:
			engine.apply(state, Command.pick_spawn(player, engine.legal_spawns(state, player)[0]))
		elif state.phase == MatchState.Phase.BOON_PICK:
			engine.apply(state, Command.pick_boon(player, state.offers[player][0]))
		else:
			engine.apply(state, Command.end_turn(player))
		commands += 1
	assert_eq(state.phase, MatchState.Phase.MATCH_END)


func test_random_matches_finish_and_replay_the_same() -> void:
	var ids: Array = engine.data.heroes.keys()
	var refused: int = 0
	var unfinished: int = 0
	var different: int = 0
	for i: int in FUZZ_MATCHES:
		# Every pair of classes, in both orders.
		var classes: Array[StringName] = [ids[i % ids.size()], ids[i / ids.size() % ids.size()]]
		var replay: Replay = Replay.create(engine.data.maps.keys()[i % engine.data.maps.size()], engine.rules.rules_version, i, classes)
		var state: MatchState = replay.start(engine)
		var bot: RandomBot = RandomBot.new(engine, i + 1000)
		while state.phase != MatchState.Phase.MATCH_END and replay.commands.size() < MAX_COMMANDS:
			var cmd: Command = bot.choose(state)
			if engine.validate(state, cmd) != GameEngine.OK:
				refused += 1
				break
			replay.commands.append(cmd)
			engine.apply(state, cmd)
		if state.phase != MatchState.Phase.MATCH_END:
			unfinished += 1
		var copy: Replay = Replay.from_dict(JSON.parse_string(JSON.stringify(replay.to_dict())))
		if copy.run(engine).state_hash() != state.state_hash():
			different += 1
	assert_eq([refused, unfinished, different], [0, 0, 0])
