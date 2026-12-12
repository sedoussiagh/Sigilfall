class_name MapDef
extends RefCounted
## A board layout. Never changes during a match. Format: docs/03 section 7.

const WALL: String = "#"
const CHASM: String = "~"
const GRASS: String = "\""
const CENTER: String = "C"
const BARREL: String = "barrel"
const PILLAR: String = "pillar"
const SLAB: String = "slab"
const PROPS: Array[String] = [BARREL, PILLAR, SLAB]
const SPAWNS: Array[String] = ["1", "2"]
## How many each player can choose from.
const SPAWNS_MIN: int = 3
const SPAWNS_MAX: int = 11
const KNOWN: String = ".#~\"C12"
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
const OFF_MAP: String = ""

var id: StringName
var display_name: String
## Look of the board, for the views: "temple", "frost" or "ash".
var theme: StringName = &"temple"
var size: Vector2i
var rows: Array[String] = []
var center: Vector2i
var spawns: Array[Array] = [[], []]
## tile -> {"kind", "hp"}: barrels, cracked pillars and cracked slabs at the start of a round.
var props: Dictionary[Vector2i, Dictionary] = {}


static func from_dict(source: Dictionary, rules: RulesDef, errors: Array[String]) -> MapDef:
	var def: MapDef = MapDef.new()
	if not JsonReader.require(source, ["id", "size", "tiles"], "map", errors):
		return def
	def.id = StringName(source["id"])
	def.display_name = source.get("name", source["id"])
	def.theme = StringName(source.get("theme", "temple"))
	def.size = Vector2i(source["size"][0], source["size"][1])
	for row: String in source["tiles"]:
		def.rows.append(row)
	for kind: String in source.get("props", {}):
		for at: Array in source["props"][kind]:
			def.props[Vector2i(at[0], at[1])] = {"kind": kind, "hp": rules.pillar_hp if kind == PILLAR else 0}
	def._check(rules, errors)
	return def


func contains(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < size.x and tile.y < size.y


## The character of the tile, or OFF_MAP.
func at(tile: Vector2i) -> String:
	return rows[tile.y][tile.x] if contains(tile) else OFF_MAP


## Floor of any kind: not an obstacle, a chasm or the outside.
func is_floor(tile: Vector2i) -> bool:
	var tile_char: String = at(tile)
	return tile_char != OFF_MAP and tile_char != WALL and tile_char != CHASM


## Every tile, by y, then x.
func all_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in size.x:
			tiles.append(Vector2i(x, y))
	return tiles


static func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _check(rules: RulesDef, errors: Array[String]) -> void:
	var label: String = "map %s" % id
	if size.x % 2 == 0 or size.y % 2 == 0:
		errors.append("%s: size %dx%d must be odd in both dimensions" % [label, size.x, size.y])
	if rows.size() != size.y:
		errors.append("%s: %d rows, expected %d" % [label, rows.size(), size.y])
		return
	for y: int in rows.size():
		if rows[y].length() != size.x:
			errors.append("%s: row %d has %d tiles, expected %d" % [label, y, rows[y].length(), size.x])
			return
	var centers: Array[Vector2i] = []
	for tile: Vector2i in all_tiles():
		var tile_char: String = at(tile)
		if not tile_char in KNOWN:
			errors.append("%s: unknown tile \"%s\" at %s" % [label, tile_char, tile])
		elif tile_char == CENTER:
			centers.append(tile)
		elif tile_char in SPAWNS:
			spawns[SPAWNS.find(tile_char)].append(tile)
	center = size / 2
	if centers != ([center] as Array[Vector2i]):
		errors.append("%s: needs exactly one C, on the middle tile %s (found %s)" % [label, center, centers])
	_check_spawns(rules, label, errors)
	_check_props(label, errors)
	_check_symmetry(label, errors)
	_check_connected(label, errors)


func _check_spawns(rules: RulesDef, label: String, errors: Array[String]) -> void:
	for player: int in 2:
		if spawns[player].size() < SPAWNS_MIN or spawns[player].size() > SPAWNS_MAX:
			errors.append("%s: player %d has %d spawns, expected %d to %d" % [
				label, player + 1, spawns[player].size(), SPAWNS_MIN, SPAWNS_MAX])
	for a: Vector2i in spawns[0]:
		for b: Vector2i in spawns[1]:
			var gap: int = distance(a, b)
			if gap < rules.spawn_distance_min or gap > rules.spawn_distance_max:
				errors.append("%s: spawn distance %d between %s and %s, expected %d to %d" % [
					label, gap, a, b, rules.spawn_distance_min, rules.spawn_distance_max])
				return


func _check_props(label: String, errors: Array[String]) -> void:
	for tile: Vector2i in props:
		if not props[tile]["kind"] in PROPS:
			errors.append("%s: unknown object \"%s\" at %s" % [label, props[tile]["kind"], tile])
		elif at(tile) != ".":
			errors.append("%s: the %s at %s must be on plain floor" % [label, props[tile]["kind"], tile])
		elif props.get(size - Vector2i.ONE - tile, {}) != props[tile]:
			errors.append("%s: not symmetric, the %s at %s has no twin" % [label, props[tile]["kind"], tile])


func _check_symmetry(label: String, errors: Array[String]) -> void:
	for tile: Vector2i in all_tiles():
		var expected: String = at(tile)
		if expected in SPAWNS:
			expected = SPAWNS[1 - SPAWNS.find(expected)]
		var mirror: Vector2i = size - Vector2i.ONE - tile
		if at(mirror) != expected:
			errors.append("%s: not symmetric, %s is \"%s\" but %s is \"%s\"" % [label, tile, at(tile), mirror, at(mirror)])
			return


## Even with every slab fallen and every barrel and pillar standing.
func _check_connected(label: String, errors: Array[String]) -> void:
	if not is_floor(center):
		return
	var seen: Dictionary[Vector2i, bool] = {center: true}
	var queue: Array[Vector2i] = [center]
	while not queue.is_empty():
		var tile: Vector2i = queue.pop_front()
		for step: Vector2i in DIRECTIONS:
			var next: Vector2i = tile + step
			if is_floor(next) and not props.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	for tile: Vector2i in all_tiles():
		if is_floor(tile) and not props.has(tile) and not seen.has(tile):
			errors.append("%s: tile %s can't be reached from the center" % [label, tile])
			return
