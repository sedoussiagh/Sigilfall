extends GutTest

const PATH: String = "user://test_launch.cfg"

var _path: String = GameSettings.path
var launch: LaunchScreen


func before_each() -> void:
	Strings.install()
	GameSettings.path = PATH
	GameSettings.player_name = ""
	GameSettings.hero = &"pyra"
	launch = LaunchScreen.new()
	launch.size = Vector2(1280, 720)
	add_child_autofree(launch)
	launch.setup(Fixture.data())


func after_each() -> void:
	DirAccess.remove_absolute(PATH)
	GameSettings.path = _path
	GameSettings.player_name = ""
	GameSettings.hero = &"pyra"


func test_a_name_is_needed_to_start() -> void:
	watch_signals(launch)
	launch.play_against_computer()
	assert_signal_not_emitted(launch, "match_requested")
	assert_true(launch.play_button.disabled)
	launch.name_field.text = "Alice"
	launch.name_field.text_changed.emit("Alice")
	assert_false(launch.play_button.disabled)
	launch.play_button.pressed.emit()
	var options: MatchOptions = get_signal_parameters(launch, "match_requested")[0]
	assert_eq(options.class_ids[0], &"pyra")
	assert_eq(options.names[0], "Alice")
	assert_eq(options.local_player, 0)
	GameSettings.player_name = ""
	GameSettings.read()
	assert_eq(GameSettings.player_name, "Alice", "kept for the next time")


func test_choosing_a_hero_shows_it() -> void:
	assert_true(launch.cards[&"warden"].disabled and launch.cards[&"shade"].disabled)
	launch.cards[&"kael"].pressed.emit()
	assert_eq(launch.stage._figure.hero, &"kael")
	assert_eq(GameSettings.hero, &"kael")


func test_the_hero_turns_with_the_mouse() -> void:
	var before: float = launch.stage.yaw
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	launch.stage._gui_input(press)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.relative = Vector2(100, 0)
	launch.stage._gui_input(move)
	assert_gt(launch.stage.yaw, before + 0.5)


func test_every_hero_has_its_texts() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Strings.PATH))
	for id: StringName in launch.cards_playable():
		assert_true(table.has("HERO_%s_role" % id) and table.has("HERO_%s_story" % id))
		assert_true(HeroInfo.PROFILE.has(id) and LaunchTheme.ACCENTS.has(id))


func test_settings_are_saved() -> void:
	launch.open_settings()
	var speed: int = GameSettings.speed
	for button: Button in launch.dialog.find_children("*", "Button", true, false):
		if button.text == tr("SETTING_SPEED_2"):
			button.pressed.emit()
	assert_eq(GameSettings.speed, 2)
	GameSettings.speed = 0
	GameSettings.read()
	assert_eq(GameSettings.speed, 2)
	GameSettings.speed = speed


func test_heroes_face_the_player() -> void:
	for id: StringName in launch.cards:
		var body: Node3D = launch.cards[id]._figure.get_child(0)
		assert_almost_eq(body.rotation.y, 0.0, 0.01, id)
	assert_almost_eq((launch.stage._figure.get_child(0) as Node3D).rotation.y, 0.0, 0.01)
	assert_lt(absf(launch.stage.yaw), PI / 4.0)
