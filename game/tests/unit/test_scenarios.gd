extends GutTest
## Saving and loading a situation, and every file of tests/scenarios/.

var engine: GameEngine


func before_each() -> void:
	engine = Fixture.engine()


## A match stopped after `count` random commands.
func _play(match_seed: int, count: int) -> Scenario:
	var state: MatchState = engine.new_match(Fixture.data().maps[&"graybox_01"], [&"pyra", &"kael"], match_seed)
	var start: MatchState = state.duplicate_state()
	var bot: RandomBot = RandomBot.new(engine, match_seed + 1)
	var commands: Array[Command] = []
	while commands.size() < count and state.phase != MatchState.Phase.MATCH_END:
		commands.append(bot.choose(state))
		engine.apply(state, commands.back())
	return Scenario.create(start, commands, state, engine.rules.rules_version)


func _through_text(scenario: Scenario) -> Scenario:
	var errors: Array[String] = []
	var copy: Scenario = Scenario.parse(JSON.stringify(scenario.to_dict()), "test", Fixture.data(), errors)
	assert_eq(errors, [] as Array[String])
	return copy


func test_saved_files_still_give_the_same_result() -> void:
	var count: int = 0
	for path: String in ScenarioFolder.list():
		if not path.begins_with(ScenarioFolder.TESTS):
			continue
		count += 1
		var errors: Array[String] = []
		var scenario: Scenario = ScenarioFolder.read(path, Fixture.data(), errors)
		assert_eq(errors, [] as Array[String])
		# Read as a state: files saved before a field existed still count.
		assert_eq(scenario.run(engine).to_dict(), scenario.expected_state().to_dict(), path)
	assert_gt(count, 0)


func test_any_state_survives_a_file() -> void:
	for match_seed: int in 40:
		var scenario: Scenario = _play(match_seed, 5 + match_seed * 4)
		var copy: Scenario = _through_text(scenario)
		var original: MatchState = scenario.run(engine)
		assert_eq(copy.expected_state().state_hash(), original.state_hash())
		assert_eq(copy.run(engine).state_hash(), original.state_hash())


func test_walls_smoke_fire_and_comets_survive_a_file() -> void:
	var state: MatchState = _play(1, 10).expected_state()
	state.board.walls[Vector2i(3, 3)] = {"hp": 30, "owner": 1, "timer": 2}
	state.board.smoke[Vector2i(4, 4)] = {"owner": 0, "timer": 1}
	state.board.fire[Vector2i(5, 4)] = {"owner": 1, "timer": 2}
	state.board.strikes.append({"pos": Vector2i(6, 2), "owner": 0, "amount": 6, "radius": 1})
	var copy: Scenario = _through_text(Scenario.create(state, [], state, "x"))
	assert_eq(copy.expected_state().state_hash(), state.state_hash())


func test_the_match_goes_on_after_loading() -> void:
	var controller: MatchController = MatchController.new()
	autofree(controller)
	controller.start(Fixture.data(), &"graybox_01", [&"pyra", &"kael"], 99)
	var scenario: Scenario = _through_text(_play(3, 30))
	assert_true(controller.load_scenario(scenario))
	assert_eq(controller.state.state_hash(), scenario.expected_state().state_hash())
	assert_true(controller.submit(Command.end_turn(controller.state.active_player)))
	assert_eq(controller.to_scenario().commands.size(), 31)
	assert_eq(controller.to_scenario().run(engine).state_hash(), controller.state.state_hash())


func test_changed_rules_restore_the_saved_situation() -> void:
	var controller: MatchController = MatchController.new()
	autofree(controller)
	controller.start(Fixture.data(), &"graybox_01", [&"pyra", &"kael"], 99)
	var scenario: Scenario = _through_text(_play(3, 30))
	scenario.expected["units"][0]["hp"] = 10
	assert_false(controller.load_scenario(scenario))
	assert_eq(controller.state.units[0].hp, 10)
	assert_eq(controller.to_scenario().commands.size(), 0)


func test_bad_files_give_a_message() -> void:
	for text: String in ["", "[1]", "{}", '{"format": 9, "rules_version": "x", "start": {}, "commands": [], "expected": {}}']:
		var errors: Array[String] = []
		assert_null(Scenario.parse(text, "bad", Fixture.data(), errors))
		assert_gt(errors.size(), 0, text)


func test_save_then_read() -> void:
	var folder: String = "user://test_scenarios"
	var path: String = ScenarioFolder.save(_play(2, 12), folder)
	var errors: Array[String] = []
	assert_not_null(ScenarioFolder.read(path, Fixture.data(), errors))
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(folder)
