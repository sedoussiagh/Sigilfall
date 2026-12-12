class_name FriendPanel
extends LaunchDialog
## Creates a match or joins one. The match itself starts from MatchLink.started.

## The new link must be added to the tree by whoever keeps it during the match.
signal link_created(link: MatchLink)

var _data: GameData
var _link: MatchLink
var _status: Label
## A code of the relay, or an address on the same network.
var _address: LineEdit
var _code: Label
var _copy: Button
var _buttons: Array[Button] = []


func setup(screen_size: Vector2, data: GameData) -> void:
	_data = data
	build(screen_size, tr("FRIEND_TITLE"))
	add_text(tr("FRIEND_HELP"))
	_buttons.append(add_button(tr("FRIEND_HOST"), _host))
	_code = LaunchTheme.label("", 46, LaunchTheme.IVORY, true)
	_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_code)
	_copy = add_button(tr("FRIEND_COPY"), _copy_code)
	add_text(tr("FRIEND_OR"))
	var row: HBoxContainer = add_row()
	_address = LineEdit.new()
	_address.placeholder_text = tr("FRIEND_CODE")
	_address.max_length = 64
	_address.custom_minimum_size = Vector2(230, 44)
	_address.text_submitted.connect(func(_text: String) -> void: _join())
	row.add_child(_address)
	_buttons.append(add_button(tr("FRIEND_JOIN"), _join, row))
	_status = add_text("", LaunchTheme.IVORY)
	_status.custom_minimum_size.y = 64
	_buttons.append(add_button(tr("FRIEND_HOST_HERE"), _host_here))
	add_button(tr("UI_CLOSE"), close)
	closed.connect(_drop_link)
	_show_code("")


func _host() -> void:
	_create_link()
	_link.code_received.connect(func(code: String) -> void:
		_show_code(code)
		_status.text = tr("FRIEND_GIVE_CODE"))
	if not _link.host_online():
		_fail("NET_NO_RELAY")
		return
	_set_busy(true)
	_status.text = tr("FRIEND_CALLING")


## Without internet: same PC or same network.
func _host_here() -> void:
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
	var code: String = MatchLink.read_code(_address.text)
	if code == "" and not "." in _address.text:
		_fail("NET_NO_CODE")
		return
	_create_link()
	if not (_link.join(_address.text) if code == "" else _link.join_online(code)):
		_fail("NET_NOBODY" if code == "" else "NET_NO_RELAY")
		return
	_set_busy(true)
	_status.text = tr("FRIEND_JOINING")


func _create_link() -> void:
	_drop_link()
	_link = MatchLink.new()
	_link.setup(_data, GameSettings.hero_key(_data), GameSettings.player_name)
	_link.use_timer = GameSettings.use_timer
	_link.map_id = GameSettings.map
	_link.closed.connect(_fail)
	link_created.emit(_link)


func _fail(reason: String) -> void:
	_show_code("")
	_status.text = tr(reason)
	_set_busy(false)


func _show_code(code: String) -> void:
	_code.text = code
	_code.visible = code != ""
	_copy.visible = code != ""
	_copy.text = tr("FRIEND_COPY")


func _copy_code() -> void:
	DisplayServer.clipboard_set(_code.text)
	_copy.text = tr("FRIEND_COPIED")


func _set_busy(busy: bool) -> void:
	for button: Button in _buttons:
		button.disabled = busy
	_address.editable = not busy


func _drop_link() -> void:
	if _link != null and is_instance_valid(_link):
		_link.leave()
		_link.queue_free()
	_link = null
