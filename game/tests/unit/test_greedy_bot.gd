extends GutTest

var engine: GameEngine


func before_each() -> void:
	engine = Fixture.engine()


## Plays the whole turn of the active player.
func _play_turn(state: MatchState) -> void:
	var bot: GreedyBot = GreedyBot.new(engine, 1)
	var player: int = state.active_player
	var round_index: int = state.round_index
	for i: int in 20:
		var cmd: Command = bot.choose(state)
		assert_eq(engine.validate(state, cmd), GameEngine.OK)
		engine.apply(state, cmd)
		if state.active_player != player or state.round_index != round_index:
			return
	fail_test("The turn never ends")


func test_takes_a_kill() -> void:
	var state: MatchState = Fixture.duel([&"kael", &"pyra"], Vector2i(1, 4), Vector2i(6, 4))
	state.units[1].hp = 50
	_play_turn(state)
	assert_eq(state.score, [1, 0] as Array[int])


func test_combines_spells() -> void:
	var state: MatchState = Fixture.duel([&"pyra", &"kael"], Vector2i(1, 4), Vector2i(5, 4))
	_play_turn(state)
	assert_lt(state.units[1].hp + state.units[1].shield, 300 - 40)


func test_leaves_the_fire() -> void:
	var state: MatchState = Fixture.duel([&"kael", &"pyra"], Vector2i(1, 4), Vector2i(8, 4))
	state.board.fire[Vector2i(1, 4)] = {"owner": 1, "timer": 2}
	state.ap = 0
	_play_turn(state)
	assert_eq(state.units[0].hp, 300)
