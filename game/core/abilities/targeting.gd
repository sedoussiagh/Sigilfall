class_name Targeting
extends RefCounted
## Which tiles an ability can target. Docs/15 section 4.
##
## What Command.target means: `unit` and `enemy_within`: the enemy's tile. `self`: the caster's tile.
## `unit` and `tile` can also be a Frozen Wall, a barrel or a pillar. `tile`: any tile to hit. `line_tile`: the landing tile. `direction`: the tile next to the caster in that direction.
## `free_tile`: the landing tile. `own_shadow`: its tile. `own_spear`: the tile it is planted on. `own_wall`: the wall. `tile_pair`: one of the two tiles, the other is
## Command.second.


## Ignores cooldowns and action points: GameEngine checks them.
static func legal_targets(state: MatchState, unit: UnitState, ability: AbilityDef) -> Array[Vector2i]:
	var enemy: UnitState = state.enemy_of(unit.player)
	var targets: Array[Vector2i] = []
	if ability.needs_spear and unit.is_spear_planted():
		return targets
	match ability.targeting_type():
		"self":
			targets.append(unit.pos)
		"unit":
			if _reaches(state, unit, enemy.pos, ability) and not _hidden_in_grass(state, unit, enemy):
				targets.append(enemy.pos)
			for tile: Vector2i in state.board.breakables():
				if _reaches(state, unit, tile, ability):
					targets.append(tile)
		"tile":
			for tile: Vector2i in state.board.map.all_tiles():
				if _can_be_hit(state, tile) and _reaches(state, unit, tile, ability):
					targets.append(tile)
		"free_tile":
			for tile: Vector2i in state.board.map.all_tiles():
				if state.is_free(tile) and _in_range(unit, tile, ability):
					targets.append(tile)
		"tile_pair":
			for tile: Vector2i in state.board.map.all_tiles():
				if not second_tiles(state, unit, ability, tile).is_empty():
					targets.append(tile)
		"own_wall":
			for tile: Vector2i in BoardState.sorted(state.board.walls):
				if state.board.walls[tile]["owner"] == unit.player and _in_range(unit, tile, ability):
					targets.append(tile)
		"own_shadow":
			if unit.has_shadow() and (state.is_free(unit.shadow) or ability.targeting.get("occupied", false)):
				targets.append(unit.shadow)
		"own_spear":
			if unit.is_spear_planted() and (not ability.targeting.has("range") or _in_range(unit, unit.spear, ability)) \
					and (not ability.targeting.get("free", false) or state.is_free(unit.spear)):
				targets.append(unit.spear)
		"enemy_within":
			if _in_range(unit, enemy.pos, ability):
				targets.append(enemy.pos)
		"line_tile":
			for direction: Vector2i in MapDef.DIRECTIONS:
				targets.append_array(_line_landings(state, unit, ability, direction))
		"direction":
			for direction: Vector2i in MapDef.DIRECTIONS:
				var first: Vector2i = unit.pos + direction
				if state.is_free(first) if ability.has_op("slide") else state.board.map.contains(first):
					targets.append(unit.pos + direction)
		_:
			push_error("Unknown targeting \"%s\"" % ability.targeting_type())
	return targets


## Tiles the ability can hit, whether the enemy is there or not. For display.
## Why this tile is not a target of the ability, for the player to read: "" if it is one.
## too_far, too_close, not_in_line, hidden_in_grass, sight_smoke, sight_grass, sight_wall, sight_pillar, sight_ice, no_target.
static func why_not(state: MatchState, unit: UnitState, ability: AbilityDef, tile: Vector2i) -> String:
	if tile in legal_targets(state, unit, ability):
		return ""
	var enemy: UnitState = state.enemy_of(unit.player)
	if ability.targeting.has("range") and not _in_range(unit, tile, ability):
		return "too_close" if MapDef.distance(unit.pos, tile) < ability.min_range() else "too_far"
	if ability.targeting.get("line", false) and unit.pos.x != tile.x and unit.pos.y != tile.y:
		return "not_in_line"
	if ability.targeting.get("los", false):
		var wall: Vector2i = LineOfSight.blocker(state.board, unit.pos, tile)
		if wall != LineOfSight.NO_TILE:
			return "sight_" + _blocker_kind(state.board, wall)
	if ability.targeting_type() == "unit" and tile == enemy.pos and _hidden_in_grass(state, unit, enemy):
		return "hidden_in_grass"
	return "no_target"


static func _blocker_kind(board: BoardState, tile: Vector2i) -> String:
	if board.smoke.has(tile):
		return "smoke"
	if board.walls.has(tile):
		return "ice"
	if board.map.at(tile) == MapDef.GRASS:
		return "grass"
	if board.is_pillar(tile):
		return "pillar"
	return "wall"


static func tiles_in_range(state: MatchState, unit: UnitState, ability: AbilityDef) -> Array[Vector2i]:
	var type: String = ability.targeting_type()
	if type == "direction":
		var lines: Array[Vector2i] = []
		for direction: Vector2i in MapDef.DIRECTIONS:
			if ability.has_op("slide"):
				lines.append_array(slide_tiles(state, unit.pos, direction))
			else:
				lines.append_array(line_tiles(state, unit.pos, direction, ability.targeting["length"]))
		return lines
	if ability.has_op("recall_spear"):
		return spear_path(unit)
	if type == "own_spear" and ability.has_op("damage_around"):
		return state.board.strike_tiles(unit.spear, ability.effects[0]["radius"]) if unit.is_spear_planted() else [] as Array[Vector2i]
	if type == "own_wall":
		var around: Array[Vector2i] = []
		for wall: Vector2i in legal_targets(state, unit, ability):
			for tile: Vector2i in cross_tiles(state, wall).slice(1):
				if not tile in around:
					around.append(tile)
		return around
	if type != "unit" and type != "enemy_within":
		return legal_targets(state, unit, ability)
	var tiles: Array[Vector2i] = []
	for tile: Vector2i in state.board.map.all_tiles():
		if _can_be_hit(state, tile) and _reaches(state, unit, tile, ability):
			tiles.append(tile)
	return tiles


## In range of a spell that needs a line of sight, but hidden from the caster: shown apart while aiming.
static func blocked_in_range(state: MatchState, unit: UnitState, ability: AbilityDef) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if not ability.targeting.get("los", false) or not ability.targeting.has("range"):
		return tiles
	for tile: Vector2i in state.board.map.all_tiles():
		if not _can_be_hit(state, tile) or not _in_range(unit, tile, ability):
			continue
		if ability.targeting.get("line", false) and unit.pos.x != tile.x and unit.pos.y != tile.y:
			continue
		if not LineOfSight.is_clear(state.board, unit.pos, tile):
			tiles.append(tile)
	return tiles


## What the spear crosses when it is called back, its own tile first. Empty if it is in hand.
static func spear_path(unit: UnitState) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if unit.is_spear_planted():
		path = LineOfSight.tiles(unit.pos, unit.spear)
		path.reverse()
	return path


## The tiles that can complete a wall started on `first`. Empty if none can start there.
static func second_tiles(state: MatchState, unit: UnitState, ability: AbilityDef, first: Vector2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if _can_hold_wall(state, unit, ability, first):
		for direction: Vector2i in MapDef.DIRECTIONS:
			if _can_hold_wall(state, unit, ability, first + direction):
				tiles.append(first + direction)
	return tiles


## The free tiles in front of `start`, until something stops the slide.
static func slide_tiles(state: MatchState, start: Vector2i, direction: Vector2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var tile: Vector2i = start + direction
	while state.is_free(tile):
		tiles.append(tile)
		tile += direction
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
	if state.board.is_chasm(tile):
		return "chasm" in crosses
	return state.board.is_walkable(tile) and "unit" in crosses


static func _can_hold_wall(state: MatchState, unit: UnitState, ability: AbilityDef, tile: Vector2i) -> bool:
	return state.is_free(tile) and _in_range(unit, tile, ability) and not state.board.shards.has(tile) \
		and state.board.beam.get("pos", UnitState.NO_POS) != tile


static func _can_be_hit(state: MatchState, tile: Vector2i) -> bool:
	return state.board.is_walkable(tile) or state.board.walls.has(tile) or state.board.is_solid(tile)


static func _reaches(state: MatchState, unit: UnitState, tile: Vector2i, ability: AbilityDef) -> bool:
	if not _in_range(unit, tile, ability):
		return false
	if ability.targeting.get("line", false) and unit.pos.x != tile.x and unit.pos.y != tile.y:
		return false
	return not ability.targeting.get("los", false) or LineOfSight.is_clear(state.board, unit.pos, tile)


static func _in_range(unit: UnitState, to: Vector2i, ability: AbilityDef) -> bool:
	var gap: int = MapDef.distance(unit.pos, to)
	if unit.is_spear_planted() and ability.targeting.has("range_without_spear"):
		return gap >= ability.targeting["range_without_spear"][0] and gap <= ability.targeting["range_without_spear"][1]
	return gap >= ability.min_range() and gap <= ability.max_range() + unit.boost(ability.range_boost)


static func _hidden_in_grass(state: MatchState, unit: UnitState, enemy: UnitState) -> bool:
	return state.board.map.at(enemy.pos) == MapDef.GRASS and MapDef.distance(unit.pos, enemy.pos) > 1
