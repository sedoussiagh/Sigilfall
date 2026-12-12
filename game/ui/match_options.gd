class_name MatchOptions
extends RefCounted
## What the menu passes to the match screen.

var class_ids: Array[StringName] = [&"pyra", &"kael"]
var use_timer: bool = true
var pass_screen: bool = true
var fast: bool = false
## Board seen from above instead of isometric.
var top_view: bool = false
var save_replay: bool = true
## Set to watch a match instead of playing.
var replay: Replay
