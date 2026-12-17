class_name EnemyCard
extends Control
## Shown beside the other hero while the mouse is over it: HP, shield, AP and MP, then its bonuses and statuses.

const SIZE: Vector2 = Vector2(196, 96)
const PADDING: float = 10.0
## Height of one more line, for each bonus.
const LINE: float = 17.0
## From the feet of the hero to the card.
const OFFSET: Vector2 = Vector2(46.0, -96.0)

var engine: GameEngine

var _plate: Relief = Relief.create({"corner": 11.0, "rim": 3.0, "bevel": 4.0, "face": Color("232b3f")})
var _gauge: Gauge = Gauge.create(13)
var _unit: UnitState
var _ap: int
var _mp: int
var _now: bool
var _boons: Array = []
## [text, color] of each status: shards and spells (Power, Haste...), and ice.
var _statuses: Array = []


func _init() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	add_child(_gauge)
	_gauge.position = Vector2(PADDING, 26.0)
	_gauge.size = Vector2(SIZE.x - PADDING * 2.0, 19.0)
	hide()


## `feet` is the pixel of the hero, `area` where the card must stay.
func show_unit(shown: MatchState, unit: UnitState, feet: Vector2, area: Rect2) -> void:
	_unit = unit
	_now = shown.active_player == unit.player and shown.phase == MatchState.Phase.TURN
	_ap = shown.ap if _now else engine.ap_next_turn(unit)
	_mp = shown.move_left if _now else engine.move_next_turn(unit)
	_boons = shown.boons[unit.player]
	_statuses = statuses_of(unit)
	size = SIZE + Vector2(0, LINE * (_boons.size() + _statuses.size()))
	_plate.cover(Rect2(Vector2.ZERO, size))
	_plate.change({"metal": Relief.GOLD.lerp(Palette.PLAYERS[unit.player], 0.6)})
	_gauge.show_hp(unit, true)
	var at: Vector2 = feet + OFFSET
	if at.x + SIZE.x > area.end.x:
		at.x = feet.x - OFFSET.x - SIZE.x
	position = at.clamp(area.position, area.end - size)
	show()
	queue_redraw()


func _draw() -> void:
	if _unit == null:
		return
	var color: Color = Palette.PLAYERS[_unit.player]
	var inner: float = SIZE.x - PADDING * 2.0
	_text("%s · %s" % [EventText.player_name(_unit.player), "%s (%s)" % [engine.class_of(_unit).display_name, EventText.style_name(engine.class_of(_unit))]], 20.0, inner, 14, color.lightened(0.3))
	BattleColumn.draw_shield(self, Vector2(PADDING, 52.0), _unit.shield)
	_text(tr("UI_AP") % _ap, 65.0, inner * 0.62, 16, Palette.AP, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(tr("UI_MP") % _mp, 65.0, inner, 16, Palette.MP, HORIZONTAL_ALIGNMENT_RIGHT)
	var font: Font = get_theme_default_font()
	Relief.draw_star(self, Vector2(PADDING + inner * 0.62 - font.get_string_size(tr("UI_AP") % _ap, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x - 10.0, 59.0), 6.5, Palette.AP)
	Relief.draw_diamond(self, Vector2(PADDING + inner - font.get_string_size(tr("UI_MP") % _mp, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x - 11.0, 59.0), 7.0, Palette.MP)
	_text(tr("UI_THIS_TURN" if _now else "UI_NEXT_TURN"), 85.0, inner, 12, Palette.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	for i: int in _boons.size():
		_text(BattleColumn.BOON_MARK + EventText.boon(_boons[i]), 85.0 + LINE * (i + 1), inner, 13, LaunchTheme.GOLD)
	for i: int in _statuses.size():
		_text(_statuses[i][0], 85.0 + LINE * (_boons.size() + i + 1), inner, 13, _statuses[i][1])


static func statuses_of(unit: UnitState) -> Array:
	var lines: Array = []
	if unit.root > 0:
		lines.append([TranslationServer.translate("STATUS_root") % unit.root, Palette.SHIELD.lightened(0.4)])
	elif unit.chill > 0:
		lines.append([TranslationServer.translate("STATUS_chill") % unit.chill, Palette.SHIELD.lightened(0.4)])
	for status: String in BoardDisplay.STATUS_MARKS:
		if unit.get(status) > 0:
			lines.append([TranslationServer.translate("STATUS_" + status) % unit.get(status), BoardDisplay.STATUS_MARKS[status]])
	if unit.next_basic_bonus > 0:
		lines.append([TranslationServer.translate("STATUS_next_basic_bonus") % unit.next_basic_bonus, BoardDisplay.STATUS_MARKS["power"]])
	return lines


func _text(text: String, y: float, width: float, font_size: int, color: Color, side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(), Vector2(PADDING, y), text, side, width, font_size, color)
