class_name Targeting
extends RefCounted
## Which tiles an ability can target. Docs/15 section 4.
##
## What Command.target means: `unit` and `enemy_within`: the enemy's tile. `self`: the caster's tile.
## `tile`: any tile to hit. `line_tile`: the landing tile. `direction`: the tile next to the caster in that direction.


## Ignores cooldowns and action points: GameEngine checks them.
static func legal_targets(state: MatchState, unit: UnitState, ability: AbilityDef) -> Array[Vector2i]:
	var enemy: UnitState = state.enemy_of(unit.player)
	var targets: Array[Vector2i] = []
	match ability.targeting_type():
		"self":
			targets.append(unit.pos)
		"unit":
			if _reaches(state, unit, enemy.pos, ability) and not _hidden_in_grass(state, unit, enemy):
				targets.append(enemy.pos)
		"tile":
			for tile: Vector2i in state.board.map.all_tiles():
				if state.board.is_walkable(tile) and _reaches(state, unit, tile, ability):
					targets.append(tile)
		"enemy_within":
			if _in_range(unit.pos, enemy.pos, ability):
				targets.append(enemy.pos)
		"line_tile":
			for direction: Vector2i in MapDef.DIRECTIONS:
				targets.append_array(_line_landings(state, unit, ability, direction))
		"direction":
			for direction: Vector2i in MapDef.DIRECTIONS:
				if state.board.map.contains(unit.pos + direction):
					targets.append(unit.pos + direction)
		_:
			push_error("Targeting \"%s\" is planned for M1" % ability.targeting_type())
	return targets


## Tiles the ability can hit, whether the enemy is there or not. For display.
static func tiles_in_range(state: MatchState, unit: UnitState, ability: AbilityDef) -> Array[Vector2i]:
	var type: String = ability.targeting_type()
	if type == "direction":
		var lines: Array[Vector2i] = []
		for direction: Vector2i in MapDef.DIRECTIONS:
			lines.append_array(line_tiles(state, unit.pos, direction, ability.targeting["length"]))
		return lines
	if type != "unit" and type != "enemy_within":
		return legal_targets(state, unit, ability)
	var tiles: Array[Vector2i] = []
	for tile: Vector2i in state.board.map.all_tiles():
		if state.board.is_walkable(tile) and _reaches(state, unit, tile, ability):
			tiles.append(tile)
	return tiles


## The tiles in front of `start`, clipped to the map. Obstacles don't stop the line.
static func line_tiles(state: MatchState, start: Vector2i, direction: Vector2i, length: int) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for i: int in range(1, length + 1):
		if state.board.map.contains(start + direction * i):
			tiles.append(start + direction * i)
	return tiles


## The tile and its free neighbors.
static func cross_tiles(state: MatchState, center: Vector2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = [center]
	for direction: Vector2i in MapDef.DIRECTIONS:
		if state.board.is_walkable(center + direction):
			tiles.append(center + direction)
	return tiles


static func _line_landings(state: MatchState, unit: UnitState, ability: AbilityDef, direction: Vector2i) -> Array[Vector2i]:
	var crosses: Array = ability.targeting["crosses"]
	var landings: Array[Vector2i] = []
	for i: int in range(1, ability.max_range() + 1):
		var tile: Vector2i = unit.pos + direction * i
		if state.is_free(tile):
			if i >= ability.min_range():
				landings.append(tile)
		elif not _can_cross(state, tile, crosses):
			break
	return landings


static func _can_cross(state: MatchState, tile: Vector2i, crosses: Array) -> bool:
	if state.board.map.at(tile) == MapDef.CHASM:
		return "chasm" in crosses
	return state.board.is_walkable(tile) and "unit" in crosses


static func _reaches(state: MatchState, unit: UnitState, tile: Vector2i, ability: AbilityDef) -> bool:
	if not _in_range(unit.pos, tile, ability):
		return false
	if ability.targeting.get("line", false) and unit.pos.x != tile.x and unit.pos.y != tile.y:
		return false
	return not ability.targeting.get("los", false) or LineOfSight.is_clear(state.board, unit.pos, tile)


static func _in_range(from: Vector2i, to: Vector2i, ability: AbilityDef) -> bool:
	var gap: int = MapDef.distance(from, to)
	return gap >= ability.min_range() and gap <= ability.max_range()


static func _hidden_in_grass(state: MatchState, unit: UnitState, enemy: UnitState) -> bool:
	return state.board.map.at(enemy.pos) == MapDef.GRASS and MapDef.distance(unit.pos, enemy.pos) > 1
