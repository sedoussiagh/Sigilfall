class_name MatchStats
extends RefCounted
## What each player did during the match, counted from the events. For the last screen only.

## Damage nobody chose the size of: the board did it.
const SCENERY: Array[StringName] = [&"explosion", &"pillar", &"collision", &"chasm"]
const ROWS: Array[String] = ["taken", "best", "criticals", "shards", "scenery"]

## Per player. "taken": damage received. "best": hardest blow given. "scenery": damage the board did to the enemy.
var players: Array[Dictionary] = [_empty(), _empty()]
## Turns of the whole match, both players together.
var turns: int = 0

var _active: int = 0


static func _empty() -> Dictionary:
	var row: Dictionary = {}
	for key: String in ROWS:
		row[key] = 0
	return row


func read(event: GameEvent) -> void:
	var data: Dictionary = event.data
	match event.type:
		&"TurnStarted":
			_active = data["player"]
			turns += 1
		&"SigilBurned":
			players[data["player"]]["taken"] += data["amount"]
		&"ShardCollected":
			players[data["player"]]["shards"] += 1
		&"DamageDealt":
			players[data["player"]]["taken"] += data["amount"]
			if data["player"] == _active:
				return
			var giver: Dictionary = players[_active]
			giver["best"] = maxi(giver["best"], data["amount"])
			if data["critical"]:
				giver["criticals"] += 1
			if data["source"] in SCENERY:
				giver["scenery"] += data["amount"]
