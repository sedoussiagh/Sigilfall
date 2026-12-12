class_name SteadyFrames
extends Node
## Keeps the game smooth on a small or hot graphics chip: draws the 3D picture a little smaller when
## frames come late because of it, and goes back to full size when there is room again. The interface stays sharp.

## Frames per second we want, or those of the screen if it has fewer.
const TARGET: float = 60.0
const STEP: float = 0.08
const SMALLEST: float = 0.7
## Time looked at before a decision, in seconds, then the time before trying a larger picture.
const WINDOW: float = 0.75
const PATIENCE: float = 6.0
const LONGEST_PATIENCE: float = 60.0
## Late: this much over the time of a frame. Room: the graphics chip works less than this share of it.
const LATE: float = 1.12
const ROOM: float = 0.6
## The graphics chip is the cause if it works at least this share of the frame.
const CAUSE: float = 0.6
## A longer frame is a loading or a window being moved, not a slow picture.
const HITCH: float = 0.1

var largest: float = 1.0

var _viewport: SubViewport
var _time: float = 0.0
var _frames: int = 0
var _work: float = 0.0
var _calm: float = 0.0
var _patience: float = PATIENCE
var _grew: bool = false


static func watch(viewport: SubViewport) -> SteadyFrames:
	var guard: SteadyFrames = SteadyFrames.new()
	guard._viewport = viewport
	guard.restart()
	viewport.add_child(guard)
	return guard


## The quality changed: starts again from its size.
func restart() -> void:
	largest = GameSettings.RESOLUTION[GameSettings.quality]
	_patience = PATIENCE
	_grew = false
	_forget()


func _ready() -> void:
	for seen: Viewport in [_viewport, get_tree().root]:
		RenderingServer.viewport_set_measure_render_time(seen.get_viewport_rid(), true)


func _process(delta: float) -> void:
	if delta > HITCH:
		return
	_time += delta
	_frames += 1
	for seen: Viewport in [_viewport, get_tree().root]:
		_work += RenderingServer.viewport_get_measured_render_time_gpu(seen.get_viewport_rid()) / 1000.0
	if _time >= WINDOW:
		judge(_time / _frames, _work / _frames)


## `frame`: average time between two frames. `work`: part of it spent by the graphics chip. In seconds.
func judge(frame: float, work: float) -> void:
	var screen: float = DisplayServer.screen_get_refresh_rate()
	var wanted: float = 1.0 / (minf(TARGET, screen) if screen > 0.0 else TARGET)
	var now: float = _viewport.scaling_3d_scale
	_calm += WINDOW
	if frame > wanted * LATE and work > frame * CAUSE:
		# A larger picture was too much: waits longer before the next try.
		_patience = minf(_patience * 2.0, LONGEST_PATIENCE) if _grew else _patience
		_grew = false
		_resize(maxf(now - STEP, minf(SMALLEST, largest)))
	elif now < largest and work < wanted * ROOM and _calm >= _patience:
		_grew = true
		_resize(minf(now + STEP, largest))
	_time = 0.0
	_frames = 0
	_work = 0.0


func _resize(scale: float) -> void:
	_calm = 0.0
	if not is_equal_approx(scale, _viewport.scaling_3d_scale):
		_viewport.scaling_3d_scale = scale


func _forget() -> void:
	_time = 0.0
	_frames = 0
	_work = 0.0
	_calm = 0.0
