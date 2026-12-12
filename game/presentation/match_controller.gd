class_name MatchController
extends Node
## Owns the engine and the state of one local match. The UI sends commands here.

signal events_applied(events: Array[GameEvent])
signal move_undone

var engine: GameEngine
var state: MatchState
var replay: Replay
## State before the first command of `replay`.
var start_state: MatchState
## States taken before each move of this turn, while nothing else has happened.
var _undo: Array[MatchState] = []


func start(data: GameData, map_id: StringName, class_ids: Array[StringName], match_seed: int) -> void:
	watch(data, Replay.create(map_id, data.rules.rules_version, match_seed, class_ids))


## Starts the match described by a replay, without playing its commands.
func watch(data: GameData, source: Replay) -> void:
	engine = GameEngine.new(data)
	replay = Replay.create(source.map_id, source.rules_version, source.match_seed, source.class_ids.duplicate())
	state = replay.start(engine)
	start_state = state.duplicate_state()
	_undo.clear()


## False if the command is illegal: nothing changes then.
func submit(cmd: Command) -> bool:
	if engine.validate(state, cmd) != GameEngine.OK:
		return false
	if cmd.type == Command.MOVE:
		_undo.append(state.duplicate_state())
	else:
		_undo.clear()
	replay.commands.append(cmd)
	events_applied.emit(engine.apply(state, cmd))
	return true


func can_undo() -> bool:
	return not _undo.is_empty()


func undo_move() -> void:
	if can_undo():
		state = _undo.pop_back()
		replay.commands.pop_back()
		move_undone.emit()


func to_scenario() -> Scenario:
	return Scenario.create(start_state, replay.commands, state, engine.rules.rules_version)


## Goes to the saved situation. False if the commands no longer lead to it: the rules have changed
## since, so the situation is restored as it was saved, without its history.
func load_scenario(scenario: Scenario) -> bool:
	var played: MatchState = scenario.run(engine)
	var expected: MatchState = scenario.expected_state()
	var same: bool = played.state_hash() == expected.state_hash()
	state = expected
	start_state = scenario.start if same else expected.duplicate_state()
	var class_ids: Array[StringName] = [state.units[0].class_id, state.units[1].class_id]
	replay = Replay.create(state.board.map.id, scenario.rules_version, state.match_seed, class_ids)
	if same:
		replay.commands.assign(scenario.commands)
	_undo.clear()
	return same
