class_name Lessons
extends RefCounted
## The tutorial: short duels with one goal at a time (docs/10 section 6), read from data/lessons.json.
## Texts: LESSON_<id> for the title, LESSON_<id>_<n> for the goal n.

const PATH: String = "res://data/lessons.json"
const MAP: StringName = &"graybox_01"

static var _all: Array = []


static func all() -> Array:
	if _all.is_empty():
		var errors: Array[String] = []
		_all = JsonReader.read(PATH, errors)["lessons"]
	return _all


## A match against the dummy (or the Apprentice), without the clock.
static func options(index: int, player_name: String) -> MatchOptions:
	var lesson: Dictionary = all()[index]
	var result: MatchOptions = MatchOptions.new()
	result.lesson = index
	result.opponent = MatchOptions.Opponent.COMPUTER
	result.local_player = 0
	result.class_ids = [StringName(lesson["hero"]), StringName(lesson["enemy"])]
	result.bot_level = BotLevel.from_name(lesson["bot"]) if lesson.has("bot") else BotLevel.DUMMY
	result.names = [player_name, TranslationServer.translate("LESSON_ENEMY")]
	result.map_id = MAP
	result.use_timer = false
	result.save_replay = false
	return result


## Done once this event happened. `event` is a GameEvent name or a goal of the screen ("look").
static func reaches(goal: String, event: StringName, data: Dictionary, me: int) -> bool:
	var parts: PackedStringArray = goal.split(":")
	match parts[0]:
		"ready":
			return event == &"UnitSpawned" and data["player"] == me
		"move":
			return event == &"UnitMoved" and data["player"] == me and not data["dash"]
		"end_turn":
			return event == &"TurnEnded" and data["player"] == me
		"cast":
			return event == &"AbilityCast" and data["player"] == me and data["ability"] == StringName(parts[1])
		"hit":
			return event == &"DamageDealt" and data["player"] != me
		"push":
			return event == &"UnitPushed" and data["player"] != me
		"shard":
			return event == &"ShardCollected" and data["player"] == me
		"look":
			return event == &"look"
	return false
