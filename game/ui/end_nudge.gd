class_name EndNudge
extends Node
## Reminds the player to press "Ready" or "End turn" once nothing is left to do (seen in playtests:
## players forgot it). The button breathes at once; a few seconds later a short note says why.
## Never blocks anything and needs no click.

## Seconds of waiting before the note shows.
const NOTE_AFTER: float = 3.0
const BREATH: float = 0.55
const GLOW: Color = Color(1.45, 1.3, 0.9)

var button: Button
var note: Label

var _waiting: bool = false
var _waited: float = 0.0
var _breath: Tween


func setup(end_button: Button, bubble: Label) -> void:
	button = end_button
	note = bubble
	note.hide()


## `text`: the note to show after a while; "" when there is still something to do.
func wait_for_click(text: String) -> void:
	var waiting: bool = text != ""
	if waiting and note.text != text:
		note.text = text
	if waiting == _waiting:
		return
	_waiting = waiting
	_waited = 0.0
	if _breath != null:
		_breath.kill()
		_breath = null
	button.pivot_offset = button.size * 0.5
	if waiting and not GameSettings.reduce_motion:
		_breath = button.create_tween().set_loops()
		_breath.tween_property(button, "self_modulate", GLOW, BREATH).set_trans(Tween.TRANS_SINE)
		_breath.parallel().tween_property(button, "scale", Vector2.ONE * 1.05, BREATH).set_trans(Tween.TRANS_SINE)
		_breath.tween_property(button, "self_modulate", Color.WHITE, BREATH).set_trans(Tween.TRANS_SINE)
		_breath.parallel().tween_property(button, "scale", Vector2.ONE, BREATH).set_trans(Tween.TRANS_SINE)
	elif waiting:
		button.self_modulate = GLOW
	if not waiting:
		button.self_modulate = Color.WHITE
		button.scale = Vector2.ONE
		note.hide()


func is_waiting() -> bool:
	return _waiting


func _process(delta: float) -> void:
	if not _waiting or note.visible:
		return
	_waited += delta
	if _waited >= NOTE_AFTER:
		note.show()
		_place_note()


## Beside the button, on the board side.
func _place_note() -> void:
	note.reset_size()
	var rect: Rect2 = button.get_global_rect()
	var parent: Control = note.get_parent() as Control
	var right: bool = rect.position.x < parent.size.x * 0.5
	var x: float = rect.end.x + 10.0 if right else rect.position.x - note.size.x - 10.0
	note.position = Vector2(x, rect.get_center().y - note.size.y * 0.5) - parent.global_position
