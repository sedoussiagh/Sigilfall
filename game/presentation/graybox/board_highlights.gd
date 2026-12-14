class_name BoardHighlights
extends RefCounted
## What the board draws on top of the tiles while the player chooses.

var reachable: Dictionary[Vector2i, Array] = {}
## Where the enemy under the mouse can walk.
var enemy_moves: Array[Vector2i] = []
var in_range: Array[Vector2i] = []
## In range of the aimed spell but out of its sight (like the dark tiles of Dofus).
var blocked: Array[Vector2i] = []
var targets: Array[Vector2i] = []
var path: Array[Vector2i] = []
var area: Array[Vector2i] = []
var threat: Array[Vector2i] = []
## Debug: tiles seen, and not seen, from the tile under the mouse.
var seen: Array[Vector2i] = []
var unseen: Array[Vector2i] = []
## Where a unit would end up after a push or a dash. UnitState.NO_POS = none.
var ghost: Vector2i = UnitState.NO_POS
var ghost_player: int
## tile -> text
var labels: Dictionary[Vector2i, String] = {}
