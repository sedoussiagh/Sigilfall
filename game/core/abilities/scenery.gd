class_name Scenery
extends RefCounted
## Barrels, cracked pillars and cracked slabs. Docs/15 section 15.
## `player` is always the one whose command started it: the fires belong to them, and their enemy is hit first.


## A barrel explodes; a pillar or a Frozen Wall loses HP. `from`: where the blow comes from.
static func strike(state: MatchState, rules: RulesDef, player: int, tile: Vector2i, amount: int, from: Vector2i,
		events: Array[GameEvent]) -> void:
	if state.board.walls.has(tile):
		hit_wall(state, tile, amount, events)
	elif state.board.is_barrel(tile):
		explode(state, rules, player, tile, events)
	elif state.board.is_pillar(tile):
		var pillar: Dictionary = state.board.props[tile]
		pillar["hp"] = maxi(0, pillar["hp"] - amount)
		events.append(GameEvent.new(&"PillarDamaged", {"tile": tile, "amount": amount, "hp": pillar["hp"]}))
		if pillar["hp"] == 0:
			var direction: Vector2i = Combat.push_direction(from, tile)
			if direction == Vector2i.ZERO:
				direction = Combat.push_direction(state.units[player].pos, tile)
			_fall(state, rules, player, tile, direction, events)


static func hit_wall(state: MatchState, tile: Vector2i, amount: int, events: Array[GameEvent]) -> void:
	var wall: Dictionary = state.board.walls[tile]
	wall["hp"] = maxi(0, wall["hp"] - amount)
	events.append(GameEvent.new(&"WallDamaged", {"tile": tile, "amount": amount, "hp": wall["hp"]}))
	if wall["hp"] == 0:
		state.board.walls.erase(tile)
		events.append(GameEvent.new(&"WallMelted", {"tile": tile}))


## Units first, then the fire, then the other objects around: they may go on.
static func explode(state: MatchState, rules: RulesDef, player: int, tile: Vector2i, events: Array[GameEvent]) -> void:
	state.board.props.erase(tile)
	events.append(GameEvent.new(&"BarrelExploded", {"player": player, "tile": tile}))
	var around: Array[Vector2i] = state.board.strike_tiles(tile, rules.barrel_radius)
	_hurt(state, player, around, rules.barrel_damage, &"explosion", events)
	Combat.ignite(state, rules, player, [tile], events)
	for other: Vector2i in around.slice(1):
		if state.has_dead_unit():
			return
		strike(state, rules, player, other, rules.barrel_damage, tile, events)


## Tile by tile, until an obstacle that nothing breaks.
static func _fall(state: MatchState, rules: RulesDef, player: int, tile: Vector2i, direction: Vector2i,
		events: Array[GameEvent]) -> void:
	state.board.props.erase(tile)
	var tiles: Array[Vector2i] = fall_tiles(state.board, tile, direction, rules.pillar_length)
	events.append(GameEvent.new(&"PillarFell", {"player": player, "tile": tile, "direction": direction, "tiles": tiles}))
	_hurt(state, player, tiles, rules.pillar_damage, &"pillar", events)
	for other: Vector2i in tiles:
		if state.has_dead_unit():
			return
		strike(state, rules, player, other, rules.pillar_damage, tile, events)


static func fall_tiles(board: BoardState, tile: Vector2i, direction: Vector2i, length: int) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for i: int in range(1, length + 1):
		var next: Vector2i = tile + direction * i
		if not board.map.contains(next) or board.map.at(next) == MapDef.WALL:
			break
		tiles.append(next)
	return tiles


## A unit has just left this tile. Call it after the event that moves the unit.
static func leave(state: MatchState, tile: Vector2i, events: Array[GameEvent]) -> void:
	if not state.board.is_slab(tile):
		return
	state.board.props.erase(tile)
	state.board.holes[tile] = true
	state.board.fire.erase(tile)
	events.append(GameEvent.new(&"SlabFell", {"tile": tile}))


## The enemy of `player` first. Not an attack: no stack, no Power, never critical.
static func _hurt(state: MatchState, player: int, tiles: Array[Vector2i], amount: int, source: StringName,
		events: Array[GameEvent]) -> void:
	for unit: UnitState in [state.units[1 - player], state.units[player]]:
		if unit.pos in tiles and not state.has_dead_unit():
			Combat.deal(state, state.units[player], unit, amount, source, events, false)
