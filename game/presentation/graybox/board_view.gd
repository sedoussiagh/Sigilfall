class_name BoardView
extends Control
## Graybox board, isometric or seen from above.
## Draws `shown`, a copy of the state that EventPlayer keeps up to date.

signal tile_clicked(tile: Vector2i)
signal tile_hovered(tile: Vector2i)

const NO_TILE: Vector2i = UnitState.NO_POS
const LINE_WIDTH: float = 3.0
const GAP: float = 0.02
# Sizes in tiles.
const SLAB_HEIGHT: float = 0.4
const OBSTACLE_HEIGHT: float = 0.45
const CHASM_DEPTH: float = 0.4
const GRASS_HEIGHT: float = 0.45
const UNIT_HEIGHT: float = 0.6
const UNIT_RADIUS: float = 0.34
const BEAM_HEIGHT: float = 2.2
const LIGHT_LEFT: float = 0.62
const LIGHT_RIGHT: float = 0.82

var shown: MatchState
var projection: BoardProjection
var isometric: bool = true
var highlights: BoardHighlights = BoardHighlights.new()
var hovered: Vector2i = NO_TILE
## Position (in tiles) and opacity per unit, animated by EventPlayer.
var unit_tiles: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var unit_alpha: Array[float] = [1.0, 1.0]
## Attack being shown, from tile to tile, or empty.
var attack_line: Array[Vector2] = []


func _ready() -> void:
	mouse_exited.connect(func() -> void: _set_hovered(NO_TILE))


func show_state(state: MatchState) -> void:
	shown = state.duplicate_state()
	if projection == null:
		_project()
	for player: int in 2:
		unit_tiles[player] = Vector2(shown.units[player].pos)
		unit_alpha[player] = 1.0 if shown.units[player].hp > 0 else 0.0
	queue_redraw()


func set_isometric(value: bool) -> void:
	isometric = value
	if shown != null:
		_project()
		queue_redraw()


func set_highlights(value: BoardHighlights) -> void:
	highlights = value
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


## Text that rises and fades above a unit. Doesn't block anything.
func float_text(player: int, text: String, color: Color, duration: float) -> void:
	if duration <= 0.0:
		return
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_font_size_override("font_size", 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.position = _above(unit_tiles[player]) - Vector2(label.get_minimum_size().x * 0.5, projection.unit)
	var tween: Tween = label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - projection.unit * 0.8, duration)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _project() -> void:
	projection = BoardProjection.new(shown.board.map.size, size, isometric)


func _body_rect(tile: Vector2i) -> Rect2:
	var half: float = projection.unit * UNIT_RADIUS
	return Rect2(center_of(tile) + Vector2(-half, 0), Vector2(half * 2.0, 0)).expand(
		center_of(tile) + Vector2(-half, 0) + projection.up(UNIT_HEIGHT))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hovered(tile_at(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tile: Vector2i = tile_at(event.position)
		_set_hovered(tile)
		if tile != NO_TILE:
			tile_clicked.emit(tile)


func _set_hovered(tile: Vector2i) -> void:
	if tile != hovered:
		hovered = tile
		tile_hovered.emit(tile)


func _draw() -> void:
	if shown == null:
		return
	_draw_slab()
	for tile: Vector2i in shown.board.map.all_tiles():
		_draw_ground(tile)
	_draw_highlights()
	_draw_path()
	_draw_objects()
	if attack_line.size() == 2:
		var chest: Vector2 = projection.up(UNIT_HEIGHT * 0.6)
		draw_line(center_of(attack_line[0]) + chest, center_of(attack_line[1]) + chest, Palette.RANGE, LINE_WIDTH * 2.0, true)
	for tile: Vector2i in highlights.labels:
		var anchor: Vector2 = center_of(tile) if shown.unit_at(tile) == null else _above(tile)
		_text(anchor - Vector2(0, projection.unit * 0.5), highlights.labels[tile], 16, Palette.TEXT)


## Back to front, so what is nearer covers what is behind.
func _draw_objects() -> void:
	var map: MapDef = shown.board.map
	for depth: int in map.size.x + map.size.y - 1:
		for x: int in range(maxi(0, depth - map.size.y + 1), mini(depth, map.size.x - 1) + 1):
			_draw_tile_objects(Vector2i(x, depth - x))
		for player: int in 2:
			if shown.units[player].is_placed() and _depth(unit_tiles[player]) == depth:
				_draw_unit(player)
		if highlights.ghost != NO_TILE and _depth(highlights.ghost) == depth:
			_draw_body(highlights.ghost_player, highlights.ghost, 0.45)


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
	if tile_char == MapDef.CHASM:
		draw_colored_polygon(projection.tile_outline(tile, 0.0), Palette.CHASM)
		_draw_chasm_sides(tile)
		return
	var color: Color = Palette.FLOOR_A if (tile.x + tile.y) % 2 == 0 else Palette.FLOOR_B
	draw_colored_polygon(outline, Palette.GRASS if tile_char == MapDef.GRASS else color)
	if tile_char == MapDef.CENTER or tile_char == MapDef.SHARD_SPOT:
		_outline(projection.square(Vector2(tile) + BoardProjection.CENTER, 0.22), Color(Palette.SIGIL, 0.5), 2.0)


## The two far sides of the hole, where the floor stops.
func _draw_chasm_sides(tile: Vector2i) -> void:
	if not projection.isometric:
		return
	var outline: PackedVector2Array = projection.tile_outline(tile, 0.0)
	var down: Vector2 = projection.up(-CHASM_DEPTH)
	var sides: Array[Array] = [
		[tile + Vector2i.UP, outline[0], outline[1], 0.5], [tile + Vector2i.LEFT, outline[3], outline[0], 0.3]]
	for side: Array in sides:
		if shown.board.map.at(side[0]) == MapDef.CHASM:
			continue
		var face: PackedVector2Array = [side[1], side[2], side[2] + down, side[1] + down]
		for part: PackedVector2Array in Geometry2D.intersect_polygons(face, outline):
			draw_colored_polygon(part, Palette.FLOOR_A.darkened(side[3]))


func _draw_highlights() -> void:
	for tile: Vector2i in highlights.reachable:
		draw_colored_polygon(projection.tile_outline(tile, GAP), Color(Palette.REACH, 0.3))
		draw_circle(center_of(tile), 2.5, Palette.REACH)
	for tile: Vector2i in highlights.in_range:
		draw_colored_polygon(projection.tile_outline(tile, GAP), Color(Palette.RANGE, 0.25))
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
	var beam: Dictionary = shown.board.beam
	if not beam.is_empty() and beam["pos"] == tile:
		_draw_beam(tile, beam["type"])
	if shown.board.shards.has(tile):
		var shard: Dictionary = shown.board.shards[tile]
		_draw_shard(tile, shard["type"], 0.48 if shard["greater"] else 0.36)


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
func _draw_body(player: int, tile: Vector2, alpha: float) -> void:
	var color: Color = Color(Palette.PLAYERS[player], alpha)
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
	_draw_body(player, tile, alpha)
	if unit.shield > 0:
		var ring: PackedVector2Array = projection.circle(tile + BoardProjection.CENTER, 0.48)
		_outline(Transform2D(0.0, projection.up(UNIT_HEIGHT * 0.15)) * ring, Color(Palette.SHIELD, alpha), LINE_WIDTH)
	var width: float = projection.unit
	var bar: Rect2 = Rect2(_above(tile) + Vector2(-width * 0.45, -8.0), Vector2(width * 0.9, 5.0))
	if not projection.isometric:
		bar.position.y = center_of(tile).y + width * 0.38
	draw_rect(bar.grow(1.0), Color(Color.BLACK, alpha))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * unit.hp / unit.max_hp, bar.size.y)), Color(Palette.HEAL, alpha))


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


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: Vector2 = at + Vector2(-text_size.x * 0.5, font.get_ascent(font_size) - text_size.y * 0.5)
	if color.v > 0.5:
		draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(Color.BLACK, color.a))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
