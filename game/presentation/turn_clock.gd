class_name TurnClock
extends RefCounted
## Seconds per turn, then the player's reserve for the round (docs/01). Not part of the rules engine.

var turn_seconds: float
var reserve_seconds: float
var turn_left: float
## Seconds to choose a bonus between two rounds. The reserve doesn't count then.
var boon_seconds: float
var is_choosing: bool = false
var reserves: Array[float] = [0.0, 0.0]


func _init(data: GameData) -> void:
	turn_seconds = data.rules.turn_seconds
	reserve_seconds = data.rules.reserve_seconds_per_round
	boon_seconds = data.boon_seconds
	start_round()


func start_round() -> void:
	reserves = [reserve_seconds, reserve_seconds]
	start_turn()


func start_choice() -> void:
	turn_left = boon_seconds
	is_choosing = true


func start_turn() -> void:
	is_choosing = false
	turn_left = turn_seconds


## True when the player is out of time.
func advance(player: int, delta: float) -> bool:
	var from_turn: float = minf(turn_left, delta)
	turn_left -= from_turn
	if is_choosing:
		return turn_left <= 0.0
	reserves[player] = maxf(0.0, reserves[player] - (delta - from_turn))
	return turn_left <= 0.0 and reserves[player] <= 0.0
