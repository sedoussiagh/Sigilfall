class_name TurnClock
extends RefCounted
## Seconds per turn, then the player's reserve for the round (docs/01). Not part of the rules engine.

var turn_seconds: float
var reserve_seconds: float
var turn_left: float
var reserves: Array[float] = [0.0, 0.0]


func _init(rules: RulesDef) -> void:
	turn_seconds = rules.turn_seconds
	reserve_seconds = rules.reserve_seconds_per_round
	start_round()


func start_round() -> void:
	reserves = [reserve_seconds, reserve_seconds]
	start_turn()


func start_turn() -> void:
	turn_left = turn_seconds


## True when the player is out of time.
func advance(player: int, delta: float) -> bool:
	var from_turn: float = minf(turn_left, delta)
	turn_left -= from_turn
	reserves[player] = maxf(0.0, reserves[player] - (delta - from_turn))
	return turn_left <= 0.0 and reserves[player] <= 0.0
