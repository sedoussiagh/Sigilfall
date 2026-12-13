class_name TopBar
extends Control
## Top of the match: a medallion with the time, the round and the turn; on each side, a plate per player with
## the rounds won. Under them, what happens now and what comes next.

const HEIGHT: float = 100.0
const RADIUS: float = 45.0
const CENTER_Y: float = 49.0
const PLATE: Vector2 = Vector2(270.0, 42.0)
const RIBBON: Vector2 = Vector2(316.0, 24.0)

## Rounds to win the match.
var rounds_to_win: int = 2
## Shown in the medallion when there is no clock.
var no_clock: String = ""

var _shown: MatchState
var _classes: Array[String] = ["", ""]
var _status: String
var _notice: String
var _notice_color: Color = Palette.SIGIL
## Seconds left, or -1 without a clock.
var _seconds: float = -1.0
## What is left of the time, from 0 to 1.
var _share: float = 1.0
var _plates: Array[Relief] = []
var _ribbons: Array[Relief] = []
var _medal: Relief
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in 2:
		_ribbons.append(Relief.create({
			"corner": 8.0, "rim": 1.5, "bevel": 3.0, "depth": -1.0, "face": Color("1d2437"), "metal": Relief.IRON}))
		add_child(_ribbons[i])
	for i: int in 2:
		_plates.append(Relief.create({"corner": 12.0, "rim": 3.5, "rivet": 2.2}))
		add_child(_plates[i])
	_medal = Relief.create({"is_disc": true, "rim": 6.0, "bevel": 9.0, "depth": -1.0, "face": Color("222c45")})
	add_child(_medal)


## `area` is the part of the screen left to the board.
func arrange(area: Rect2) -> void:
	position = Vector2(area.position.x, 0.0)
	size = Vector2(area.size.x, HEIGHT)
	_medal.cover(Rect2(_middle() - RADIUS, CENTER_Y - RADIUS, RADIUS * 2.0, RADIUS * 2.0))
	for i: int in 2:
		_plates[i].cover(_plate_area(i))
		_ribbons[i].cover(_ribbon_area(i))
	queue_redraw()


func show_match(shown: MatchState, classes: Array[String], notice: String, notice_color: Color) -> void:
	_shown = shown
	_classes = classes
	_notice = notice
	_notice_color = notice_color
	for player: int in 2:
		var active: bool = shown.active_player == player
		var color: Color = Palette.PLAYERS[player]
		_plates[player].change({
			"face": Relief.STONE.lerp(color, 0.28) if active else Relief.SUNK.lightened(0.06),
			"metal": Relief.GOLD if active else Relief.IRON.darkened(0.2),
			"glow": Color(color, 0.85) if active else Color.TRANSPARENT})
	_ribbons[1].visible = notice != ""
	queue_redraw()


func set_status(text: String) -> void:
	if text != _status:
		_status = text
		queue_redraw()


func show_clock(seconds: float, share: float) -> void:
	_seconds = seconds
	_share = clampf(share, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta


func _middle() -> float:
	return roundf(size.x * 0.5)


## The medallion covers the inner end of the plates and of the ribbons.
func _plate_area(player: int) -> Rect2:
	return Rect2(_middle() - PLATE.x - 28.0 if player == 0 else _middle() + 28.0, 8.0, PLATE.x, PLATE.y)


func _ribbon_area(side: int) -> Rect2:
	return Rect2(_middle() - RIBBON.x - 22.0 if side == 0 else _middle() + 22.0, 52.0, RIBBON.x, RIBBON.y)


func _draw() -> void:
	if _shown == null:
		return
	for player: int in 2:
		_draw_player(player)
	var left: Rect2 = _ribbon_area(0)
	var color: Color = Palette.PLAYERS[_shown.active_player].lightened(0.35)
	Relief.write(self, _status, left.position + Vector2(8, 17), left.size.x - 38.0, 13, color)
	if _notice != "":
		var right: Rect2 = _ribbon_area(1)
		Relief.draw_gem(self, right.position + Vector2(42, 12), 5.0, _notice_color)
		Relief.write(self, _notice, right.position + Vector2(53, 17), right.size.x - 60.0, 13, _notice_color.lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT)
	_draw_medal()


## Name on the outer side, rounds won next to the medallion.
func _draw_player(player: int) -> void:
	var area: Rect2 = _plate_area(player)
	var active: bool = _shown.active_player == player
	var color: Color = Palette.PLAYERS[player].lightened(0.35)
	if not active:
		color = color.lerp(Palette.TEXT_DIM, 0.45)
	var side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if player == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	var room: float = area.size.x - 100.0
	var x: float = area.position.x + 20.0 if player == 0 else area.end.x - 20.0 - room
	# A long name, like the computer's with its level, gets smaller instead of being cut.
	var player_name: String = EventText.player_name(player)
	var font_size: int = 17
	while font_size > 12 and get_theme_default_font().get_string_size(player_name, side, -1, font_size).x > room:
		font_size -= 1
	Relief.write(self, player_name, Vector2(x, area.position.y + 21.0), room, font_size, color, side)
	Relief.write(self, _classes[player], Vector2(x, area.position.y + 34.0), room, 11, Palette.TEXT if active else Palette.TEXT_DIM, side)
	for i: int in rounds_to_win:
		var away: float = 38.0 + 22.0 * i
		var at: Vector2 = Vector2(area.end.x - away if player == 0 else area.position.x + away, area.get_center().y)
		Relief.draw_gem(self, at, 8.0, Color("ffc23d"), i < _shown.score[player])


func _draw_medal() -> void:
	var center: Vector2 = Vector2(_middle(), CENTER_Y)
	var ring: float = RADIUS - 10.0
	var left: float = center.x - RADIUS
	var width: float = RADIUS * 2.0
	draw_arc(center, ring, 0.0, TAU, 64, Color(0.02, 0.03, 0.05, 0.9), 4.0, true)
	Relief.write(self, tr("UI_ROUND") % _shown.round_index, Vector2(left, center.y - 15.0), width, 11, Palette.TEXT_DIM)
	if _seconds < 0.0:
		Relief.write(self, tr("UI_TURN") % _shown.round_turn, Vector2(left, center.y + 6.0), width, 17, LaunchTheme.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true)
		Relief.write(self, no_clock, Vector2(left, center.y + 21.0), width, 9, Palette.TEXT_DIM)
		return
	var low: bool = _seconds <= Hud.LOW_TIME
	var color: Color = Palette.DANGER if low else LaunchTheme.GOLD.lightened(0.1)
	if _share > 0.0:
		var end: float = -PI * 0.5 + TAU * _share
		draw_arc(center, ring, -PI * 0.5, end, 64, color, 3.0, true)
		Relief.draw_gem(self, center + Vector2.from_angle(end) * ring, 3.6, color.lightened(0.2))
	var beat: float = 0.5 + 0.5 * sin(_time * 8.0) if low else 0.0
	var number: Color = color.lightened(0.4 * beat) if low else LaunchTheme.IVORY
	Relief.write(self, str(ceili(_seconds)), Vector2(left, center.y + 11.0), width, 27, number, HORIZONTAL_ALIGNMENT_CENTER, true)
	Relief.write(self, tr("UI_TURN") % _shown.round_turn, Vector2(left, center.y + 25.0), width, 12, Palette.TEXT)
