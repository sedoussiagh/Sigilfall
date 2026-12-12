class_name PlayerPanel
extends Control
## Everything public about one player: HP, shield, stacks, ultimate, statuses, cooldowns.

const PADDING: float = 14.0
const STATUSES: Array[String] = ["slow", "root", "power", "haste", "next_basic_bonus"]

var player: int
var state: MatchState
var engine: GameEngine

var _y: float


func update(shown: MatchState) -> void:
	state = shown
	queue_redraw()


func _draw() -> void:
	if state == null:
		return
	var unit: UnitState = state.units[player]
	var color: Color = Palette.PLAYERS[player]
	var active: bool = state.active_player == player
	draw_rect(Rect2(Vector2.ZERO, size), Palette.PANEL_ACTIVE if active else Palette.PANEL)
	if active:
		draw_rect(Rect2(Vector2.ZERO, size), color, false, 3.0)
	_y = 32.0
	_draw_shape(Vector2(PADDING + 9.0, _y - 7.0), color)
	_line("%s · %s" % [EventText.player_name(player), engine.class_of(unit).display_name], 20, Palette.TEXT, 28.0)
	_bar(unit, color)
	var hp_text: String = tr("UI_HP") % [unit.hp, unit.max_hp]
	if unit.shield > 0:
		hp_text += "   " + tr("UI_SHIELD") % unit.shield
	_line(hp_text, 17, Palette.SHIELD if unit.shield > 0 else Palette.TEXT)
	_pips(unit.sigil_stacks, engine.rules.max_sigil_stacks)
	_line(tr("UI_STACKS") % unit.sigil_stacks, 15, Palette.SIGIL, 72.0)
	_segments(unit.ult_charge, engine.rules.ult_threshold)
	_line(tr("UI_ULT") % [unit.ult_charge, engine.rules.ult_threshold], 15, Palette.TEXT_DIM)
	for status: String in STATUSES:
		if unit.get(status) > 0:
			_line(EventText.status(status, unit.get(status)), 15, Palette.RANGE)
	for ability: AbilityDef in engine.class_of(unit).abilities:
		if unit.cooldowns[ability.id] > 0:
			var ability_name: String = EventText.ability_name(unit.class_id, ability.id)
			_line(tr("UI_COOLDOWN") % [ability_name, unit.cooldowns[ability.id]], 14, Palette.TEXT_DIM)


func _line(text: String, font_size: int, color: Color, indent: float = 0.0) -> void:
	draw_string(get_theme_default_font(), Vector2(PADDING + indent, _y), text, HORIZONTAL_ALIGNMENT_LEFT,
		size.x - PADDING * 2.0 - indent, font_size, color)
	_y += font_size + 8.0


func _draw_shape(point: Vector2, color: Color) -> void:
	if player == 0:
		draw_circle(point, 9.0, color)
	else:
		draw_rect(Rect2(point - Vector2.ONE * 8.0, Vector2.ONE * 16.0), color)


func _bar(unit: UnitState, color: Color) -> void:
	var rect: Rect2 = Rect2(PADDING, _y - 12.0, size.x - PADDING * 2.0, 14.0)
	draw_rect(rect, Color.BLACK)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * unit.hp / unit.max_hp, rect.size.y)), color)
	_y += 22.0


func _pips(count: int, total: int) -> void:
	for i: int in total:
		var point: Vector2 = Vector2(PADDING + 9.0 + i * 22.0, _y - 5.0)
		var shape: PackedVector2Array = [
			point + Vector2(0, -8), point + Vector2(8, 0), point + Vector2(0, 8), point + Vector2(-8, 0)]
		draw_colored_polygon(shape, Palette.SIGIL if i < count else Palette.BACKGROUND)


func _segments(count: int, total: int) -> void:
	var width: float = (size.x - PADDING * 2.0) / total
	for i: int in total:
		draw_rect(Rect2(PADDING + i * width, _y - 10.0, width - 4.0, 9.0),
			Palette.RANGE if i < count else Palette.BACKGROUND)
	_y += 18.0
