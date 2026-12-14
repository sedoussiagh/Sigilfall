class_name BoardView
extends BoardDisplay
## Graybox board, isometric or seen from above.

const LINE_WIDTH: float = 3.0
const GAP: float = 0.02
# Sizes in tiles.
const SLAB_HEIGHT: float = 0.4
const OBSTACLE_HEIGHT: float = 0.45
const CHASM_DEPTH: float = 0.4
const GRASS_HEIGHT: float = 0.45
const WALL_HEIGHT: float = 0.7
const UNIT_HEIGHT: float = 0.6
const UNIT_RADIUS: float = 0.34
const BEAM_HEIGHT: float = 2.2
const LIGHT_LEFT: float = 0.62
const LIGHT_RIGHT: float = 0.82

var projection: BoardProjection
var isometric: bool = true
## Attack being shown, from tile to tile, or empty.
var attack_line: Array[Vector2] = []


func show_state(state: MatchState) -> void:
	if projection == null or projection.map_size != state.board.map.size:
		projection = BoardProjection.new(state.board.map.size, size, isometric)
	super.show_state(state)


func fit(area: Rect2) -> void:
	position = area.position
	size = area.size
	set_isometric(isometric)


func set_isometric(value: bool) -> void:
	isometric = value
	if shown != null:
		projection = BoardProjection.new(shown.board.map.size, size, isometric)
		queue_redraw()


func center_of(tile: Vector2) -> Vector2:
	return projection.center_of(tile)


## A unit's body counts as its tile, even where it hides the tile behind.
func tile_at(pixel: Vector2) -> Vector2i:
	if shown == null:
		return NO_TILE
	for unit: UnitState in shown.units:
		if unit.is_placed() and _body_rect(unit.pos).has_point(pixel):
			return unit.pos
	var tile: Vector2i = projection.tile_at(pixel)
	return tile if shown.board.map.contains(tile) else NO_TILE


func begin_cast(player: int, _ability_id: StringName, target: Vector2i, _duration: float) -> void:
	if target != shown.units[player].pos:
		attack_line = [unit_tiles[player], Vector2(target)]
		queue_redraw()


func end_cast() -> void:
	attack_line = []
	queue_redraw()


func _body_rect(tile: Vector2i) -> Rect2:
	var half: float = projection.unit * UNIT_RADIUS
	return Rect2(center_of(tile) + Vector2(-half, 0), Vector2(half * 2.0, 0)).expand(
		center_of(tile) + Vector2(-half, 0) + projection.up(UNIT_HEIGHT))


func _draw() -> void:
	if shown == null:
		return
	_draw_slab()
	for tile: Vector2i in shown.board.map.all_tiles():
		_draw_ground(tile)
	_draw_highlights()
	_draw_path()
	_draw_objects()
	for tile: Vector2i in shown.board.walls:
		_draw_wall_state(tile, center_of(tile) + projection.up(WALL_HEIGHT) - Vector2(0, 12 if isometric else 4))
	_draw_turns_left()
	if attack_line.size() == 2:
		var chest: Vector2 = projection.up(UNIT_HEIGHT * 0.6)
		draw_line(center_of(attack_line[0]) + chest, center_of(attack_line[1]) + chest, Palette.RANGE, LINE_WIDTH * 2.0, true)
	for tile: Vector2i in highlights.labels:
		var anchor: Vector2 = center_of(tile) if shown.unit_at(tile) == null else _above(tile)
		var gap: float = projection.unit * 0.5 + (0.0 if shown.unit_at(tile) == null else 18.0)
		_text(anchor - Vector2(0, gap), highlights.labels[tile], 16, Palette.TEXT)


## Back to front, so what is nearer covers what is behind.
func _draw_objects() -> void:
	var map: MapDef = shown.board.map
	for trap: Dictionary in visible_traps():
		draw_arc(center_of(Vector2(trap["pos"])), 9.0, 0.0, TAU, 16, Palette.SHADOW, 3.0)
	for unit: UnitState in shown.units:
		if unit.is_spear_planted():
			var foot: Vector2 = center_of(Vector2(unit.spear))
			draw_line(foot, center_of(unit_tiles[unit.player]), Color(Palette.SIGIL, 0.35), 3.0)
			draw_line(foot, foot + Vector2(6, -34), Palette.SIGIL, 4.0)
	for depth: int in map.size.x + map.size.y - 1:
		for x: int in range(maxi(0, depth - map.size.y + 1), mini(depth, map.size.x - 1) + 1):
			_draw_tile_objects(Vector2i(x, depth - x))
		for unit: UnitState in shown.units:
			if unit.has_shadow() and _depth(unit.shadow) == depth:
				_draw_body(unit.player, unit.shadow, 0.35, Palette.SHADOW)
		for player: int in 2:
			if shown.units[player].is_placed() and _depth(unit_tiles[player]) == depth:
				_draw_unit(player)
		if highlights.ghost != NO_TILE and _depth(highlights.ghost) == depth:
			_draw_body(highlights.ghost_player, highlights.ghost, 0.45, Palette.PLAYERS[highlights.ghost_player])
	for tile: Vector2i in shown.board.smoke:
		draw_colored_polygon(projection.tile_outline(tile, 0.0), Color(Palette.SMOKE, 0.4))
		for spot: Vector2 in [Vector2(0.3, 0.35), Vector2(0.7, 0.45), Vector2(0.45, 0.75)]:
			draw_circle(projection.point(Vector2(tile) + spot) + projection.up(0.25), projection.unit * 0.24, Color(Palette.SMOKE, 0.3))


static func _depth(tile: Vector2) -> int:
	return ceili(tile.x + tile.y - 0.01)


func _draw_slab() -> void:
	var map_size: Vector2 = shown.board.map.size
	var left: Vector2 = projection.point(Vector2(0, map_size.y))
	var front: Vector2 = projection.point(map_size)
	var right: Vector2 = projection.point(Vector2(map_size.x, 0))
	_wall(left, front, projection.up(-SLAB_HEIGHT), Palette.FLOOR_B.darkened(0.45))
	_wall(front, right, projection.up(-SLAB_HEIGHT), Palette.FLOOR_B.darkened(0.25))


func _draw_ground(tile: Vector2i) -> void:
	var outline: PackedVector2Array = projection.tile_outline(tile, GAP)
	var tile_char: String = shown.board.map.at(tile)
	if shown.board.is_chasm(tile):
		draw_colored_polygon(projection.tile_outline(tile, 0.0), Palette.CHASM)
		_draw_chasm_sides(tile)
		return
	var color: Color = Palette.FLOOR_A if (tile.x + tile.y) % 2 == 0 else Palette.FLOOR_B
	draw_colored_polygon(outline, Palette.GRASS if tile_char == MapDef.GRASS else color)
	if shown.board.is_slab(tile):
		draw_line(outline[0], outline[2], Palette.CHASM, LINE_WIDTH)
		draw_line(outline[1].lerp(outline[2], 0.3), outline[3], Palette.CHASM, LINE_WIDTH)


## The two far sides of the hole, where the floor stops.
func _draw_chasm_sides(tile: Vector2i) -> void:
	if not projection.isometric:
		return
	var outline: PackedVector2Array = projection.tile_outline(tile, 0.0)
	var down: Vector2 = projection.up(-CHASM_DEPTH)
	var sides: Array[Array] = [
		[tile + Vector2i.UP, outline[0], outline[1], 0.5], [tile + Vector2i.LEFT, outline[3], outline[0], 0.3]]
	for side: Array in sides:
		if shown.board.is_chasm(side[0]):
			continue
		var face: PackedVector2Array = [side[1], side[2], side[2] + down, side[1] + down]
		for part: PackedVector2Array in Geometry2D.intersect_polygons(face, outline):
			draw_colored_polygon(part, Palette.FLOOR_A.darkened(side[3]))


func _draw_highlights() -> void:
	for tile: Vector2i in highlights.reachable:
		draw_colored_polygon(projection.tile_outline(tile, GAP), Color(Palette.REACH, 0.3))
		draw_circle(center_of(tile), 2.5, Palette.REACH)
	for tile: Vector2i in highlights.enemy_moves:
		draw_colored_polygon(projection.tile_outline(tile, GAP), Color(Palette.REACH, 0.3))
		_outline(projection.tile_outline(tile, 0.06), Palette.REACH, 1.5)
	for tile: Vector2i in highlights.in_range:
		draw_colored_polygon(projection.tile_outline(tile, GAP), Color(Palette.RANGE, 0.25))
	for strike: Dictionary in shown.board.strikes:
		for tile: Vector2i in shown.board.tiles_under(strike):
			_outline(projection.tile_outline(tile, 0.1), Palette.DANGER, LINE_WIDTH)
		_text(center_of(strike["pos"]), "-%d" % strike["amount"], 16, Palette.DANGER.lightened(0.3))
	for tile: Vector2i in highlights.blocked:
		var dark: PackedVector2Array = projection.tile_outline(tile, GAP)
		draw_colored_polygon(dark, Color(0.05, 0.06, 0.1, 0.45))
		var cross: PackedVector2Array = projection.tile_outline(tile, 0.32)
		draw_line(cross[0], cross[2], Color(0.75, 0.78, 0.85), 1.5)
		draw_line(cross[1], cross[3], Color(0.75, 0.78, 0.85), 1.5)
	for tile: Vector2i in highlights.area:
		draw_colored_polygon(projection.tile_outline(tile, GAP), Color(Palette.DANGER, 0.45))
	for tile: Vector2i in highlights.targets:
		_outline(projection.tile_outline(tile, 0.06), Palette.RANGE, LINE_WIDTH)
	for tile: Vector2i in highlights.threat:
		var corners: PackedVector2Array = projection.tile_outline(tile, 0.08)
		_outline(corners, Palette.DANGER, 1.5)
		draw_line(corners[0], corners[2], Color(Palette.DANGER, 0.6), 1.0)
	for tile: Vector2i in highlights.seen:
		draw_colored_polygon(projection.tile_outline(tile, 0.1), Color(Palette.HEAL, 0.35))
	for tile: Vector2i in highlights.unseen:
		var cross: PackedVector2Array = projection.tile_outline(tile, 0.3)
		draw_line(cross[0], cross[2], Palette.DANGER, 1.5)
		draw_line(cross[1], cross[3], Palette.DANGER, 1.5)
	if hovered != NO_TILE:
		_outline(projection.tile_outline(hovered, 0.03), Color(1, 1, 1, 0.6), 1.5)


func _draw_path() -> void:
	if highlights.path.is_empty():
		return
	var points: Array[Vector2] = [center_of(unit_tiles[shown.active_player])]
	for tile: Vector2i in highlights.path:
		points.append(center_of(tile))
	for i: int in points.size() - 1:
		draw_dashed_line(points[i], points[i + 1], Palette.TEXT, LINE_WIDTH, projection.unit * 0.15)
	draw_colored_polygon(projection.circle(Vector2(highlights.path.back()) + BoardProjection.CENTER, 0.13), Palette.TEXT)


func _draw_tile_objects(tile: Vector2i) -> void:
	match shown.board.map.at(tile):
		MapDef.WALL:
			_volume(projection.tile_outline(tile, 0.06), OBSTACLE_HEIGHT, Palette.OBSTACLE)
		MapDef.GRASS:
			_draw_grass(tile)
	if shown.board.is_barrel(tile):
		_volume(projection.tile_outline(tile, 0.25), OBSTACLE_HEIGHT * 0.8, Palette.DANGER)
	elif shown.board.is_pillar(tile):
		_volume(projection.tile_outline(tile, 0.2), WALL_HEIGHT, Palette.OBSTACLE.lightened(0.3))
		_draw_pillar_state(tile, center_of(tile) + projection.up(WALL_HEIGHT))
	if shown.board.walls.has(tile):
		_volume(projection.tile_outline(tile, 0.08), WALL_HEIGHT, Palette.ICE)
	if shown.board.fire.has(tile):
		_draw_fire(tile)
	var beam: Dictionary = shown.board.beam
	if not beam.is_empty() and beam["pos"] == tile:
		_draw_beam(tile, beam["type"])
	if shown.board.shards.has(tile):
		var shard: Dictionary = shown.board.shards[tile]
		_draw_shard(tile, shard["type"], 0.48 if shard["greater"] else 0.36)


func _draw_fire(tile: Vector2i) -> void:
	var width: Vector2 = Vector2(projection.unit * 0.12, 0)
	var flame: Vector2 = projection.up(0.5) if projection.isometric else Vector2(0, -projection.unit * 0.3)
	for spot: Vector2 in [Vector2(0.3, 0.3), Vector2(0.72, 0.35), Vector2(0.5, 0.7)]:
		var root: Vector2 = projection.point(Vector2(tile) + spot)
		draw_colored_polygon([root - width, root + flame, root + width], Palette.FIRE)
		draw_colored_polygon([root - width * 0.5, root + flame * 0.5, root + width * 0.5], Color("ffe08a"))


func _draw_grass(tile: Vector2i) -> void:
	for i: int in 6:
		var spot: Vector2 = Vector2(tile) + Vector2(0.2 + 0.3 * (i % 3), 0.3 + 0.42 * floorf(i / 3.0))
		var root: Vector2 = projection.point(spot)
		var blade: Vector2 = projection.up(GRASS_HEIGHT) if projection.isometric else Vector2(2, -projection.unit * 0.25)
		for lean: float in [-0.08, 0.0, 0.08]:
			var tip: Vector2 = root + blade + Vector2(lean * projection.unit, absf(lean) * projection.unit)
			draw_line(root, tip, Palette.GRASS.lightened(0.15 + lean * 2.0), 2.0, true)


## Light pillar announcing a shard.
func _draw_beam(tile: Vector2i, type: String) -> void:
	var color: Color = Palette.SHARDS[StringName(type)]
	var ring: PackedVector2Array = projection.circle(Vector2(tile) + BoardProjection.CENTER, 0.4)
	_outline(ring, color, LINE_WIDTH)
	if projection.isometric:
		var half: Vector2 = Vector2(projection.unit * 0.3, 0)
		var base: Vector2 = center_of(tile)
		var top: Vector2 = base + projection.up(BEAM_HEIGHT)
		var clear: Color = Color(color, 0.0)
		var light: Color = Color(color, 0.5)
		draw_primitive([base - half, base + half, top + half, top - half], [light, light, clear, clear], [])
	_text(center_of(tile) + projection.up(0.35), tr("SHARD_%s" % type).left(1), 15, color.lightened(0.3))


func _draw_shard(tile: Vector2i, type: String, radius: float) -> void:
	var color: Color = Palette.SHARDS[StringName(type)]
	var middle: Vector2 = center_of(tile) + projection.up(radius + 0.1)
	var size_px: Vector2 = Vector2(radius * 0.8, radius * (1.25 if projection.isometric else 0.95)) * projection.unit
	if projection.isometric:
		draw_colored_polygon(projection.circle(Vector2(tile) + BoardProjection.CENTER, radius * 0.6), Color(0, 0, 0, 0.35))
	var top: Vector2 = middle - Vector2(0, size_px.y)
	var bottom: Vector2 = middle + Vector2(0, size_px.y)
	var side: Vector2 = Vector2(size_px.x, 0)
	draw_colored_polygon([top, middle + side, bottom], color.darkened(0.2))
	draw_colored_polygon([top, bottom, middle - side], color.lightened(0.1))
	_text(middle, tr("SHARD_%s" % type).left(1), 14, Color.BLACK)


## Player 1 is round, player 2 square.
func _draw_body(player: int, tile: Vector2, alpha: float, tint: Color) -> void:
	var color: Color = Color(tint, alpha)
	var edge: Color = Color(Palette.TEXT if player == shown.active_player else Color.BLACK, alpha)
	var center: Vector2 = tile + BoardProjection.CENTER
	draw_colored_polygon(projection.circle(center, UNIT_RADIUS + 0.1), Color(0, 0, 0, 0.35 * alpha))
	var base: PackedVector2Array = \
		projection.circle(center, UNIT_RADIUS) if player == 0 else projection.square(center, UNIT_RADIUS * 0.92)
	_outline(_volume(base, UNIT_HEIGHT, color), edge, 2.0)
	_text(center_of(tile) + projection.up(UNIT_HEIGHT), String(shown.units[player].class_id).left(1).to_upper(),
		18, Color(Color.BLACK, alpha))


func _draw_unit(player: int) -> void:
	var unit: UnitState = shown.units[player]
	var tile: Vector2 = unit_tiles[player]
	var alpha: float = unit_alpha[player]
	if alpha <= 0.0:
		return
	_draw_body(player, tile, alpha, Palette.PLAYERS[player])
	if unit.shield > 0:
		var ring: PackedVector2Array = projection.circle(tile + BoardProjection.CENTER, 0.48)
		_outline(Transform2D(0.0, projection.up(UNIT_HEIGHT * 0.15)) * ring, Color(Palette.SHIELD, alpha), LINE_WIDTH)
	var width: float = projection.unit
	var bar: Rect2 = Rect2(_above(tile) + Vector2(-width * 0.45, -8.0), Vector2(width * 0.9, 5.0))
	if not projection.isometric:
		bar.position.y = center_of(tile).y + width * 0.38
	_draw_health(player, bar)
	_draw_name(player, _above(tile) - Vector2(0, 20))


## Just over the head of a unit standing on this tile.
func _above(tile: Vector2) -> Vector2:
	return center_of(tile) + projection.up(UNIT_HEIGHT) - Vector2(0, projection.unit * 0.36)


## Raises an outline into a solid: lit sides, then the top. Returns the outline of the top.
func _volume(base: PackedVector2Array, height: float, color: Color) -> PackedVector2Array:
	var rise: Vector2 = projection.up(height)
	var top: PackedVector2Array = Transform2D(0.0, rise) * base
	for i: int in base.size():
		var a: Vector2 = base[i]
		var b: Vector2 = base[(i + 1) % base.size()]
		# Outlines turn clockwise on screen: the sides going left face the viewer.
		if b.x < a.x:
			var facing: float = clampf((a.y - b.y) / a.distance_to(b) * 0.5 + 0.5, 0.0, 1.0)
			_wall(a, b, rise, color.darkened(1.0 - lerpf(LIGHT_RIGHT, LIGHT_LEFT, facing)))
	draw_colored_polygon(top, color.lightened(0.12))
	return top


func _wall(a: Vector2, b: Vector2, rise: Vector2, color: Color) -> void:
	if rise != Vector2.ZERO:
		draw_primitive([a, b, b + rise, a + rise], [color, color, color, color], [])


func _outline(points: PackedVector2Array, color: Color, width: float) -> void:
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, color, width, true)
