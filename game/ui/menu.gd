class_name MainMenu
extends Control

signal play_requested
signal language_changed

var data: GameData
var options: MatchOptions
var _box: VBoxContainer


func setup(game_data: GameData, last_options: MatchOptions) -> void:
	data = game_data
	options = last_options
	options.replay = null
	_box = VBoxContainer.new()
	_box.position = Vector2(size.x * 0.5 - 380.0, 30.0)
	_box.size = Vector2(760, size.y - 60.0)
	_box.add_theme_constant_override("separation", 10)
	add_child(_box)
	_text("SIGILFALL", 56, Palette.SIGIL)
	_text(tr("UI_SUBTITLE"), 18, Palette.TEXT)
	for player: int in 2:
		_class_picker(player)
	_check(tr("UI_TIMER") % [data.rules.turn_seconds, data.rules.reserve_seconds_per_round], options.use_timer,
		func(on: bool) -> void: options.use_timer = on)
	_check(tr("UI_PASS_SCREEN"), options.pass_screen, func(on: bool) -> void: options.pass_screen = on)
	_check(tr("UI_FAST"), options.fast, func(on: bool) -> void: options.fast = on)
	_quality_picker()
	_button("UI_PLAY", func() -> void: play_requested.emit())
	var last: Replay = ReplayFile.load_last(data.rules.rules_version)
	if last != null:
		_button("UI_WATCH", func() -> void:
			options.replay = last
			play_requested.emit())
	_button("UI_LANGUAGE", func() -> void:
		TranslationServer.set_locale("en" if TranslationServer.get_locale().begins_with("fr") else "fr")
		language_changed.emit())
	_button("UI_QUIT", func() -> void: get_tree().quit())
	_text(tr("UI_HOW_TO"), 15, Palette.TEXT_DIM)


## Only the classes whose abilities are all implemented.
func _class_picker(player: int) -> void:
	var names: Array[String] = []
	var ids: Array[StringName] = []
	for id: StringName in data.classes:
		if AbilityResolver.supports(data.classes[id]):
			ids.append(id)
			names.append(data.classes[id].display_name)
	_picker(EventText.player_name(player), Palette.PLAYERS[player], names, ids.find(options.class_ids[player]),
		func(index: int) -> void: options.class_ids[player] = ids[index])


func _quality_picker() -> void:
	var names: Array[String] = []
	for level: int in ViewSettings.Quality.size():
		names.append(tr("UI_QUALITY_%d" % level))
	_picker(tr("UI_QUALITY"), Palette.TEXT, names, ViewSettings.quality, func(index: int) -> void:
		ViewSettings.quality = index as ViewSettings.Quality
		ViewSettings.write())


## One button per choice, only one pressed.
func _picker(title: String, color: Color, names: Array[String], current: int, picked: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var label: Label = Label.new()
	label.text = title
	label.add_theme_color_override("font_color", color)
	row.add_child(label)
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in names.size():
		var button: Button = Button.new()
		button.text = names[index]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = index == current
		button.custom_minimum_size = Vector2(120, 38)
		button.pressed.connect(picked.bind(index))
		row.add_child(button)
	_box.add_child(row)


func _text(text: String, font_size: int, color: Color) -> void:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_box.add_child(label)


func _check(text: String, on: bool, changed: Callable) -> void:
	var check: CheckBox = CheckBox.new()
	check.text = text
	check.button_pressed = on
	check.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	check.toggled.connect(changed)
	_box.add_child(check)


func _button(key: String, pressed: Callable) -> void:
	var button: Button = Button.new()
	button.text = tr(key)
	button.custom_minimum_size = Vector2(300, 40)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(pressed)
	_box.add_child(button)
