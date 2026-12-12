class_name EventText
extends RefCounted
## Turns events into lines for the log.


## Chosen names of the two players. Empty = "Player 1".
static var names: Array[String] = ["", ""]


static func translate(key: String) -> String:
	return TranslationServer.translate(key)


static func player_name(player: int) -> String:
	return names[player] if names[player] != "" else translate("UI_PLAYER") % (player + 1)


static func ability_name(class_id: StringName, ability_id: StringName) -> String:
	return translate("ABILITY_%s_%s" % [class_id, ability_id])


static func status(id: String, amount: int) -> String:
	return translate("STATUS_%s" % id) % amount


## Empty for events that don't need a line.
static func describe(event: GameEvent, state: MatchState) -> String:
	var data: Dictionary = event.data
	var who: String = player_name(data["player"]) if data.has("player") else ""
	match event.type:
		&"TurnStarted":
			return "— %s · %s" % [translate("UI_TURN") % data["round_turn"], who]
		&"AbilityCast":
			return "%s : %s" % [who, ability_name(state.units[data["player"]].class_id, data["ability"])]
		&"DamageDealt":
			var text: String = translate("LOG_DAMAGE") % [who, data["amount"]]
			if data["source"] in [&"fire", &"strike"]:
				text += translate("LOG_FIRE" if data["source"] == &"fire" else "LOG_COMET")
			return text + (translate("LOG_ABSORBED") % data["absorbed"] if data["absorbed"] > 0 else "")
		&"SigilBurned":
			return translate("LOG_BURN") % [who, data["amount"]]
		&"Healed":
			return translate("LOG_HEAL") % [who, data["amount"]]
		&"ShieldGained":
			return translate("LOG_SHIELD") % [who, data["shield"]]
		&"StatusApplied":
			return "%s : %s" % [who, status(data["status"], data["amount"])]
		&"StrikeMarked":
			return translate("LOG_STRIKE") % who
		&"ShardBeam":
			return translate("LOG_BEAM") % translate("SHARD_%s" % data["type"])
		&"ShardSpawned":
			return translate("LOG_LANDED") % translate("SHARD_%s" % data["type"])
		&"ShardCollected":
			return translate("LOG_COLLECTED") % [who, translate("SHARD_%s" % data["type"])]
		&"UnitEliminated":
			return translate("LOG_ELIMINATED") % who
		&"RoundEnded":
			return translate("UI_ROUND_WON") % player_name(data["winner"])
	return ""
