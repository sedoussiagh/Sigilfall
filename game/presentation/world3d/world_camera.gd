class_name WorldCamera
extends Camera3D
## Tactical camera: fixed pitch, 4 angles, 3 zoom levels (docs/05 section 3): the whole board, the duel, one hero.

const PITCH: float = deg_to_rad(45.0)
const YAW_START: float = deg_to_rad(45.0)
## The scale of the middle one depends on the place of the heroes: see frame().
const ZOOMS: Array[float] = [1.0, 0.72, 0.4]
const DUEL: int = 1
const DUEL_NEAREST: float = 0.5
## Tiles kept around the two heroes, and the least before the camera moves.
const AROUND: float = 2.5
const EDGE: float = 1.5
const FRAME_TIME: float = 0.7
const TURN_TIME: float = 0.35
const HEAD_ROOM: float = 0.9
const BASE: float = 0.0
const CLOSE: float = 0.34

## Quarter turns from the start angle.
var turns: int = 0
var zoom: int = 0

## Half the size of the map, in tiles.
var _half: Vector2
## Pixels: the whole view, and the part of it not covered by the HUD.
var _view: Vector2
var _free: Rect2
var _yaw: float = YAW_START
var _scale: float = 1.0
var _focus: Vector3
var _focus_wanted: Vector3
var _tween: Tween
## Part of the board shown at the DUEL level, and its scale.
var _frame: Rect2
var _duel: float = 1.0
## Near a hero for the final blow: the zoom of the player waits.
var _close: bool = false


func _init() -> void:
	fov = 30.0
	near = 1.0
	far = 150.0


func setup(map_size: Vector2i, view: Vector2, free_area: Rect2) -> void:
	_half = Vector2(map_size) * 0.5
	_view = view
	_free = free_area
	_place()


## Shows `heroes` and what is around them, and all of `tiles` (on the ground: x and z).
## `renew`: even if they are already well in view.
func frame(heroes: Rect2, tiles: Rect2, renew: bool, animated: bool) -> void:
	var board: Rect2 = Rect2(-_half, _half * 2.0)
	if not renew and _frame.encloses(heroes.grow(EDGE).merge(tiles).intersection(board)):
		return
	var wanted: Rect2 = heroes.grow(AROUND).merge(tiles).intersection(board)
	if wanted.is_equal_approx(_frame):
		return
	_frame = wanted
	_duel = clampf(_distance(Rect2(-wanted.size * 0.5, wanted.size)) / _distance(board), DUEL_NEAREST, ZOOMS[0])
	if zoom == DUEL:
		_go(animated, FRAME_TIME)


func turn(steps: int, animated: bool) -> void:
	turns += steps
	_go(animated)


func set_zoom(level: int, animated: bool) -> void:
	zoom = clampi(level, 0, ZOOMS.size() - 1)
	_go(animated)


## Point to keep in the middle when zoomed in.
func look(at: Vector3, animated: bool) -> void:
	if not at.is_equal_approx(_focus_wanted):
		_focus_wanted = at
		if zoom > DUEL:
			_go(animated)


func close_up(at: Vector3, duration: float) -> void:
	_close = true
	_glide(CLOSE, at, duration)


func end_close_up(duration: float) -> void:
	if _close:
		_close = false
		_glide(_scale_now(), _focus_now(), duration)


func _glide(to_scale: float, focus: Vector3, duration: float) -> void:
	if _tween != null:
		_tween.kill()
	var yaw: float = YAW_START + turns * PI / 2.0
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_step.bind(_yaw, yaw, _scale, to_scale, _focus, focus), 0.0, 1.0, maxf(0.01, duration))


func is_moving() -> bool:
	return _tween != null and _tween.is_running()


func _scale_now() -> float:
	return _duel if zoom == DUEL else ZOOMS[zoom]


func _focus_now() -> Vector3:
	if zoom == DUEL:
		return Vector3(_frame.get_center().x, 0.0, _frame.get_center().y)
	return _focus_wanted if zoom > 0 else Vector3.ZERO


func _go(animated: bool, duration: float = TURN_TIME) -> void:
	if _close:
		return
	if _tween != null:
		_tween.kill()
	var yaw: float = YAW_START + turns * PI / 2.0
	var focus: Vector3 = _focus_now()
	var to_scale: float = _scale_now()
	if not animated:
		_step(1.0, yaw, yaw, to_scale, to_scale, focus, focus)
		return
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_step.bind(_yaw, yaw, _scale, to_scale, _focus, focus), 0.0, 1.0, duration)


func _step(weight: float, yaw_a: float, yaw_b: float, scale_a: float, scale_b: float, from: Vector3, to: Vector3) -> void:
	_yaw = lerpf(yaw_a, yaw_b, weight)
	_scale = lerpf(scale_a, scale_b, weight)
	_focus = from.lerp(to, weight)
	_place()


func _place() -> void:
	basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -PITCH)
	var half_height: float = tan(deg_to_rad(fov) * 0.5)
	var distance: float = _distance(Rect2(-_half, _half * 2.0)) * _scale
	position = _focus + basis.z * distance
	# Puts the focus in the middle of the free area instead of the middle of the view.
	var shift: Vector2 = (_free.get_center() - _view * 0.5) / (_view.y * 0.5) * half_height * distance
	position += basis * Vector3(-shift.x, shift.y, 0.0)


## How far the camera must be to see all of this part of the ground.
func _distance(area: Rect2) -> float:
	var look: Basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -PITCH)
	var slope: Vector2 = _free.size / _view.y * tan(deg_to_rad(fov) * 0.5)
	var distance: float = 0.0
	for x: float in [area.position.x, area.end.x]:
		for z: float in [area.position.y, area.end.y]:
			for y: float in [BASE, HEAD_ROOM]:
				var corner: Vector3 = look.inverse() * Vector3(x, y, z)
				distance = maxf(distance, corner.z + maxf(absf(corner.x) / slope.x, absf(corner.y) / slope.y))
	return distance
