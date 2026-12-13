class_name BoardDisplay
extends Control
## What every view of the board has in common: graybox or 3D.
## EventPlayer keeps `shown`, `unit_tiles` and `unit_alpha` up to date; the view draws them.

signal tile_clicked(tile: Vector2i)
signal tile_hovered(tile: Vector2i)

const NO_TILE: Vector2i = UnitState.NO_POS
const FLOAT_RISE: float = 32.0
const NAME_SIZE: int = 15
## Same as "thirst_max" in rules.json: a test checks it.
const THIRST_MAX: int = 3
const THIRST: Color = Color("ff3b4f")

var shown: MatchState
## The classes of the match, to know the shape of a spell. Optional.
var classes: Dictionary[StringName, ClassDef] = {}
## The player who looks at the board, -1 for both: hidden traps are only shown to their owner.
var viewer: int = -1
var highlights: BoardHighlights = BoardHighlights.new()
var hovered: Vector2i = NO_TILE
## Position (in tiles) and opacity per unit, animated by EventPlayer.
var unit_tiles: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var unit_alpha: Array[float] = [1.0, 1.0]


func _ready() -> void:
	mouse_exited.connect(func() -> void: _set_hovered(NO_TILE))


## Takes a copy of the state and puts everything in its place.
func show_state(state: MatchState) -> void:
	shown = state.duplicate_state()
	for player: int in 2:
		unit_tiles[player] = Vector2(shown.units[player].pos)
		unit_alpha[player] = 1.0 if shown.units[player].hp > 0 else 0.0
	refresh()


func set_highlights(value: BoardHighlights) -> void:
	highlights = value
	refresh()


## Uses this part of the screen for the board, the rest being covered by the HUD.
func fit(_area: Rect2) -> void:
	pass


## Pixel of the center of a tile, on the ground.
func center_of(_tile: Vector2) -> Vector2:
	return Vector2.ZERO


func tile_at(_pixel: Vector2) -> Vector2i:
	return NO_TILE


## Something in `shown`, the units or the highlights has changed.
func refresh() -> void:
	queue_redraw()


func is_ultimate(player: int, ability_id: StringName) -> bool:
	var hero: ClassDef = classes.get(shown.units[player].hero)
	var ability: AbilityDef = hero.ability(ability_id) if hero != null else null
	return ability != null and ability.kind == &"ultimate"


## A unit is about to act. `duration` is the time before the effect; 0 = no animation.
func begin_cast(_player: int, _ability_id: StringName, _target: Vector2i, _duration: float) -> void:
	pass


func end_cast() -> void:
	pass


## `from` is where the blow came from, NO_TILE if from nowhere. `power` goes from 0 to about 1.5.
func show_hit(_player: int, _duration: float, _from: Vector2i = NO_TILE, _power: float = 0.0) -> void:
	pass


## Strength from 0 to about 1.5.
func shake(_strength: float, _duration: float) -> void:
	pass


## Stops everything on the board, for the instant of a blow.
func hold(_still: bool) -> void:
	pass


## The camera comes near this unit, and what flies slows down.
func close_up(_player: int, _duration: float, _slow: float) -> void:
	pass


func end_close_up(_duration: float) -> void:
	pass


## Walking or dashing: the unit faces where it goes. Pushed: it doesn't.
func begin_move(_player: int, _to: Vector2i, _kind: HeroModel.Move) -> void:
	pass


## A comet falls on this tile.
func begin_strike(_tile: Vector2i, _duration: float) -> void:
	pass


## The hero is presented before the match. Stays until the next one, or end_entrance().
func begin_entrance(_player: int, _duration: float) -> void:
	pass


func end_entrance(_duration: float) -> void:
	pass


## The camera goes to the winner of the match, and stays there.
func begin_victory(_player: int, _duration: float) -> void:
	pass


## A barrel is gone.
func begin_explosion(_tile: Vector2i, _duration: float) -> void:
	pass


## A pillar tips over, on these tiles. It lands after `duration`.
func begin_fall(_tile: Vector2i, _direction: Vector2i, _tiles: Array[Vector2i], _duration: float) -> void:
	pass


## A slab falls into the hole.
func begin_crumble(_tile: Vector2i, _duration: float) -> void:
	pass


## The trap on this tile goes off.
func begin_spear_back(_player: int, _from: Vector2i, _duration: float) -> void:
	pass


func begin_trap(_tile: Vector2i, _duration: float) -> void:
	pass


## The unit jumps: it goes up, then down, while its tile changes.
func begin_jump(_player: int, _duration: float) -> void:
	pass


## The traps this window may show.
func visible_traps() -> Array[Dictionary]:
	return shown.board.traps.filter(func(trap: Dictionary) -> bool: return viewer in [-1, trap["owner"]])


## The unit falls. It fades afterwards, through `unit_alpha`.
func begin_death(_player: int, _duration: float) -> void:
	pass


## Pixel just over the head of a unit standing on this tile.
func _above(tile: Vector2) -> Vector2:
	return center_of(tile)


## Text that rises and fades above a unit. Doesn't block anything.
func float_text(player: int, text: String, color: Color, duration: float, font_size: int = 20) -> void:
	float_text_at(unit_tiles[player], text, color, duration, font_size)


func float_text_at(tile: Vector2, text: String, color: Color, duration: float, font_size: int = 20) -> void:
	if duration <= 0.0:
		return
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.position = _above(tile) - Vector2(label.get_minimum_size().x * 0.5, FLOAT_RISE)
	var tween: Tween = label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - FLOAT_RISE, duration)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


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


func _draw_health(player: int, bar: Rect2) -> void:
	var unit: UnitState = shown.units[player]
	var alpha: float = unit_alpha[player]
	draw_rect(bar.grow(1.0), Color(Color.BLACK, alpha))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * unit.hp / unit.max_hp, bar.size.y)), Color(Palette.HP, alpha))
	if unit.class_id == &"morgrave":
		_draw_thirst(unit.thirst, Vector2(bar.end.x + 9.0, bar.get_center().y), alpha)


## What his sword has drunk: both players read it beside his HP.
func _draw_thirst(thirst: int, at: Vector2, alpha: float) -> void:
	for i: int in THIRST_MAX:
		var drop: Vector2 = at + Vector2(i * 11.0, 0)
		draw_circle(drop, 5.0, Color(Color.BLACK, alpha))
		draw_circle(drop, 3.6, Color(THIRST if i < thirst else Color("4a3038"), alpha))


func _draw_name(player: int, at: Vector2) -> void:
	_text(at, EventText.player_name(player), NAME_SIZE, Color(Palette.PLAYERS[player].lightened(0.35), unit_alpha[player]))


## HP of an ice wall, over its turns left.
func _draw_wall_state(tile: Vector2i, at: Vector2) -> void:
	_text(at, str(shown.board.walls[tile]["hp"]), 15, Palette.SHIELD.lightened(0.5))
	_dots(at + Vector2(0, 12), shown.board.walls[tile]["timer"], Palette.PLAYERS[shown.board.walls[tile]["owner"]])


## HP of a pillar, once it has been hit.
func _draw_pillar_state(tile: Vector2i, at: Vector2) -> void:
	var hp: int = shown.board.props[tile]["hp"] if shown.board.is_pillar(tile) else 0
	if hp > 0 and hp < shown.board.map.props.get(tile, {}).get("hp", 0):
		_text(at, str(hp), 15, Palette.TEXT)


## Turns left of the shadows and of the smoke.
func _draw_turns_left() -> void:
	for unit: UnitState in shown.units:
		if unit.has_shadow():
			_dots(center_of(Vector2(unit.shadow)) + Vector2(0, 8), unit.shadow_timer, Palette.PLAYERS[unit.player])
		var smoke: Array[Vector2i] = []
		for tile: Vector2i in BoardState.sorted(shown.board.smoke):
			if shown.board.smoke[tile]["owner"] == unit.player:
				smoke.append(tile)
		if not smoke.is_empty():
			_dots(center_of(Vector2(smoke.back())), shown.board.smoke[smoke[0]]["timer"], Palette.PLAYERS[unit.player])


## One dot per turn left, in the color of the owner.
func _dots(at: Vector2, count: int, color: Color) -> void:
	for i: int in count:
		var point: Vector2 = at + Vector2((i - (count - 1) * 0.5) * 9.0, 0)
		draw_circle(point, 4.5, Color.BLACK)
		draw_circle(point, 3.0, color.lightened(0.2))


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: Vector2 = at + Vector2(-text_size.x * 0.5, font.get_ascent(font_size) - text_size.y * 0.5)
	if color.v > 0.5:
		draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(Color.BLACK, color.a))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
