class_name PlazaScreen
extends Control
## The plaza: walk by clicking a tile, see who is online, challenge them (docs/09 §11).
## The connection lives in main.gd, so it stays open during a match; the match itself starts from MatchLink.started.

signal menu_requested
## The new link must be added to the tree by whoever keeps it during the match.
signal link_created(link: MatchLink)

## Seconds to answer a challenge, then it is refused. The one who challenged waits a little longer.
const ANSWER_SECONDS: float = 30.0
const WAIT_SECONDS: float = 35.0
## For the code of the relay, once the challenge is accepted.
const CODE_SECONDS: float = 20.0
const SIDE: float = 250.0
const MARGIN: float = 16.0
const MAP_FILE: String = "res://data/plaza.map.json"

var data: GameData
var plaza: PlazaLink
var me: PlazaPlayer
var world: PlazaWorld = PlazaWorld.new()
var status: Label
var challenge_button: Button
var mute_button: Button
var chat: ChatBox = ChatBox.new()
## Who we challenged and wait for, who challenged us, whose code we wait for. "" when none.
var asked: String = ""
var asking: String = ""
var code_from: String = ""

var _list: VBoxContainer
var _count: Label
var _card: PanelContainer
var _card_name: Label
var _card_hero: Label
var _popup: LaunchDialog
var _refuse: Button
var _clock: float = 0.0
var _link: MatchLink


static func load_map(rules: RulesDef) -> MapDef:
	var errors: Array[String] = []
	var source: Variant = JsonReader.parse(FileAccess.get_file_as_string(MAP_FILE), MAP_FILE, errors)
	# The plaza has no start tiles: only the checks of a duel map fail.
	return MapDef.from_dict(source if source is Dictionary else {}, rules, errors)


func setup(game_data: GameData, link: PlazaLink, player: PlazaPlayer) -> void:
	data = game_data
	plaza = link
	me = player
	theme = LaunchTheme.create()
	world.size = size
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world)
	world.setup(load_map(data.rules))
	world.mine = me.id
	me.tile = world.free_tile(me.tile)
	_build_bar()
	_build_side()
	_build_card()
	_build_chat()
	plaza.entered.connect(func(_id: String) -> void: _on_entered())
	plaza.player_came.connect(func(player_in: PlazaPlayer) -> void:
		_show_player(player_in)
		chat.add_line("", tr("CHAT_CAME") % player_in.name)
		_fill_list())
	plaza.player_moved.connect(world.walk)
	plaza.player_busy.connect(func(id: String, busy: bool) -> void:
		world.set_busy(id, busy)
		_fill_list()
		_fill_card())
	plaza.player_left.connect(_on_left)
	plaza.challenged.connect(_on_challenged)
	plaza.answered.connect(_on_answered)
	plaza.code_received.connect(_on_code)
	plaza.player_said.connect(_on_said)
	plaza.closed.connect(_on_closed)
	if plaza.state == PlazaLink.State.IN:
		_on_entered()
	else:
		status.text = tr("PLAZA_CONNECTING")


func _on_entered() -> void:
	me.id = plaza.my_id
	world.mine = me.id
	world.add_hero(me.id, _hero(me.hero), me.name, me.tile, false)
	for player: PlazaPlayer in plaza.players.values():
		_show_player(player)
	_fill_list()
	status.text = tr("PLAZA_HELP")


func _show_player(player: PlazaPlayer) -> void:
	world.add_hero(player.id, _hero(player.hero), player.name, player.tile, player.busy)


## A hero this game knows: someone else's may come from another build.
func _hero(key: StringName) -> ClassDef:
	return data.heroes.get(key, data.heroes.values()[0])


func _build_bar() -> void:
	var title: Label = LaunchTheme.label(tr("PLAZA_TITLE"), 30, LaunchTheme.IVORY, true)
	title.position = Vector2(MARGIN, MARGIN - 4.0)
	add_child(title)
	status = LaunchTheme.label("", 15, LaunchTheme.IVORY)
	status.position = Vector2(MARGIN, size.y - 44.0)
	status.size = Vector2(size.x - SIDE - MARGIN * 3.0, 30)
	add_child(status)
	var leave: Button = Button.new()
	leave.text = tr("PLAZA_LEAVE")
	leave.position = Vector2(size.x - SIDE - MARGIN, MARGIN)
	leave.size = Vector2(SIDE, 40)
	leave.pressed.connect(func() -> void: menu_requested.emit())
	add_child(leave)


func _build_side() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", LaunchTheme.box(LaunchTheme.GLASS, LaunchTheme.GOLD.darkened(0.5), 12.0))
	panel.position = Vector2(size.x - SIDE - MARGIN, MARGIN + 52.0)
	panel.size = Vector2(SIDE, 0)
	add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	_count = LaunchTheme.label("", 17, LaunchTheme.GOLD)
	column.add_child(_count)
	_list = VBoxContainer.new()
	column.add_child(_list)


func _fill_list() -> void:
	for row: Node in _list.get_children():
		row.queue_free()
	_count.text = tr("PLAZA_ONLINE") % (plaza.players.size() + 1)
	if plaza.players.is_empty():
		var alone: Label = LaunchTheme.label(tr("PLAZA_ALONE"), 13, LaunchTheme.MIST)
		alone.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		alone.custom_minimum_size.x = SIDE - 30.0
		_list.add_child(alone)
	var names: Array = plaza.players.values()
	names.sort_custom(func(a: PlazaPlayer, b: PlazaPlayer) -> bool: return a.name.naturalnocasecmp_to(b.name) < 0)
	for player: PlazaPlayer in names:
		var row: Button = Button.new()
		row.flat = true
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.text = "%s%s · %s" % ["⚔ " if player.busy else "", player.name, _hero(player.hero).display_name]
		row.add_theme_font_size_override("font_size", 14)
		row.pressed.connect(select.bind(player.id))
		_list.add_child(row)


func _build_card() -> void:
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", LaunchTheme.box(LaunchTheme.GLASS, LaunchTheme.GOLD, 12.0))
	_card.size = Vector2(SIDE, 0)
	_card.hide()
	add_child(_card)
	var column: VBoxContainer = VBoxContainer.new()
	_card.add_child(column)
	_card_name = LaunchTheme.label("", 20, LaunchTheme.IVORY, true)
	column.add_child(_card_name)
	_card_hero = LaunchTheme.label("", 14, LaunchTheme.MIST)
	column.add_child(_card_hero)
	challenge_button = Button.new()
	challenge_button.text = tr("PLAZA_CHALLENGE")
	challenge_button.custom_minimum_size = Vector2(0, 44)
	LaunchTheme.make_primary(challenge_button, LaunchTheme.GOLD)
	challenge_button.pressed.connect(challenge)
	column.add_child(challenge_button)
	mute_button = Button.new()
	mute_button.flat = true
	mute_button.focus_mode = Control.FOCUS_NONE
	mute_button.add_theme_font_size_override("font_size", 12)
	mute_button.pressed.connect(toggle_mute)
	column.add_child(mute_button)


## Shows the card of this player, with "Challenge". "" hides it.
func select(id: String) -> void:
	world.selected = id if plaza.players.has(id) else ""
	_fill_card()


func _fill_card() -> void:
	var player: PlazaPlayer = plaza.players.get(world.selected)
	_card.visible = player != null
	if player == null:
		return
	_card_name.text = player.name
	_card_hero.text = tr("PLAZA_IN_MATCH") if player.busy else _hero(player.hero).display_name
	challenge_button.disabled = player.busy or me.busy or asked != "" or asking != "" or code_from != ""
	mute_button.text = tr("CHAT_UNMUTE" if plaza.muted.has(player.id) else "CHAT_MUTE")
	_card.position = Vector2(size.x - SIDE - MARGIN, size.y - 210.0)


func _build_chat() -> void:
	add_child(chat)
	chat.position = Vector2(MARGIN, size.y - 52.0 - 230.0)
	chat.size = Vector2(ChatBox.WIDTH, 230.0)
	chat.alignment = BoxContainer.ALIGNMENT_END
	chat.sent.connect(say)


## One's own line: shown at once, then sent.
func say(text: String) -> void:
	if not world.has_hero(me.id):
		return
	world.say(me.id, text)
	chat.add_line(me.name, text, PlazaWorld.MINE)
	plaza.say(text)


func _on_said(id: String, text: String) -> void:
	var player: PlazaPlayer = plaza.players[id]
	world.say(id, text)
	chat.add_line(player.name, text, PlazaWorld.OTHER if not player.busy else PlazaWorld.BUSY)


## Lines and bubbles of the selected player are hidden, or shown again. Only in this window.
func toggle_mute() -> void:
	var id: String = world.selected
	if id == "":
		return
	if plaza.muted.has(id):
		plaza.muted.erase(id)
	else:
		plaza.muted[id] = true
		world.hush(id)
	_fill_card()


func challenge() -> void:
	var player: PlazaPlayer = plaza.players.get(world.selected)
	if player == null or player.busy or asked != "" or asking != "" or code_from != "":
		return
	asked = player.id
	_clock = WAIT_SECONDS
	plaza.challenge(asked)
	status.text = tr("PLAZA_SENT") % player.name
	_fill_card()


func _on_challenged(from: String) -> void:
	if me.busy or asked != "" or asking != "" or code_from != "":
		plaza.answer(from, false)
		return
	asking = from
	_clock = ANSWER_SECONDS
	var player: PlazaPlayer = plaza.players[from]
	_popup = LaunchDialog.new()
	add_child(_popup)
	_popup.build(size, tr("PLAZA_CHALLENGED") % player.name)
	_popup.add_text(tr("PLAZA_WITH") % _hero(player.hero).display_name, LaunchTheme.IVORY)
	var row: HBoxContainer = _popup.add_row()
	var accept: Button = _popup.add_button(tr("PLAZA_ACCEPT"), accept_challenge, row)
	LaunchTheme.make_primary(accept, LaunchTheme.GOLD)
	_refuse = _popup.add_button(tr("PLAZA_REFUSE") % int(_clock), refuse_challenge, row)
	_popup.closed.connect(func() -> void:
		if asking != "":
			refuse_challenge())
	_fill_card()


func accept_challenge() -> void:
	if asking == "":
		return
	code_from = asking
	asking = ""
	_clock = CODE_SECONDS
	plaza.answer(code_from, true)
	_close_popup()
	_set_busy(true)
	status.text = tr("PLAZA_STARTING") % plaza.players[code_from].name


func refuse_challenge() -> void:
	if asking != "":
		plaza.answer(asking, false)
	asking = ""
	_close_popup()
	_fill_card()


func _close_popup() -> void:
	if _popup != null and is_instance_valid(_popup):
		_popup.queue_free()
	_popup = null


func _on_answered(from: String, yes: bool) -> void:
	if from != asked:
		return
	var player: PlazaPlayer = plaza.players[from]
	if not yes:
		asked = ""
		status.text = tr("PLAZA_REFUSED") % player.name
		_fill_card()
		return
	# We open the room of the relay and pass its code on.
	_set_busy(true)
	status.text = tr("PLAZA_STARTING") % player.name
	_create_link()
	_link.code_received.connect(func(code: String) -> void: plaza.send_code(from, code))
	if not _link.host_online():
		_fail("NET_NO_RELAY")


func _on_code(from: String, code: String) -> void:
	if from != code_from:
		return
	_create_link()
	if not _link.join_online(code):
		_fail("NET_NO_RELAY")


func _create_link() -> void:
	_link = MatchLink.new()
	_link.setup(data, me.hero, me.name)
	_link.use_timer = true
	_link.map_id = MatchOptions.RANDOM_MAP
	_link.closed.connect(_fail)
	link_created.emit(_link)


## The match could not start: back to walking.
func _fail(reason: String) -> void:
	asked = ""
	code_from = ""
	_set_busy(false)
	status.text = tr(reason)
	_fill_card()


func _set_busy(busy: bool) -> void:
	if me.busy != busy:
		plaza.set_busy(busy)
	world.set_busy(me.id, busy)


func _on_left(id: String) -> void:
	var player_name: String = world.name_of(id)
	chat.add_line("", tr("CHAT_LEFT") % player_name)
	world.remove_hero(id)
	_fill_list()
	_fill_card()
	if id == asking:
		asking = ""
		_close_popup()
	if id == asked or id == code_from:
		if _link == null:
			_fail("PLAZA_GONE")
			status.text = tr("PLAZA_GONE") % player_name


func _on_closed(reason: String) -> void:
	_close_popup()
	status.text = tr(reason)
	var retry: LaunchDialog = LaunchDialog.new()
	add_child(retry)
	retry.build(size, tr("PLAZA_TITLE"))
	retry.add_text(tr(reason), LaunchTheme.IVORY)
	retry.add_button(tr("PLAZA_LEAVE"), func() -> void: menu_requested.emit())


func _process(delta: float) -> void:
	if _clock <= 0.0:
		return
	_clock -= delta
	if asking != "" and _refuse != null and is_instance_valid(_refuse):
		_refuse.text = tr("PLAZA_REFUSE") % ceili(maxf(_clock, 0.0))
	if _clock > 0.0:
		return
	if asking != "":
		refuse_challenge()
	elif asked != "" and _link == null:
		var player: PlazaPlayer = plaza.players.get(asked)
		asked = ""
		status.text = tr("PLAZA_NO_ANSWER") % (player.name if player != null else "")
		_fill_card()
	elif code_from != "" and _link == null:
		_fail("NET_TOO_LATE")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var tile: Vector2i = world.tile_at(event.position)
		world.hovered = tile if world.hero_at(event.position) == "" else PlazaWorld.NO_TILE
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	match click.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			world.zoom_in(true)
		MOUSE_BUTTON_WHEEL_DOWN:
			world.zoom_in(false)
		MOUSE_BUTTON_LEFT:
			click_at(click.position)
		MOUSE_BUTTON_RIGHT:
			select("")


## A hero: select it. A tile: walk there.
func click_at(pixel: Vector2) -> void:
	var id: String = world.hero_at(pixel)
	if id != "":
		select(id)
		return
	var tile: Vector2i = world.tile_at(pixel)
	if not world.has_hero(me.id) or not world.is_walkable(tile) or me.busy:
		return
	world.walk(me.id, tile)
	plaza.move_to(world.goal_of(me.id))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		chat.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		select("")
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_Q, KEY_E]:
		world.turn_camera(-1 if event.keycode == KEY_Q else 1)
