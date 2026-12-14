class_name MatchOptions
extends RefCounted
## What the launch screen passes to the match screen.

## How the board is drawn. The last two are the graybox, kept for debugging.
enum View { WORLD, ISOMETRIC, TOP }
## Who plays the other side. NOBODY: this window plays both, for tests and replays only.
enum Opponent { NOBODY, COMPUTER, FRIEND }

## Draws a map at the start of each match.
const RANDOM_MAP: StringName = &"random"

## Keys of GameData.heroes.
var class_ids: Array[StringName] = [&"pyra", &"kael"]
## A map, or RANDOM_MAP.
var map_id: StringName = &"graybox_01"
var names: Array[String] = ["", ""]
var opponent: Opponent = Opponent.NOBODY
## Only against the computer.
var bot_level: int = BotLevel.DUELIST
## The only player this window obeys. -1 = both.
var local_player: int = -1
## Only against a friend.
var link: MatchLink
var use_timer: bool = true
var view: View = View.WORLD
var save_replay: bool = true
## Index in Lessons.all() when the match is a tutorial lesson, else -1.
var lesson: int = -1
## Presents the two heroes before the first turn.
var entrance: bool = false
## Set to watch a match instead of playing.
var replay: Replay


## The map to play on. The seed decides a random one, so two windows agree without asking.
func pick_map(data: GameData, match_seed: int) -> StringName:
	if map_id != RANDOM_MAP:
		return map_id
	var ids: Array[StringName] = data.maps.keys()
	return ids[match_seed % ids.size()]


## True if this window decides for this player.
func controls(player: int) -> bool:
	return replay == null and (local_player == -1 or local_player == player)
