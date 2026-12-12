class_name FriendPanel
extends LaunchDialog
## Creates a match or joins one. The match itself starts from MatchLink.started.

## The new link must be added to the tree by whoever keeps it during the match.
signal link_created(link: MatchLink)

var _data: GameData
var _link: MatchLink
var _status: Label
var _address: LineEdit
var _buttons: Array[Button] = []


func setup(screen_size: Vector2, data: GameData) -> void:
	_data = data
	build(screen_size, tr("FRIEND_TITLE"))
	add_text(tr("FRIEND_HELP"))
	_buttons.append(add_button(tr("FRIEND_HOST"), _host))
	add_text(tr("FRIEND_OR"))
	var row: HBoxContainer = add_row()
	_address = LineEdit.new()
	_address.text = GameSettings.friend_address
	_address.max_length = 64
	_address.custom_minimum_size = Vector2(230, 44)
	_address.text_submitted.connect(func(_text: String) -> void: _join())
	row.add_child(_address)
	_buttons.append(add_button(tr("FRIEND_JOIN"), _join, row))
	_status = add_text("", LaunchTheme.IVORY)
	_status.custom_minimum_size.y = 64
	add_button(tr("UI_CLOSE"), close)
	closed.connect(_drop_link)


func _host() -> void:
	_create_link()
	if not _link.host():
		_fail("NET_PORT_TAKEN")
		return
	_set_busy(true)
	var addresses: Array[String] = MatchLink.local_addresses()
	_status.text = tr("FRIEND_WAITING") % (", ".join(addresses) if not addresses.is_empty() else "127.0.0.1")


func _join() -> void:
	if _address.text.strip_edges() == "" or _buttons[1].disabled:
		return
	GameSettings.friend_address = _address.text.strip_edges()
	GameSettings.write()
	_create_link()
	if not _link.join(GameSettings.friend_address):
		_fail("NET_NOBODY")
		return
	_set_busy(true)
	_status.text = tr("FRIEND_JOINING")


func _create_link() -> void:
	_drop_link()
	_link = MatchLink.new()
	_link.setup(_data, GameSettings.hero, GameSettings.player_name)
	_link.use_timer = GameSettings.use_timer
	_link.map_id = GameSettings.map
	_link.closed.connect(_fail)
	link_created.emit(_link)


func _fail(reason: String) -> void:
	_status.text = tr(reason)
	_set_busy(false)


func _set_busy(busy: bool) -> void:
	for button: Button in _buttons:
		button.disabled = busy
	_address.editable = not busy


func _drop_link() -> void:
	if _link != null and is_instance_valid(_link):
		_link.leave()
		_link.queue_free()
	_link = null
