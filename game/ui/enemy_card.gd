class_name EnemyCard
extends Control
## Shown beside the other hero while the mouse is over it: HP, shield, AP and MP.

const SIZE: Vector2 = Vector2(196, 96)
const PADDING: float = 10.0
## Height of one more line, for each bonus.
const LINE: float = 17.0
## From the feet of the hero to the card.
const OFFSET: Vector2 = Vector2(46.0, -96.0)

var engine: GameEngine

var _unit: UnitState
var _ap: int
var _mp: int
var _now: bool
var _boons: Array = []


func _init() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## `feet` is the pixel of the hero, `area` where the card must stay.
func show_unit(shown: MatchState, unit: UnitState, feet: Vector2, area: Rect2) -> void:
	_unit = unit
	_now = shown.active_player == unit.player and shown.phase == MatchState.Phase.TURN
	_ap = shown.ap if _now else engine.ap_next_turn(unit)
	_mp = shown.move_left if _now else engine.move_next_turn(unit)
	_boons = shown.boons[unit.player]
	size = SIZE + Vector2(0, LINE * _boons.size())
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
	draw_style_box(LaunchTheme.box(Color(Palette.PANEL, 0.95), color, 0.0, 7), Rect2(Vector2.ZERO, size))
	var inner: float = SIZE.x - PADDING * 2.0
	_text("%s · %s" % [EventText.player_name(_unit.player), engine.class_of(_unit).display_name], 20.0, inner, 14, color.lightened(0.3))
	BattleColumn.draw_hp(self, Rect2(PADDING, 27.0, inner, 17.0), _unit)
	_text("%d / %d" % [_unit.hp, _unit.max_hp], 40.0, inner, 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	BattleColumn.draw_shield(self, Vector2(PADDING, 52.0), _unit.shield)
	_text(tr("UI_AP") % _ap, 65.0, inner * 0.62, 16, Palette.AP, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(tr("UI_MP") % _mp, 65.0, inner, 16, Palette.MP, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(tr("UI_THIS_TURN" if _now else "UI_NEXT_TURN"), 85.0, inner, 12, Palette.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	for i: int in _boons.size():
		_text(BattleColumn.BOON_MARK + EventText.boon(_boons[i]), 85.0 + LINE * (i + 1), inner, 13, LaunchTheme.GOLD)


func _text(text: String, y: float, width: float, font_size: int, color: Color, side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(), Vector2(PADDING, y), text, side, width, font_size, color)
