class_name BoardView
extends Control
## 2D debug view of the board. Draws `shown`, a copy of the state that EventPlayer keeps up to date.

signal tile_clicked(tile: Vector2i)
signal tile_hovered(tile: Vector2i)

const NO_TILE: Vector2i = UnitState.NO_POS
const LINE_WIDTH: float = 3.0

var shown: MatchState
var highlights: BoardHighlights = BoardHighlights.new()
var hovered: Vector2i = NO_TILE
## Pixel position and opacity per unit, animated by EventPlayer.
var unit_points: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var unit_alpha: Array[float] = [1.0, 1.0]
## Attack line being shown, or empty.
var attack_line: Array[Vector2] = []
var cell: float


func _ready() -> void:
	mouse_exited.connect(func() -> void: _set_hovered(NO_TILE))


func show_state(state: MatchState) -> void:
	shown = state.duplicate_state()
	cell = floorf(minf(size.x / state.board.map.size.x, size.y / state.board.map.size.y))
	for player: int in 2:
		unit_points[player] = center_of(shown.units[player].pos)
		unit_alpha[player] = 1.0 if shown.units[player].hp > 0 else 0.0
	queue_redraw()


func center_of(tile: Vector2i) -> Vector2:
	return _origin() + (Vector2(tile) + Vector2(0.5, 0.5)) * cell


func tile_at(point: Vector2) -> Vector2i:
	if shown == null:
		return NO_TILE
	var tile: Vector2i = Vector2i(((point - _origin()) / cell).floor())
	return tile if shown.board.map.contains(tile) else NO_TILE


func set_highlights(value: BoardHighlights) -> void:
	highlights = value
	queue_redraw()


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
	label.position = unit_points[player] + Vector2(-label.get_minimum_size().x * 0.5, -cell)
	var tween: Tween = label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - cell * 0.8, duration)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _origin() -> Vector2:
	return ((size - Vector2(shown.board.map.size) * cell) * 0.5).floor()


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
	for tile: Vector2i in shown.board.map.all_tiles():
		_draw_tile(tile)
	_draw_highlights()
	_draw_shards()
	if not highlights.path.is_empty():
		_draw_path()
	for player: int in 2:
		if shown.units[player].is_placed():
			_draw_unit(player, unit_points[player], unit_alpha[player])
	if highlights.ghost != NO_TILE:
		_draw_body(highlights.ghost_player, center_of(highlights.ghost), 0.45)
	if attack_line.size() == 2:
		draw_line(attack_line[0], attack_line[1], Palette.RANGE, LINE_WIDTH * 2.0, true)
	for tile: Vector2i in highlights.labels:
		_text(center_of(tile) + Vector2(0, -cell * 0.65), highlights.labels[tile], 16, Palette.TEXT)


func _rect(tile: Vector2i, margin: float = 1.0) -> Rect2:
	return Rect2(center_of(tile) - Vector2.ONE * cell * 0.5, Vector2.ONE * cell).grow(-margin)


func _draw_tile(tile: Vector2i) -> void:
	var rect: Rect2 = _rect(tile)
	var tile_char: String = shown.board.map.at(tile)
	draw_rect(rect, Palette.FLOOR_A if (tile.x + tile.y) % 2 == 0 else Palette.FLOOR_B)
	if tile_char == MapDef.WALL:
		draw_rect(rect, Palette.OBSTACLE)
		draw_rect(rect.grow(-cell * 0.18), Palette.OBSTACLE.lightened(0.2))
	elif tile_char == MapDef.CHASM:
		draw_rect(rect, Palette.CHASM)
	elif tile_char == MapDef.GRASS:
		draw_rect(rect, Palette.GRASS)
		for i: int in 4:
			var base: Vector2 = rect.position + Vector2((0.15 + i * 0.2) * cell, cell * 0.85)
			draw_line(base, base + Vector2(cell * 0.06, -cell * 0.6), Palette.GRASS.lightened(0.35), 2.0)
	elif tile_char == MapDef.CENTER or tile_char == MapDef.SHARD_SPOT:
		_draw_diamond(center_of(tile), cell * 0.28, Color(Palette.SIGIL, 0.35), false)


func _draw_highlights() -> void:
	for tile: Vector2i in highlights.reachable:
		draw_rect(_rect(tile), Color(Palette.REACH, 0.28))
		draw_circle(center_of(tile), 2.5, Palette.REACH)
	for tile: Vector2i in highlights.in_range:
		draw_rect(_rect(tile), Color(Palette.RANGE, 0.22))
	for tile: Vector2i in highlights.area:
		draw_rect(_rect(tile), Color(Palette.DANGER, 0.4))
	for tile: Vector2i in highlights.targets:
		draw_rect(_rect(tile, 2.0), Palette.RANGE, false, LINE_WIDTH)
	for tile: Vector2i in highlights.threat:
		var rect: Rect2 = _rect(tile, 3.0)
		draw_rect(rect, Palette.DANGER, false, 1.5)
		draw_line(rect.position, rect.end, Color(Palette.DANGER, 0.5), 1.0)
	if hovered != NO_TILE:
		draw_rect(_rect(hovered), Color(1, 1, 1, 0.5), false, 1.5)


func _draw_path() -> void:
	var points: Array[Vector2] = [unit_points[shown.active_player]]
	for tile: Vector2i in highlights.path:
		points.append(center_of(tile))
	for i: int in points.size() - 1:
		draw_dashed_line(points[i], points[i + 1], Palette.TEXT, LINE_WIDTH, cell * 0.15)
	draw_circle(points.back(), cell * 0.12, Palette.TEXT)


func _draw_shards() -> void:
	var beam: Dictionary = shown.board.beam
	if not beam.is_empty():
		var beam_color: Color = Palette.SHARDS[StringName(beam["type"])]
		draw_arc(center_of(beam["pos"]), cell * 0.42, 0.0, TAU, 32, beam_color, LINE_WIDTH, true)
		_draw_diamond(center_of(beam["pos"]), cell * 0.3, beam_color, false)
		_draw_shard_letter(beam["pos"], beam["type"], beam_color)
	for tile: Vector2i in shown.board.shards:
		var shard: Dictionary = shown.board.shards[tile]
		var radius: float = cell * (0.48 if shard["greater"] else 0.38)
		_draw_diamond(center_of(tile), radius, Palette.SHARDS[StringName(shard["type"])], true)
		_draw_shard_letter(tile, shard["type"], Color.BLACK)


func _draw_shard_letter(tile: Vector2i, type: String, color: Color) -> void:
	_text(center_of(tile), tr("SHARD_%s" % type).left(1), 14, color)


func _draw_diamond(point: Vector2, radius: float, color: Color, filled: bool) -> void:
	var points: PackedVector2Array = [
		point + Vector2(0, -radius), point + Vector2(radius, 0), point + Vector2(0, radius), point + Vector2(-radius, 0)]
	if filled:
		draw_colored_polygon(points, color)
	else:
		points.append(points[0])
		draw_polyline(points, color, 2.0, true)


## Player 1 is a circle, player 2 a square.
func _draw_body(player: int, point: Vector2, alpha: float) -> void:
	var color: Color = Color(Palette.PLAYERS[player], alpha)
	var edge: Color = Color(Palette.TEXT if player == shown.active_player else Color.BLACK, alpha)
	var radius: float = cell * 0.36
	if player == 0:
		draw_circle(point, radius, color)
		draw_arc(point, radius, 0.0, TAU, 32, edge, 2.0, true)
	else:
		var rect: Rect2 = Rect2(point - Vector2.ONE * radius * 0.92, Vector2.ONE * radius * 1.84)
		draw_rect(rect, color)
		draw_rect(rect, edge, false, 2.0)
	_text(point, String(shown.units[player].class_id).left(1).to_upper(), 18, Color(Color.BLACK, alpha))


func _draw_unit(player: int, point: Vector2, alpha: float) -> void:
	var unit: UnitState = shown.units[player]
	_draw_body(player, point, alpha)
	if unit.shield > 0:
		draw_arc(point, cell * 0.49, 0.0, TAU, 32, Color(Palette.SHIELD, alpha), LINE_WIDTH, true)
	var bar: Rect2 = Rect2(point + Vector2(-cell * 0.42, cell * 0.36), Vector2(cell * 0.84, 5.0))
	draw_rect(bar.grow(1.0), Color(Color.BLACK, alpha))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * unit.hp / unit.max_hp, bar.size.y)), Color(Palette.HEAL, alpha))


func _text(point: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: Vector2 = point + Vector2(-text_size.x * 0.5, font.get_ascent(font_size) - text_size.y * 0.5)
	if color.v > 0.5:
		draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(Color.BLACK, color.a))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
