class_name Replay
extends RefCounted
## Everything needed to play a match again: docs/07 section 7.

var map_id: StringName
var rules_version: String
var match_seed: int
var class_ids: Array[StringName] = []
var commands: Array[Command] = []


static func create(map: StringName, version: String, with_seed: int, classes: Array[StringName]) -> Replay:
	var replay: Replay = Replay.new()
	replay.map_id = map
	replay.rules_version = version
	replay.match_seed = with_seed
	replay.class_ids = classes
	return replay


func start(engine: GameEngine) -> MatchState:
	return engine.new_match(engine.data.maps[map_id], class_ids, match_seed)


## Plays every command and returns the final state.
func run(engine: GameEngine) -> MatchState:
	var state: MatchState = start(engine)
	for cmd: Command in commands:
		engine.apply(state, cmd)
	return state


func to_dict() -> Dictionary:
	return {
		"map": String(map_id), "rules_version": rules_version, "seed": match_seed,
		"classes": class_ids.map(func(id: StringName) -> String: return String(id)),
		"commands": commands.map(func(cmd: Command) -> Dictionary: return cmd.to_dict()),
	}


static func from_dict(source: Dictionary) -> Replay:
	var replay: Replay = Replay.new()
	replay.map_id = StringName(source["map"])
	replay.rules_version = source["rules_version"]
	replay.match_seed = int(source["seed"])
	for id: String in source["classes"]:
		replay.class_ids.append(StringName(id))
	for cmd: Dictionary in source["commands"]:
		replay.commands.append(Command.from_dict(cmd))
	return replay
