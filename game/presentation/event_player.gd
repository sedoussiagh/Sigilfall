class_name EventPlayer
extends Node
## Shows events one by one. Updates the board's copy of the state as it goes.

signal shown_changed
signal logged(text: String)

const STEP: float = 0.09
const HIT: float = 0.35
const FLOAT: float = 0.9
const BANNER: float = 1.4

var board: BoardView
var banner: Label
## 1 = normal, smaller = faster, 0 = no animation.
var time_scale: float = 1.0
var is_playing: bool = false


func play(events: Array[GameEvent], final_state: MatchState) -> void:
	is_playing = true
	for event: GameEvent in events:
		var line: String = EventText.describe(event, board.shown)
		if line != "":
			logged.emit(line)
		await _show(event)
		shown_changed.emit()
		board.queue_redraw()
	board.show_state(final_state)
	is_playing = false


func _show(event: GameEvent) -> void:
	var data: Dictionary = event.data
	var unit: UnitState = board.shown.units[data["player"]] if data.has("player") else null
	match event.type:
		&"UnitSpawned":
			unit.pos = data["tile"]
			board.unit_points[unit.player] = board.center_of(unit.pos)
			board.shown.active_player = 1 - unit.player
		&"TurnStarted":
			board.shown.phase = MatchState.Phase.TURN
			board.shown.active_player = unit.player
			board.shown.round_turn = data["round_turn"]
		&"UnitMoved":
			for tile: Vector2i in data["path"]:
				await _slide(unit, tile, STEP * (2.0 if data["dash"] else 1.0))
		&"UnitPushed":
			await _slide(unit, data["to"], STEP * 2.0)
		&"AbilityCast":
			if data["target"] != data["from"]:
				board.attack_line = [board.center_of(data["from"]), board.center_of(data["target"])]
				board.queue_redraw()
				await _wait(HIT)
				board.attack_line = []
		&"DamageDealt", &"SigilBurned":
			unit.hp = data["hp"]
			unit.shield = data.get("shield", unit.shield)
			board.float_text(unit.player, "-%d" % data["amount"], Palette.DANGER, FLOAT * time_scale)
			await _wait(HIT)
		&"Healed":
			unit.hp = data["hp"]
			board.float_text(unit.player, "+%d" % data["amount"], Palette.HEAL, FLOAT * time_scale)
			await _wait(HIT)
		&"ShieldGained":
			unit.shield = data["shield"]
			await _wait(HIT * 0.5)
		&"ShieldBroken", &"ShieldExpired":
			unit.clear_shield()
		&"UltCharged":
			unit.ult_charge = data["charge"]
		&"SigilStackGained":
			unit.sigil_stacks = data["stacks"]
		&"StatusApplied":
			var text: String = EventText.status(data["status"], data["amount"])
			board.float_text(unit.player, text, Palette.RANGE, FLOAT * time_scale)
			await _wait(HIT * 0.5)
		&"ShardBeam":
			board.shown.board.beam = {"pos": data["tile"], "type": data["type"]}
			await _wait(HIT)
		&"ShardSpawned":
			board.shown.board.beam = {}
			board.shown.board.shards[data["tile"]] = {"type": String(data["type"]), "greater": data["greater"]}
			await _wait(HIT)
		&"ShardCollected":
			board.shown.board.shards.erase(data["tile"])
			await _wait(HIT * 0.5)
		&"UnitEliminated":
			await _fade(unit.player)
		&"RoundEnded":
			board.shown.score.assign(data["score"])
			shown_changed.emit()
			await _show_banner(tr("UI_ROUND_WON") % EventText.player_name(data["winner"]))


func _slide(unit: UnitState, tile: Vector2i, duration: float) -> void:
	var player: int = unit.player
	var to: Vector2 = board.center_of(tile)
	if time_scale > 0.0 and to != board.unit_points[player]:
		var tween: Tween = create_tween()
		tween.tween_method(_set_point.bind(player), board.unit_points[player], to, duration * time_scale)
		await tween.finished
	_set_point(to, player)
	unit.pos = tile


func _set_point(point: Vector2, player: int) -> void:
	board.unit_points[player] = point
	board.queue_redraw()


func _fade(player: int) -> void:
	if time_scale > 0.0:
		var tween: Tween = create_tween()
		tween.tween_method(_set_alpha.bind(player), 1.0, 0.0, HIT * 2.0 * time_scale)
		await tween.finished
	_set_alpha(0.0, player)


func _set_alpha(alpha: float, player: int) -> void:
	board.unit_alpha[player] = alpha
	board.queue_redraw()


func _show_banner(text: String) -> void:
	banner.text = text
	banner.show()
	await _wait(BANNER)
	banner.hide()


## A tween, not a scene timer: it dies with this node when the match is left.
func _wait(duration: float) -> void:
	if time_scale > 0.0:
		var tween: Tween = create_tween()
		tween.tween_interval(duration * time_scale)
		await tween.finished
