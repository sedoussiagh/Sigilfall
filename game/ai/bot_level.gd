class_name BotLevel
extends RefCounted
## The computer's three levels, docs/08 section 5. The match screen and the balance tools build their bot here.

enum { APPRENTICE, DUELIST, MASTER }
## The tutorial's target, which never acts. Not offered in the menu.
const DUMMY: int = -1

## Keys of the texts (UI_LEVEL_<name>) and of the balance tools.
const NAMES: Array[String] = ["apprentice", "duelist", "master"]
## Percent of error on each score it compares.
const NOISE: Array[int] = [30, 10, 0]
## Percent of turns where it plays one of its 2nd to 4th best plans.
const MISTAKES: Array[int] = [15, 5, 0]


## Apprentice plans its own turn only. The others also play the enemy's answer to their best plans.
static func make(level: int, engine: GameEngine, bot_seed: int) -> GreedyBot:
	if level == DUMMY:
		return DummyBot.new(engine, bot_seed)
	level = clampi(level, APPRENTICE, MASTER)
	var bot: GreedyBot = GreedyBot.new(engine, bot_seed) if level == APPRENTICE else CarefulBot.new(engine, bot_seed)
	bot.noise = NOISE[level]
	bot.mistakes = MISTAKES[level]
	bot.spare_ultimate = level == APPRENTICE
	return bot


## -1 if not a level.
static func from_name(level_name: String) -> int:
	return NAMES.find(level_name)
