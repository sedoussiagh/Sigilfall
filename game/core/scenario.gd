class_name Scenario
extends RefCounted
## A situation that can be played again: a start, the commands given since, and where they led.
## Saved from the debug panel. A file copied to tests/scenarios/ becomes a regression test.

const FORMAT: int = 1

var start: MatchState
var commands: Array[Command] = []
## to_dict() of the state after the last command.
var expected: Dictionary
var rules_version: String


static func create(from: MatchState, played: Array[Command], now: MatchState, version: String) -> Scenario:
	var scenario: Scenario = Scenario.new()
	scenario.start = from.duplicate_state()
	scenario.commands = played.duplicate()
	scenario.expected = now.to_dict()
	scenario.rules_version = version
	return scenario


## Plays the commands again. Stops at the first one that has become illegal.
func run(engine: GameEngine) -> MatchState:
	var state: MatchState = start.duplicate_state()
	for cmd: Command in commands:
		if engine.validate(state, cmd) != GameEngine.OK:
			break
		engine.apply(state, cmd)
	return state


## The situation as it was saved, whatever the rules say now.
func expected_state() -> MatchState:
	return MatchState.from_dict(expected, start.board.map)


func to_dict() -> Dictionary:
	return {
		"format": FORMAT, "rules_version": rules_version, "start": start.to_dict(),
		"commands": commands.map(func(cmd: Command) -> Dictionary: return cmd.to_dict()),
		"expected": expected,
	}


## Null if the file can't be used: see `errors`.
static func parse(text: String, label: String, data: GameData, errors: Array[String]) -> Scenario:
	var content: Variant = JsonReader.parse(text, label, errors)
	if not content is Dictionary:
		if errors.is_empty():
			errors.append("%s: not a scenario" % label)
		return null
	if not JsonReader.require(content, ["format", "rules_version", "start", "commands", "expected"], label, errors):
		return null
	if content["format"] != FORMAT:
		errors.append("%s: format %s, expected %d" % [label, content["format"], FORMAT])
		return null
	var map_id: StringName = StringName(content["start"]["board"]["map"])
	if not data.maps.has(map_id):
		errors.append("%s: unknown map \"%s\"" % [label, map_id])
		return null
	var scenario: Scenario = Scenario.new()
	scenario.rules_version = content["rules_version"]
	scenario.start = MatchState.from_dict(content["start"], data.maps[map_id])
	scenario.expected = content["expected"]
	for cmd: Dictionary in content["commands"]:
		scenario.commands.append(Command.from_dict(cmd))
	return scenario
