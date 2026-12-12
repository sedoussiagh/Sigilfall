class_name MatchOptions
extends RefCounted
## What the menu passes to the match screen.

## How the board is drawn. The last two are the graybox, kept for debugging.
enum View { WORLD, ISOMETRIC, TOP }

var class_ids: Array[StringName] = [&"pyra", &"kael"]
var use_timer: bool = true
var pass_screen: bool = true
var fast: bool = false
var view: View = View.WORLD
var save_replay: bool = true
## Set to watch a match instead of playing.
var replay: Replay
