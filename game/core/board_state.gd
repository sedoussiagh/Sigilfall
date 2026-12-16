class_name BoardState
extends RefCounted
## What changes on the board during a round. The layout itself is in `map`.

var map: MapDef
## tile -> {"hp", "owner", "timer"}
var walls: Dictionary[Vector2i, Dictionary] = {}
## tile -> {"kind", "hp"}: what is left of the barrels, pillars and slabs of the map.
var props: Dictionary[Vector2i, Dictionary] = {}
## Slabs that fell: chasms until the end of the round.
var holes: Dictionary[Vector2i, bool] = {}
## tile -> {"owner", "timer", "reduction"}: how much less the owner is hurt inside.
var smoke: Dictionary[Vector2i, Dictionary] = {}
## tile -> {"owner", "timer"}
var fire: Dictionary[Vector2i, Dictionary] = {}
## Comets on their way: {"pos", "owner", "amount", "radius"}. They land when their owner plays again.
var strikes: Array[Dictionary] = []
## Hidden traps, the oldest first: {"pos", "owner", "damage", "move_loss"}. Only their owner may see them.
var traps: Array[Dictionary] = []
## tile -> {"type", "greater"}
var shards: Dictionary[Vector2i, Dictionary] = {}
## Empty, or {"pos", "type"}
var beam: Dictionary = {}
var first_type_given: bool


static func create(layout: MapDef) -> BoardState:
	var board: BoardState = BoardState.new()
	board.map = layout
	board.props = layout.props.duplicate(true)
	return board


func is_walkable(tile: Vector2i) -> bool:
	return map.is_floor(tile) and not walls.has(tile) and not holes.has(tile) and not is_solid(tile)


func is_chasm(tile: Vector2i) -> bool:
	return map.at(tile) == MapDef.CHASM or holes.has(tile)


func is_barrel(tile: Vector2i) -> bool:
	return _kind(tile) == MapDef.BARREL


func is_pillar(tile: Vector2i) -> bool:
	return _kind(tile) == MapDef.PILLAR


func is_slab(tile: Vector2i) -> bool:
	return _kind(tile) == MapDef.SLAB


## Barrel or pillar: blocks movement, and attacks can target it.
func is_solid(tile: Vector2i) -> bool:
	return is_barrel(tile) or is_pillar(tile)


## What attacks can target besides the enemy, by y, then x.
func breakables() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = sorted(walls)
	tiles.append_array(sorted(props).filter(is_solid))
	return tiles


func _kind(tile: Vector2i) -> String:
	return props[tile]["kind"] if props.has(tile) else ""


func is_opaque(tile: Vector2i) -> bool:
	var tile_char: String = map.at(tile)
	return tile_char == MapDef.WALL or tile_char == MapDef.GRASS or walls.has(tile) or smoke.has(tile) \
		or is_pillar(tile)


## Something happens to a unit that enters this tile.
func is_special(tile: Vector2i) -> bool:
	return fire.has(tile) or shards.has(tile) or traps.any(func(trap: Dictionary) -> bool: return trap["pos"] == tile)


## Hides from this player what they must not know.
func forget_traps_against(player: int) -> void:
	traps = traps.filter(func(trap: Dictionary) -> bool: return trap["owner"] == player)


## Tiles hit by a comet, its center first.
func strike_tiles(center: Vector2i, radius: int) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = [center]
	for y: int in range(-radius, radius + 1):
		for x: int in range(-radius, radius + 1):
			var tile: Vector2i = center + Vector2i(x, y)
			if tile != center and map.contains(tile):
				tiles.append(tile)
	return tiles


## Tiles hit by something that falls later: around a comet, or along the line of a sword.
func tiles_under(strike: Dictionary) -> Array[Vector2i]:
	if not strike.has("way"):
		return strike_tiles(strike["pos"], strike["radius"])
	var tiles: Array[Vector2i] = []
	for i: int in strike["length"]:
		if map.contains(strike["pos"] + strike["way"] * i):
			tiles.append(strike["pos"] + strike["way"] * i)
	return tiles


## Where to show a strike: in the middle of its line, or at its center.
func middle_of(strike: Dictionary) -> Vector2i:
	var tiles: Array[Vector2i] = tiles_under(strike)
	return tiles[tiles.size() / 2] if strike.has("way") else strike["pos"]


## Walls, smoke and fire of this player lose 1 turn. Returns the tiles where one of them ended.
func tick(player: int) -> Array[Vector2i]:
	var removed: Array[Vector2i] = []
	for layer: Dictionary in [walls, smoke, fire]:
		for tile: Vector2i in sorted(layer):
			if layer[tile]["owner"] == player:
				layer[tile]["timer"] -= 1
				if layer[tile]["timer"] <= 0:
					layer.erase(tile)
					removed.append(tile)
	return removed


func duplicate_state() -> BoardState:
	var copy: BoardState = BoardState.new()
	copy.map = map
	copy.walls = walls.duplicate(true)
	copy.props = props.duplicate(true)
	copy.holes = holes.duplicate()
	copy.smoke = smoke.duplicate(true)
	copy.fire = fire.duplicate(true)
	copy.strikes = strikes.duplicate(true)
	copy.traps = traps.duplicate(true)
	copy.shards = shards.duplicate(true)
	copy.beam = beam.duplicate()
	copy.first_type_given = first_type_given
	return copy


func to_dict() -> Dictionary:
	return {
		"map": String(map.id), "walls": _layer_to_list(walls), "smoke": _layer_to_list(smoke),
		"props": _layer_to_list(props), "holes": sorted(holes).map(func(tile: Vector2i) -> Array: return [tile.x, tile.y]),
		"fire": _layer_to_list(fire), "strikes": strikes.map(_strike_to_list),
		"traps": traps.map(func(trap: Dictionary) -> Array:
			return [trap["pos"].x, trap["pos"].y, trap["owner"], trap["damage"], trap["move_loss"]]),
		"shards": _layer_to_list(shards), "first_type_given": first_type_given,
		"beam": [] if beam.is_empty() else [beam["pos"].x, beam["pos"].y, String(beam["type"])],
	}


static func _strike_to_list(strike: Dictionary) -> Array:
	var list: Array = [strike["pos"].x, strike["pos"].y, strike["owner"], strike["amount"], strike["radius"]]
	if strike.has("way"):
		list.append_array([strike["way"].x, strike["way"].y, strike["length"]])
	var extra: Dictionary = {}
	for key: String in ["ignite", "miss_thirst"]:
		if strike.has(key):
			extra[key] = strike[key]
	if not extra.is_empty():
		list.append(extra)
	return list


static func _layer_to_list(layer: Dictionary) -> Array:
	var list: Array = []
	for tile: Vector2i in sorted(layer):
		list.append([tile.x, tile.y, layer[tile]])
	return list


## Tiles by y, then x, so dictionary order never matters.
static func sorted(layer: Dictionary) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	tiles.assign(layer.keys())
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x if a.y == b.y else a.y < b.y)
	return tiles


## Reverse of to_dict().
static func from_dict(source: Dictionary, layout: MapDef) -> BoardState:
	var board: BoardState = BoardState.create(layout)
	for entry: Array in source["walls"]:
		board.walls[Vector2i(entry[0], entry[1])] = entry[2].duplicate()
	board.props.clear()
	for entry: Array in source.get("props", []):
		board.props[Vector2i(entry[0], entry[1])] = entry[2].duplicate()
	for entry: Array in source.get("holes", []):
		board.holes[Vector2i(entry[0], entry[1])] = true
	for entry: Array in source["smoke"]:
		board.smoke[Vector2i(entry[0], entry[1])] = entry[2].duplicate()
	for entry: Array in source["fire"]:
		board.fire[Vector2i(entry[0], entry[1])] = entry[2].duplicate()
	for entry: Array in source["strikes"]:
		board.strikes.append({"pos": Vector2i(entry[0], entry[1]), "owner": entry[2], "amount": entry[3], "radius": entry[4]})
		if entry.size() > 7:
			board.strikes.back().merge({"way": Vector2i(entry[5], entry[6]), "length": entry[7]})
		if entry.back() is Dictionary:
			board.strikes.back().merge(entry.back())
	for entry: Array in source.get("traps", []):
		board.traps.append({"pos": Vector2i(entry[0], entry[1]), "owner": entry[2], "damage": entry[3], "move_loss": entry[4]})
	for entry: Array in source["shards"]:
		board.shards[Vector2i(entry[0], entry[1])] = entry[2].duplicate()
	var light: Array = source["beam"]
	if not light.is_empty():
		board.beam = {"pos": Vector2i(light[0], light[1]), "type": StringName(light[2])}
	board.first_type_given = source["first_type_given"]
	return board
