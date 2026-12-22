class_name BoardDisplay
extends Control
## What every view of the board has in common: graybox or 3D.
## EventPlayer keeps `shown`, `unit_tiles` and `unit_alpha` up to date; the view draws them.

signal tile_clicked(tile: Vector2i)
signal tile_hovered(tile: Vector2i)

const NO_TILE: Vector2i = UnitState.NO_POS
const FLOAT_RISE: float = 32.0
const STATUS_ICE: Color = Color("4fb4f0")
## A shape and a color each, drawn beside the HP bar.
const STATUS_MARKS: Dictionary[String, Color] = {
	"power": Color("ff9a3c"), "haste": Color("7be07b"), "energy": Color("ffd84a"), "slow": Color("6aa8ff"),
}
const NAME_SIZE: int = 15
## Same as "thirst_max" in rules.json: a test checks it.
const THIRST_MAX: int = 3
const THIRST: Color = Color("ff3b4f")
## A text that pops starts this much bigger, then settles.
const POP: float = 1.9
## Sideways step between two floating texts, in pixels.
const FLOAT_DRIFT: float = 9.0
## Floating texts start this much higher than before, over the name of the hero.
## From the head point to the top of the name drawn over the health bar.
const FLOAT_ABOVE_NAME: float = 30.0
## How strong the gold glow at the edges of the screen is, at its brightest.
const GLOW: float = 0.5

var shown: MatchState
## The classes of the match, to know the shape of a spell. Optional.
var classes: Dictionary[StringName, ClassDef] = {}
## The kinds of shard, to say what one under the mouse does. Optional.
var shard_defs: Array[ShardDef] = []
## The player who looks at the board, -1 for both: hidden traps are only shown to their owner.
var viewer: int = -1
var highlights: BoardHighlights = BoardHighlights.new()
## Where the HP and statuses of each hero were drawn last.
var _status_spots: Array[Rect2] = [Rect2(), Rect2()]
var hovered: Vector2i = NO_TILE
## Position (in tiles) and opacity per unit, animated by EventPlayer.
var unit_tiles: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var unit_alpha: Array[float] = [1.0, 1.0]
var _glow: TextureRect
var _glowing: Tween


## Side of the next floating text.
var _drift: float = 0.0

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
## Over the name of the hero: where a speech bubble points (MatchChat).
func head_of(player: int) -> Vector2:
	return _above(unit_tiles[player]) - Vector2(0, 30)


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


func begin_trap(_tile: Vector2i, _player: int, _duration: float) -> void:
	pass


## The unit jumps: it goes up, then down, while its tile changes. The farther, the higher.
func begin_jump(_player: int, _duration: float, _tiles: int) -> void:
	pass


## Thrown (or pulled) from `from` to `to`, which may be the same tile if something was in the way.
func begin_push(_player: int, _from: Vector2i, _to: Vector2i, _duration: float) -> void:
	pass


## Both heroes on the board turn to each other.
func face_foes() -> void:
	pass


## The winner of a round is glad, a moment.
func show_round_won(_player: int, _duration: float) -> void:
	pass


## The unit lands after the jump of this spell: what the spell does there.
func show_landing(_player: int, _ability_id: StringName, _duration: float) -> void:
	pass


## The dash of this spell went through `target`: the cut opens on them, once the caster is behind.
func show_cut(_player: int, _target: int, _ability_id: StringName, _duration: float) -> void:
	pass


## The leap of an ultimate: high up, then crashing down at the end of the duration.
func begin_leap(_player: int, _duration: float) -> void:
	pass


## A critical hit lands on this unit: the edges of the screen glow. The 3D view adds its own.
func show_critical(_player: int, duration: float) -> void:
	glow_edges(Palette.CRITICAL, duration)


## A pushed unit hits an obstacle, on the side `way` (zero if unknown).
func show_collision(_player: int, _way: Vector2i, _duration: float) -> void:
	pass


## A pushed unit stops at the edge of a chasm, on the side `way` (zero if unknown).
func show_brink(_player: int, _way: Vector2i, _duration: float) -> void:
	pass


## A shard of this type lands on this tile.
func show_shard_landed(_tile: Vector2i, _type: StringName, _duration: float) -> void:
	pass


## A unit takes a shard of this type.
func show_shard_taken(_player: int, _type: StringName, _duration: float) -> void:
	pass


## The edges of the screen light up, then fade. Softer with "Reduce motion".
func glow_edges(color: Color, duration: float) -> void:
	if duration <= 0.0:
		return
	if _glow == null:
		var fill: GradientTexture2D = GradientTexture2D.new()
		fill.fill = GradientTexture2D.FILL_RADIAL
		fill.fill_from = Vector2(0.5, 0.5)
		fill.fill_to = Vector2(1.15, 0.5)
		fill.gradient = Gradient.new()
		fill.gradient.offsets = PackedFloat32Array([0.55, 1.0])
		fill.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE])
		_glow = TextureRect.new()
		_glow.texture = fill
		_glow.stretch_mode = TextureRect.STRETCH_SCALE
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_glow.material = CanvasItemMaterial.new()
		(_glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		add_child(_glow)
	if _glowing != null:
		_glowing.kill()
	var top: float = GLOW * (0.5 if GameSettings.reduce_motion else 1.0)
	_glow.modulate = Color(color, top)
	_glowing = _glow.create_tween()
	_glowing.tween_property(_glow, "modulate:a", 0.0, duration).set_ease(Tween.EASE_IN)


## The traps this window may show.
func visible_traps() -> Array[Dictionary]:
	return shown.board.traps.filter(func(trap: Dictionary) -> bool: return viewer in [-1, trap["owner"]])


## The unit falls. It fades afterwards, through `unit_alpha`.
## A new turn: what is left on the ground fades a step (3D only).
func begin_turn(_player: int) -> void:
	pass


func begin_death(_player: int, _duration: float) -> void:
	pass


## Pixel just over the head of a unit standing on this tile.
func _above(tile: Vector2) -> Vector2:
	return center_of(tile)


## Where text rising over a unit starts: over its name, and over any name stacked above it.
func _float_from(tile: Vector2) -> Vector2:
	return _above(tile)


## Text that rises and fades above a unit. Doesn't block anything.
## `pop`: it starts bigger and settles, for what must be seen first (not with "Reduce motion").
## `pop_size`: how much bigger it starts.
func float_text(player: int, text: String, color: Color, duration: float, font_size: int = 20, pop: bool = false, pop_size: float = POP) -> void:
	float_text_at(unit_tiles[player], text, color, duration, font_size, pop, pop_size)


func float_text_at(tile: Vector2, text: String, color: Color, duration: float, font_size: int = 20, pop: bool = false, pop_size: float = POP) -> void:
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
	# Each a little to the side of the last one, so two in a row don't cover each other.
	_drift = -_drift if _drift != 0.0 else FLOAT_DRIFT
	# Above the name, not on it.
	# Its bottom just over the top of the name (seen on Earthbreaker: "-6 PA" covered the name).
	label.position = _float_from(tile) - Vector2(label.get_minimum_size().x * 0.5 - _drift, FLOAT_ABOVE_NAME + label.get_minimum_size().y)
	var tween: Tween = label.create_tween().set_parallel()
	if pop and not GameSettings.reduce_motion:
		# It grows upward, away from the name.
		label.pivot_offset = label.get_minimum_size() * Vector2(0.5, 1.0)
		label.scale = Vector2.ONE * pop_size
		tween.tween_property(label, "scale", Vector2.ONE, duration * 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Fast first, then it slows and hangs before it goes.
	tween.tween_property(label, "position:y", label.position.y - FLOAT_RISE, duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:x", label.position.x + _drift * 0.6, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55).set_ease(Tween.EASE_IN)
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
	var left: float = _draw_statuses(unit, Vector2(bar.position.x - 9.0, bar.get_center().y), alpha)
	# The mouse over the bar or the shapes says what each one does.
	_status_spots[player] = Rect2(left - 6.0, bar.position.y - 8.0, bar.end.x - left + 6.0, bar.size.y + 16.0)


## Buffs and slow beside the HP, leftward, a shape each (chill and root show as ice on the hero).
func _draw_statuses(unit: UnitState, at: Vector2, alpha: float) -> float:
	if not _ice_on_heroes():
		var ice: int = 3 if unit.root > 0 else unit.chill
		for i: int in mini(ice, 3):
			_shape([at + Vector2(0, -4), at + Vector2(3, 0), at + Vector2(0, 4), at + Vector2(-3, 0)], Color(STATUS_ICE, alpha), Color(Color.BLACK, alpha))
			at.x -= 8.0
		if ice > 0:
			at.x -= 5.0
	for status: String in STATUS_MARKS:
		if unit.get(status) <= 0:
			continue
		var color: Color = Color(STATUS_MARKS[status], alpha)
		var dark: Color = Color(Color.BLACK, alpha)
		match status:
			"power":
				_shape([at + Vector2(0, -5), at + Vector2(5, 4), at + Vector2(-5, 4)], color, dark)
			"slow":
				_shape([at + Vector2(-5, -4), at + Vector2(5, -4), at + Vector2(0, 5)], color, dark)
			"energy":
				_shape([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)], color, dark)
			"haste":
				for step: float in [-3.0, 2.0]:
					_shape([at + Vector2(step - 2, -5), at + Vector2(step + 3, 0), at + Vector2(step - 2, 5)], color, dark)
		at.x -= 13.0
	return at.x + 13.0


## What the statuses of the hero, or the shard, under the mouse do.
func _get_tooltip(at: Vector2) -> String:
	if shown == null:
		return ""
	for player: int in _status_spots.size():
		if _status_spots[player].has_point(at):
			return status_text(shown.units[player])
	var tile: Vector2i = tile_at(at)
	if shown.board.shards.has(tile):
		return shard_text(shown.board.shards[tile], shard_defs)
	var beam: Dictionary = shown.board.beam
	if not beam.is_empty() and beam["pos"] == tile:
		return TranslationServer.translate("UI_SHARD_LANDS") % [
			TranslationServer.translate("SHARD_%s" % beam["type"]), shown.round_turn + 1]
	return ""


## What taking this shard gives, and how to take it.
static func shard_text(shard: Dictionary, defs: Array[ShardDef]) -> String:
	var type: String = shard["type"]
	var title: String = TranslationServer.translate("SHARD_%s" % type)
	if shard["greater"]:
		title = TranslationServer.translate("SHARD_TIP_GREATER") % title
	var lines: PackedStringArray = [title]
	for def: ShardDef in defs:
		if def.id == StringName(type):
			lines.append(TranslationServer.translate("SHARD_TIP_" + type) % def.amount(shard["greater"]))
	lines.append(TranslationServer.translate("SHARD_TIP_TAKE"))
	return "\n".join(lines)


static func status_text(unit: UnitState) -> String:
	var lines: PackedStringArray = []
	if unit.root > 0:
		lines.append(TranslationServer.translate("STATUS_TIP_root"))
	elif unit.chill > 0:
		lines.append(TranslationServer.translate("STATUS_TIP_chill") % unit.chill)
	for status: String in STATUS_MARKS:
		if unit.get(status) > 0:
			lines.append(TranslationServer.translate("STATUS_TIP_" + status) % unit.get(status))
	return "
".join(lines)


## The 3D view shows chill and root as ice crystals on the hero; the other views beside its HP.
func _ice_on_heroes() -> bool:
	return false


func _shape(points: Array, color: Color, outline: Color) -> void:
	var shape: PackedVector2Array = PackedVector2Array(points)
	draw_colored_polygon(shape, color)
	shape.append(shape[0])
	draw_polyline(shape, outline, 1.5, true)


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
