class_name SettingsPanel
extends LaunchDialog
## Every choice of the player that isn't part of a match. Saved at once.

signal language_changed
signal quality_changed

const LANGUAGES: Dictionary[String, String] = {"fr": "Français", "en": "English"}


func setup(screen_size: Vector2, rules: RulesDef) -> void:
	build(screen_size, tr("UI_SETTINGS"))
	var current: String = TranslationServer.get_locale().left(2)
	_choice(tr("SETTING_LANGUAGE"), LANGUAGES.values(), LANGUAGES.keys().find(current), func(index: int) -> void:
		GameSettings.locale = LANGUAGES.keys()[index]
		TranslationServer.set_locale(GameSettings.locale)
		language_changed.emit())
	_choice(tr("SETTING_SPEED"), [tr("SETTING_SPEED_0"), tr("SETTING_SPEED_1"), tr("SETTING_SPEED_2")], GameSettings.speed,
		func(index: int) -> void: GameSettings.speed = index)
	_choice(tr("SETTING_MOTION"), [tr("SETTING_MOTION_FULL"), tr("SETTING_MOTION_LESS")], int(GameSettings.reduce_motion),
		func(index: int) -> void: GameSettings.reduce_motion = index == 1)
	_choice(tr("UI_QUALITY"), [tr("UI_QUALITY_0"), tr("UI_QUALITY_1"), tr("UI_QUALITY_2")], GameSettings.quality,
		func(index: int) -> void:
			GameSettings.quality = index as GameSettings.Quality
			quality_changed.emit())
	_choice(tr("SETTING_DISPLAY"), [tr("SETTING_WINDOW"), tr("SETTING_FULLSCREEN")], int(GameSettings.fullscreen),
		func(index: int) -> void:
			GameSettings.fullscreen = index == 1
			GameSettings.apply_window(get_window()))
	_choice(tr("SETTING_DECOR"), [tr("SETTING_DECOR_FULL"), tr("SETTING_DECOR_TACTICAL")], int(GameSettings.tactical),
		func(index: int) -> void: GameSettings.tactical = index == 1)
	_choice(tr("SETTING_COLUMN"), [tr("SETTING_COLUMN_LEFT"), tr("SETTING_COLUMN_RIGHT")], int(GameSettings.column_right),
		func(index: int) -> void: GameSettings.column_right = index == 1)
	_choice(tr("SETTING_COLUMN_SIZE"), [tr("SETTING_COLUMN_THIN"), tr("SETTING_COLUMN_WIDE")], int(GameSettings.column_wide),
		func(index: int) -> void: GameSettings.column_wide = index == 1)
	_choice(tr("SETTING_TIMER"), [tr("SETTING_TIMER_ON") % rules.turn_seconds, tr("SETTING_TIMER_OFF")], int(not GameSettings.use_timer),
		func(index: int) -> void: GameSettings.use_timer = index == 0)
	add_button(tr("UI_CLOSE"), close)


## One button per value, only one pressed.
func _choice(title: String, values: Array, current: int, picked: Callable) -> void:
	var row: HBoxContainer = add_row()
	var label: Label = LaunchTheme.label(title, 16, LaunchTheme.IVORY)
	label.custom_minimum_size.x = 150
	row.add_child(label)
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in values.size():
		var button: Button = add_button(values[index], func() -> void:
			picked.call(index)
			GameSettings.write(), row)
		button.custom_minimum_size.y = 38
		button.add_theme_font_size_override("font_size", 14)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = index == current
