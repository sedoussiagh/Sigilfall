class_name LaunchScreen
extends Control
## First screen: choose a hero, see it from every side, give a name, start.

signal match_requested(options: MatchOptions)
signal link_created(link: MatchLink)
signal language_changed

const MARGIN: float = 36.0

var data: GameData
var stage: HeroStage
var info: HeroInfo
var name_field: LineEdit
var play_button: Button
var friend_button: Button
var cards: Dictionary[StringName, HeroCard] = {}
## Random first, then every map.
var map_cards: Dictionary[StringName, MapCard] = {}
var dialog: LaunchDialog

var _name_hint: Label
var _map_text: Label


func setup(game_data: GameData) -> void:
	data = game_data
	theme = LaunchTheme.create()
	if not cards_playable().has(GameSettings.hero):
		GameSettings.hero = cards_playable()[0]
	stage = HeroStage.new()
	stage.size = size
	add_child(stage)
	_build_shades()
	_build_title()
	_build_cards()
	_build_maps()
	info = HeroInfo.new()
	info.rules = data.rules
	info.position = Vector2(size.x - HeroInfo.WIDTH - MARGIN, 80)
	info.style_chosen.connect(choose_style)
	add_child(info)
	_build_turn_buttons()
	_build_start()
	_build_version()
	_choose(GameSettings.hero)


## Testers need it to say which version they played.
func _build_version() -> void:
	var version: Label = LaunchTheme.label("v" + ProjectSettings.get_setting("application/config/version"), 12, LaunchTheme.MIST)
	version.position = Vector2(size.x - MARGIN - 200.0, size.y - 28.0)
	version.size = Vector2(200, 20)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(version)


func cards_playable() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in data.classes:
		if AbilityResolver.supports(data.classes[id]):
			ids.append(id)
	return ids


func _choose(id: StringName) -> void:
	GameSettings.hero = id
	for other: StringName in cards:
		cards[other].set_pressed_no_signal(other == id)
		cards[other]._frame.visible = other == id
	stage.show_hero(id, LaunchTheme.ACCENTS[id])
	info.show_hero(data.heroes[GameSettings.hero_key(data)], data.styles_of(id), LaunchTheme.ACCENTS[id])
	LaunchTheme.make_primary(play_button, LaunchTheme.ACCENTS[id])


## `key` is one of the two styles of the hero shown.
func choose_style(key: StringName) -> void:
	GameSettings.styles[String(GameSettings.hero)] = String(key)
	_choose(GameSettings.hero)


## Darker sides, so texts stay readable over the scene.
func _build_shades() -> void:
	for side: int in 2:
		var gradient: Gradient = Gradient.new()
		gradient.set_color(0, Color(0.01, 0.04, 0.06, 0.85))
		gradient.set_color(1, Color(0.01, 0.04, 0.06, 0.0))
		var texture: GradientTexture2D = GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill_from = Vector2(side, 0)
		texture.fill_to = Vector2(1 - side, 0)
		var shade: TextureRect = TextureRect.new()
		shade.texture = texture
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.size = Vector2(470, size.y)
		shade.position.x = 0.0 if side == 0 else size.x - 470.0
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)


func _build_title() -> void:
	var title: Label = LaunchTheme.label("SIGILFALL", 50, LaunchTheme.IVORY, true)
	title.position = Vector2(MARGIN, 14)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_y", 3)
	add_child(title)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.position = Vector2(size.x - MARGIN - 520.0, 26)
	bar.size = Vector2(520, 40)
	add_child(bar)
	var last: Replay = ReplayFile.load_last(data.rules.rules_version)
	if last != null:
		_small_button(bar, "UI_WATCH", func() -> void:
			var options: MatchOptions = MatchOptions.new()
			options.replay = last
			match_requested.emit(options))
	_small_button(bar, "UI_HOW_TO_PLAY", _open_rules)
	_small_button(bar, "UI_SETTINGS", open_settings)
	_small_button(bar, "UI_QUIT", func() -> void: get_tree().quit())


func _small_button(bar: HBoxContainer, key: String, pressed: Callable) -> void:
	var button: Button = Button.new()
	button.text = " %s " % tr(key)
	button.custom_minimum_size.y = 38
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(pressed)
	bar.add_child(button)


func _build_cards() -> void:
	var heading: Label = LaunchTheme.label(tr("LAUNCH_CHOOSE"), 21, LaunchTheme.GOLD, true)
	heading.position = Vector2(MARGIN, 100)
	add_child(heading)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(MARGIN, 142)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	add_child(grid)
	var playable: Array[StringName] = cards_playable()
	var ids: Array[StringName] = playable.duplicate()
	for id: StringName in data.classes:
		if not id in ids:
			ids.append(id)
	for id: StringName in ids:
		var card: HeroCard = HeroCard.create(data.classes[id], LaunchTheme.ACCENTS[id], id in playable)
		card.pressed.connect(_choose.bind(id))
		grid.add_child(card)
		cards[id] = card


func _build_maps() -> void:
	var heading: Label = LaunchTheme.label(tr("LAUNCH_MAP"), 21, LaunchTheme.GOLD, true)
	heading.position = Vector2(MARGIN, 524)
	add_child(heading)
	var row: HBoxContainer = HBoxContainer.new()
	row.position = Vector2(MARGIN, 562)
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var group: ButtonGroup = ButtonGroup.new()
	for id: StringName in [MatchOptions.RANDOM_MAP] + data.maps.keys():
		var card: MapCard = MapCard.create(data.maps.get(id))
		card.button_group = group
		card.tooltip_text = tr("MAP_%s" % id)
		card.pressed.connect(choose_map.bind(id))
		row.add_child(card)
		map_cards[id] = card
	_map_text = LaunchTheme.label("", 13, LaunchTheme.IVORY)
	_map_text.position = Vector2(MARGIN, 622)
	_map_text.size = Vector2(290, 60)
	_map_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_map_text)
	choose_map(GameSettings.map if map_cards.has(GameSettings.map) else MatchOptions.RANDOM_MAP)


func choose_map(id: StringName) -> void:
	GameSettings.map = id
	map_cards[id].button_pressed = true
	_map_text.text = "%s\n%s" % [tr("MAP_%s" % id), tr("MAP_%s_text" % id)]


func _build_turn_buttons() -> void:
	for side: int in [-1, 1]:
		var button: Button = Button.new()
		button.text = "◀" if side < 0 else "▶"
		button.size = Vector2(46, 46)
		button.position = Vector2(size.x * 0.5 + side * 190.0 - 23.0, 480)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = tr("LAUNCH_TURN")
		button.button_down.connect(func() -> void: stage.turning = side)
		button.button_up.connect(func() -> void: stage.turning = 0.0)
		add_child(button)


func _build_start() -> void:
	var left: float = size.x * 0.5 - 190.0
	_name_hint = LaunchTheme.label(tr("LAUNCH_NAME"), 14, LaunchTheme.MIST)
	_name_hint.position = Vector2(left, 546)
	_name_hint.size = Vector2(380, 22)
	_name_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_hint.add_theme_color_override("font_outline_color", LaunchTheme.NIGHT)
	_name_hint.add_theme_constant_override("outline_size", 6)
	add_child(_name_hint)
	name_field = LineEdit.new()
	name_field.placeholder_text = tr("LAUNCH_NAME_EXAMPLE")
	name_field.max_length = PlayerName.MAX
	name_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_field.position = Vector2(left, 570)
	name_field.size = Vector2(380, 44)
	name_field.add_theme_font_size_override("font_size", 20)
	name_field.text = GameSettings.player_name
	name_field.text_changed.connect(func(_text: String) -> void: _update_name())
	name_field.text_submitted.connect(func(_text: String) -> void: play_against_computer())
	add_child(name_field)
	play_button = _start_button("LAUNCH_PLAY", Vector2(left, 626), 226.0, play_against_computer)
	play_button.add_theme_font_size_override("font_size", 24)
	friend_button = _start_button("LAUNCH_FRIEND", Vector2(left + 236.0, 626), 144.0, open_friend)
	friend_button.add_theme_font_size_override("font_size", 15)
	var below: Label = LaunchTheme.label(tr("LAUNCH_AGAINST"), 13, LaunchTheme.MIST)
	below.position = Vector2(left, 684)
	below.size = Vector2(226, 20)
	below.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(below)
	_update_name()


func _start_button(key: String, at: Vector2, width: float, pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = tr(key)
	button.position = at
	button.size = Vector2(width, 56)
	button.pressed.connect(pressed)
	add_child(button)
	return button


## The match can't start without a name.
func _update_name() -> void:
	var valid: bool = PlayerName.is_valid(name_field.text.strip_edges())
	play_button.disabled = not valid
	friend_button.disabled = not valid
	var wrong: bool = not valid and name_field.text != ""
	_name_hint.text = tr("LAUNCH_NAME_RULE" if wrong else "LAUNCH_NAME") % ([PlayerName.MIN, PlayerName.MAX] if wrong else [])
	_name_hint.add_theme_color_override("font_color", Palette.DANGER.lightened(0.3) if wrong else LaunchTheme.IVORY)


func _keep_choices() -> bool:
	if play_button.disabled:
		return false
	GameSettings.player_name = name_field.text.strip_edges()
	GameSettings.write()
	return true


func play_against_computer() -> void:
	if not _keep_choices():
		return
	var rivals: Array[StringName] = cards_playable().filter(func(id: StringName) -> bool: return id != GameSettings.hero)
	var options: MatchOptions = MatchOptions.new()
	options.opponent = MatchOptions.Opponent.COMPUTER
	options.local_player = 0
	options.class_ids = [GameSettings.hero_key(data), data.styles_of(rivals.pick_random()).pick_random().key]
	options.names = [GameSettings.player_name, tr("UI_COMPUTER")]
	options.map_id = GameSettings.map
	options.use_timer = GameSettings.use_timer
	match_requested.emit(options)


func open_friend() -> void:
	if _keep_choices():
		var panel: FriendPanel = FriendPanel.new()
		panel.link_created.connect(func(link: MatchLink) -> void: link_created.emit(link))
		_open(panel)
		panel.setup(size, data)


func open_settings() -> void:
	var panel: SettingsPanel = SettingsPanel.new()
	panel.language_changed.connect(func() -> void:
		GameSettings.player_name = name_field.text.strip_edges()
		language_changed.emit())
	panel.quality_changed.connect(stage.apply_quality)
	_open(panel)
	panel.setup(size, data.rules)


func _open_rules() -> void:
	var panel: LaunchDialog = LaunchDialog.new()
	_open(panel)
	panel.build(size, tr("UI_HOW_TO_PLAY"))
	panel.add_text(tr("UI_HOW_TO"), LaunchTheme.IVORY).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_button(tr("UI_CLOSE"), panel.close)


func _open(panel: LaunchDialog) -> void:
	dialog = panel
	add_child(panel)
