class_name LaunchScreen
extends Control
## First screen: choose a hero, see it from every side, give a name, start.
## Left: who the hero is. Right: its style and spells. Bottom, from left to right: the map, the heroes, the start.

signal match_requested(options: MatchOptions)
signal link_created(link: MatchLink)
## Go to the plaza, where everyone online walks and challenges (docs/09 §11).
signal world_requested
signal language_changed
## The player left the friend kept after a match.
signal session_left

const MARGIN: float = 26.0
## Top of the dark strip with the map, the heroes and the start.
const DOCK: float = 556.0
const SIDE: float = 248.0
## Places in the row, those of the heroes to come included.
const HERO_SLOTS: int = 8
const CARD_GAP: float = 5.0

var data: GameData
var stage: HeroStage
var info: HeroInfo
var spells: HeroSpells
var name_field: LineEdit
var play_button: Button
var friend_button: Button
## Under friend_button: a match with a code, without the plaza.
var code_button: Button
## The friend kept after a match, for a rematch with other heroes; null otherwise.
var friend: MatchLink
var _waiting: bool = false
var level_label: Label
var cards: Dictionary[StringName, HeroCard] = {}
var soon_cards: Array[HeroCard] = []
## Random first, then every map.
var map_cards: Dictionary[StringName, MapCard] = {}
var dialog: LaunchDialog

var _name_hint: Label
var _map_text: Label
var _map_name: Label
var _shown: StringName
var _slides: Dictionary[Control, Tween] = {}


func setup(game_data: GameData) -> void:
	data = game_data
	theme = LaunchTheme.create()
	if not cards_playable().has(GameSettings.hero):
		GameSettings.hero = cards_playable()[0]
	stage = HeroStage.new()
	stage.size = size
	add_child(stage)
	_build_shades()
	_build_dock()
	_build_title()
	_build_maps()
	_build_cards()
	info = HeroInfo.new()
	info.position = Vector2(MARGIN + 6.0, 92)
	add_child(info)
	spells = HeroSpells.new()
	spells.rules = data.rules
	spells.position = Vector2(size.x - HeroSpells.WIDTH - MARGIN, 84)
	spells.style_chosen.connect(choose_style)
	add_child(spells)
	_build_turn_buttons()
	_build_start()
	_build_version()
	_choose(GameSettings.hero)


## Testers need it to say which version they played.
func _build_version() -> void:
	var version: Label = LaunchTheme.label("v" + ProjectSettings.get_setting("application/config/version"), 12, Color(LaunchTheme.MIST, 0.7))
	version.position = Vector2(MARGIN + 202.0, 35)
	add_child(version)


func cards_playable() -> Array[StringName]:
	return playable(data)


static func playable(data: GameData) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in data.classes:
		if AbilityResolver.supports(data.classes[id]):
			ids.append(id)
	return ids


func _choose(id: StringName) -> void:
	GameSettings.hero = id
	for other: StringName in cards:
		cards[other].show_chosen(other == id)
	stage.show_hero(id, LaunchTheme.ACCENTS[id])
	var def: ClassDef = data.heroes[GameSettings.hero_key(data)]
	if id != _shown:
		_shown = id
		info.show_hero(def, LaunchTheme.ACCENTS[id])
		_slide_in(info, -24.0)
		_slide_in(spells, 24.0)
	spells.show_hero(def, data.styles_of(id), LaunchTheme.ACCENTS[id])
	LaunchTheme.make_primary(play_button, LaunchTheme.ACCENTS[id])


## The texts of the new hero come from the side.
func _slide_in(panel: Control, from: float) -> void:
	if _slides.has(panel):
		_slides[panel].custom_step(1.0)
	var rest: float = panel.position.x
	panel.position.x = rest + from
	panel.modulate.a = 0.0
	var slide: Tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	slide.tween_property(panel, "position:x", rest, 0.28)
	slide.tween_property(panel, "modulate:a", 1.0, 0.22)
	_slides[panel] = slide


## `key` is one of the two styles of the hero shown.
func choose_style(key: StringName) -> void:
	GameSettings.styles[String(GameSettings.hero)] = String(key)
	_choose(GameSettings.hero)


## Darker sides, so texts stay readable over the scene.
func _build_shades() -> void:
	for side: int in 2:
		var gradient: Gradient = Gradient.new()
		gradient.set_color(0, Color(0.01, 0.04, 0.06, 0.94))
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


func _build_dock() -> void:
	var dock: ColorRect = ColorRect.new()
	dock.color = Color(0.02, 0.05, 0.07, 0.88)
	dock.position.y = DOCK
	dock.size = Vector2(size.x, size.y - DOCK)
	add_child(dock)
	dock.draw.connect(func() -> void:
		var clear: Color = Color(LaunchTheme.GOLD, 0.0)
		for side: float in [0.0, size.x]:
			var middle: float = size.x * 0.5
			dock.draw_polygon([Vector2(side, 0), Vector2(middle, 0), Vector2(middle, 1.5), Vector2(side, 1.5)],
				[clear, LaunchTheme.GOLD, LaunchTheme.GOLD, clear]))


func _build_title() -> void:
	var title: Label = LaunchTheme.label("SIGILFALL", 36, LaunchTheme.IVORY, true)
	title.position = Vector2(MARGIN, 12)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_y", 3)
	add_child(title)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.position = Vector2(size.x - MARGIN - 640.0, 18)
	bar.size = Vector2(640, 40)
	add_child(bar)
	var last: Replay = ReplayFile.load_last(data.rules.rules_version)
	if last != null:
		_small_button(bar, "UI_WATCH", func() -> void:
			var options: MatchOptions = MatchOptions.new()
			options.replay = last
			match_requested.emit(options))
	_small_button(bar, "UI_TUTORIAL", func() -> void: match_requested.emit(Lessons.options(0, GameSettings.player_name)))
	_small_button(bar, "UI_HOW_TO_PLAY", _open_rules)
	_small_button(bar, "UI_SETTINGS", open_settings)
	_small_button(bar, "UI_QUIT", func() -> void: get_tree().quit())


func _small_button(bar: HBoxContainer, key: String, pressed: Callable) -> void:
	var button: Button = Button.new()
	button.text = " %s " % tr(key)
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(pressed)
	bar.add_child(button)


## The heroes that can be played, then the places of those to come.
func _build_cards() -> void:
	var heading: Label = LaunchTheme.label(tr("LAUNCH_CHOOSE"), 22, LaunchTheme.GOLD, true)
	heading.position = Vector2(size.x * 0.5 - 200.0, DOCK - 36.0)
	heading.size = Vector2(400, 30)
	heading.add_theme_color_override("font_outline_color", LaunchTheme.NIGHT)
	heading.add_theme_constant_override("outline_size", 8)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(heading)
	var step: float = HeroCard.SIZE.x + CARD_GAP
	var at: Vector2 = Vector2((size.x - step * HERO_SLOTS + CARD_GAP) * 0.5, DOCK + 24.0)
	for id: StringName in cards_playable():
		var card: HeroCard = HeroCard.create(data.classes[id], LaunchTheme.ACCENTS[id])
		card.pressed.connect(_choose.bind(id))
		cards[id] = card
	for i: int in maxi(0, HERO_SLOTS - cards.size()):
		soon_cards.append(HeroCard.create_soon())
	var row: Array[HeroCard] = cards.values()
	row.append_array(soon_cards)
	for card: HeroCard in row:
		card.position = at
		at.x += step
		add_child(card)


func _build_maps() -> void:
	_dock_heading("LAUNCH_MAP", MARGIN)
	var group: ButtonGroup = ButtonGroup.new()
	var at: Vector2 = Vector2(MARGIN, DOCK + 40.0)
	for id: StringName in [MatchOptions.RANDOM_MAP] + data.maps.keys():
		var card: MapCard = MapCard.create(data.maps.get(id))
		card.button_group = group
		card.tooltip_text = tr("MAP_%s" % id)
		card.pressed.connect(choose_map.bind(id))
		card.position = at
		at.x += MapCard.SIZE.x + 2.0
		add_child(card)
		map_cards[id] = card
	_map_name = LaunchTheme.label("", 14, LaunchTheme.IVORY)
	_map_name.position = Vector2(MARGIN, DOCK + 97.0)
	add_child(_map_name)
	_map_text = LaunchTheme.label("", 12, LaunchTheme.MIST)
	_map_text.position = Vector2(MARGIN, DOCK + 118.0)
	_map_text.size = Vector2(SIDE, 40)
	_map_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_text.add_theme_constant_override("line_spacing", 0)
	add_child(_map_text)
	choose_map(GameSettings.map if map_cards.has(GameSettings.map) else MatchOptions.RANDOM_MAP)


func _dock_heading(key: String, x: float) -> Label:
	var heading: Label = LaunchTheme.label(tr(key), 15, LaunchTheme.GOLD, true)
	heading.position = Vector2(x, DOCK + 12.0)
	heading.size = Vector2(SIDE, 22)
	add_child(heading)
	return heading


func choose_map(id: StringName) -> void:
	GameSettings.map = id
	map_cards[id].button_pressed = true
	_map_name.text = tr("MAP_%s" % id)
	_map_text.text = tr("MAP_%s_text" % id)


func _build_turn_buttons() -> void:
	for side: int in [-1, 1]:
		var button: Button = Button.new()
		button.text = "◀" if side < 0 else "▶"
		button.size = Vector2(38, 38)
		button.position = Vector2(size.x * 0.5 + side * 190.0 - 19.0, 468)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = tr("LAUNCH_TURN")
		button.button_down.connect(func() -> void: stage.turning = side)
		button.button_up.connect(func() -> void: stage.turning = 0.0)
		add_child(button)


func _build_start() -> void:
	var left: float = size.x - MARGIN - SIDE
	_name_hint = _dock_heading("LAUNCH_NAME", left)
	name_field = LineEdit.new()
	name_field.placeholder_text = tr("LAUNCH_NAME_EXAMPLE")
	name_field.max_length = PlayerName.MAX
	name_field.position = Vector2(left, DOCK + 37.0)
	name_field.size = Vector2(SIDE, 34)
	name_field.add_theme_font_size_override("font_size", 16)
	name_field.text = GameSettings.player_name
	name_field.text_changed.connect(func(_text: String) -> void: _update_name())
	name_field.text_submitted.connect(func(_text: String) -> void: play_against_computer())
	add_child(name_field)
	play_button = _start_button("LAUNCH_PLAY", Vector2(left, DOCK + 82.0), 146.0, play_against_computer)
	play_button.add_theme_font_size_override("font_size", 25)
	friend_button = _start_button("LAUNCH_WORLD", Vector2(left + 152.0, DOCK + 82.0), SIDE - 152.0, open_world)
	friend_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	friend_button.add_theme_font_size_override("font_size", 14)
	friend_button.size = Vector2(SIDE - 152.0, 56)
	LaunchTheme.make_primary(friend_button, LaunchTheme.GOLD)
	code_button = Button.new()
	code_button.text = tr("LAUNCH_FRIEND")
	code_button.flat = true
	code_button.focus_mode = Control.FOCUS_NONE
	code_button.add_theme_font_size_override("font_size", 11)
	code_button.position = friend_button.position + Vector2(0, friend_button.size.y + 2.0)
	code_button.size = Vector2(friend_button.size.x, 18)
	code_button.pressed.connect(open_friend)
	add_child(code_button)
	level_label = LaunchTheme.label("", 11, LaunchTheme.MIST)
	level_label.position = Vector2(left + 14.0, DOCK + 140.0)
	level_label.size = Vector2(120, 18)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(level_label)
	for side: int in [-1, 1]:
		var arrow: Button = Button.new()
		arrow.text = "◀" if side < 0 else "▶"
		arrow.flat = true
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.add_theme_font_size_override("font_size", 11)
		arrow.position = Vector2(left + (-4.0 if side < 0 else 132.0), DOCK + 132.0)
		arrow.size = Vector2(18, 18)
		arrow.tooltip_text = tr("LAUNCH_LEVEL_CHANGE")
		arrow.pressed.connect(func() -> void: change_level(side))
		add_child(arrow)
	change_level(0)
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
	friend_button.disabled = not valid or _waiting
	code_button.disabled = not valid
	var wrong: bool = not valid and name_field.text != ""
	_name_hint.text = tr("LAUNCH_NAME_RULE" if wrong else "LAUNCH_NAME") % ([PlayerName.MIN, PlayerName.MAX] if wrong else [])
	_name_hint.add_theme_color_override("font_color", Palette.DANGER.lightened(0.3) if wrong else LaunchTheme.GOLD)


func _keep_choices() -> bool:
	if play_button.disabled:
		return false
	GameSettings.player_name = name_field.text.strip_edges()
	GameSettings.write()
	return true


## After a match with a friend: "Rematch" replaces "With a friend", once both ask for it the match starts.
func offer_rematch(link: MatchLink) -> void:
	friend = link
	friend_button.text = tr("LAUNCH_REMATCH") % link.friend_name()
	LaunchTheme.make_primary(friend_button, LaunchTheme.GOLD)
	friend_button.pressed.disconnect(open_world)
	code_button.hide()
	friend_button.pressed.connect(ask_rematch)
	var leave: Button = Button.new()
	leave.text = tr("LAUNCH_LEAVE_FRIEND")
	leave.flat = true
	leave.focus_mode = Control.FOCUS_NONE
	leave.add_theme_font_size_override("font_size", 11)
	leave.position = friend_button.position + Vector2(0, friend_button.size.y + 2.0)
	leave.size = Vector2(friend_button.size.x, 18)
	leave.pressed.connect(func() -> void: session_left.emit())
	add_child(leave)
	link.rematch_asked.connect(func() -> void:
		if not _waiting:
			friend_button.text = tr("NET_WANTS_REMATCH") % link.friend_name())
	link.closed.connect(func(reason: String) -> void:
		_waiting = true
		friend_button.disabled = true
		friend_button.text = tr(reason))


## With the hero chosen here. The friend may choose another one in their window.
func ask_rematch() -> void:
	if friend == null or not _keep_choices():
		return
	_waiting = true
	friend_button.disabled = true
	friend_button.text = tr("NET_WAITING_FOR") % friend.friend_name()
	friend.ask_rematch(GameSettings.hero_key(data))


## The computer's level, saved at once. `step`: -1, 0 or 1, wrapping around.
func change_level(step: int) -> void:
	GameSettings.bot_level = posmod(GameSettings.bot_level + step, BotLevel.NAMES.size())
	var level: String = BotLevel.NAMES[GameSettings.bot_level]
	level_label.text = tr("LAUNCH_LEVEL") % tr("UI_LEVEL_" + level)
	level_label.tooltip_text = tr("UI_LEVEL_%s_text" % level)
	if step != 0:
		GameSettings.write()


func play_against_computer() -> void:
	if _keep_choices():
		match_requested.emit(computer_options(data))


## A match against the computer with the chosen hero, level and map; the rival is another hero, any style.
static func computer_options(data: GameData) -> MatchOptions:
	var rivals: Array[StringName] = playable(data).filter(func(id: StringName) -> bool: return id != GameSettings.hero)
	var options: MatchOptions = MatchOptions.new()
	options.opponent = MatchOptions.Opponent.COMPUTER
	options.local_player = 0
	options.class_ids = [GameSettings.hero_key(data), data.styles_of(rivals.pick_random()).pick_random().key]
	options.bot_level = GameSettings.bot_level
	var level: String = TranslationServer.translate("UI_LEVEL_" + BotLevel.NAMES[GameSettings.bot_level])
	options.names = [GameSettings.player_name, TranslationServer.translate("UI_COMPUTER_LEVEL") % level]
	options.map_id = GameSettings.map
	options.use_timer = GameSettings.use_timer
	return options


func open_world() -> void:
	if _keep_choices():
		world_requested.emit()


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
