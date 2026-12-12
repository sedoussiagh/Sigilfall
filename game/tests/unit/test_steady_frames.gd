extends GutTest

const FRAME: float = 1.0 / SteadyFrames.TARGET

var _quality: GameSettings.Quality = GameSettings.quality
var view: SubViewport
var guard: SteadyFrames


func before_each() -> void:
	GameSettings.quality = GameSettings.Quality.MEDIUM
	view = SubViewport.new()
	add_child_autofree(view)
	guard = SteadyFrames.watch(view)
	guard.set_process(false)


func after_each() -> void:
	GameSettings.quality = _quality


func test_a_smooth_picture_is_left_alone() -> void:
	for i: int in 20:
		guard.judge(FRAME, FRAME * 0.8)
	assert_eq(view.scaling_3d_scale, 1.0)


func test_late_frames_make_the_picture_smaller_down_to_a_limit() -> void:
	guard.judge(FRAME * 1.5, FRAME * 1.4)
	assert_almost_eq(view.scaling_3d_scale, 1.0 - SteadyFrames.STEP, 0.001)
	for i: int in 20:
		guard.judge(FRAME * 1.5, FRAME * 1.4)
	assert_almost_eq(view.scaling_3d_scale, SteadyFrames.SMALLEST, 0.001)


func test_nothing_changes_if_the_graphics_chip_is_not_the_cause() -> void:
	guard.judge(FRAME * 2.0, FRAME * 0.4)
	assert_eq(view.scaling_3d_scale, 1.0)


func test_it_grows_back_after_a_while_and_waits_longer_after_a_failure() -> void:
	guard.judge(FRAME * 1.5, FRAME * 1.4)
	guard.judge(FRAME, FRAME * 0.4)
	assert_lt(view.scaling_3d_scale, 1.0, "not at once")
	assert_eq(_calm_until_larger(), int(SteadyFrames.PATIENCE / SteadyFrames.WINDOW) - 1)
	assert_almost_eq(view.scaling_3d_scale, 1.0, 0.001)
	guard.judge(FRAME * 1.5, FRAME * 1.4)
	assert_eq(_calm_until_larger(), int(SteadyFrames.PATIENCE * 2.0 / SteadyFrames.WINDOW))


func _calm_until_larger() -> int:
	var before: float = view.scaling_3d_scale
	for i: int in 200:
		guard.judge(FRAME, FRAME * 0.4)
		if view.scaling_3d_scale > before:
			return i + 1
	return -1
