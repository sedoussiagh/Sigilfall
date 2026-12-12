class_name MatchController
extends Node
## Owns the engine and the state of one local match. The UI sends commands here.

signal events_applied(events: Array[GameEvent])
signal move_undone

var engine: GameEngine
var state: MatchState
var replay: Replay
## States taken before each move of this turn, while nothing else has happened.
var _undo: Array[MatchState] = []


func start(data: GameData, map_id: StringName, class_ids: Array[StringName], match_seed: int) -> void:
	watch(data, Replay.create(map_id, data.rules.rules_version, match_seed, class_ids))


## Starts the match described by a replay, without playing its commands.
func watch(data: GameData, source: Replay) -> void:
	engine = GameEngine.new(data)
	replay = Replay.create(source.map_id, source.rules_version, source.match_seed, source.class_ids.duplicate())
	state = replay.start(engine)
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
