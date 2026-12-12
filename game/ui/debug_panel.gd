class_name DebugPanel
extends PanelContainer
## F3: seed, state, line of sight, and saving or loading a situation. Covers the left column.

signal save_requested
signal load_requested(path: String)
signal sight_toggled

const FONT_SIZE: int = 12

var show_sight: bool = false
var files: OptionButton
var dump: TextEdit
var message: Label

var _info: Label
var _tile: Label
var _load: Button
var _paths: Array[String] = []


func _ready() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	add_child(box)
	_info = _label(box)
	_tile = _label(box)
	var sight: CheckBox = CheckBox.new()
	sight.text = tr("DEBUG_SIGHT")
	sight.focus_mode = Control.FOCUS_NONE
	sight.add_theme_font_size_override("font_size", FONT_SIZE)
	sight.toggled.connect(func(on: bool) -> void:
		show_sight = on
		sight_toggled.emit())
	box.add_child(sight)
	_button(box, "DEBUG_SAVE", func() -> void: save_requested.emit())
	files = OptionButton.new()
	files.focus_mode = Control.FOCUS_NONE
	files.clip_text = true
	files.fit_to_longest_item = false
	files.add_theme_font_size_override("font_size", FONT_SIZE)
	box.add_child(files)
	_load = _button(box, "DEBUG_LOAD", func() -> void: load_requested.emit(_paths[files.selected]))
	message = _label(box)
	message.add_theme_color_override("font_color", Palette.RANGE)
	_button(box, "DEBUG_COPY", func() -> void: DisplayServer.clipboard_set(dump.text))
	dump = TextEdit.new()
	dump.editable = false
	dump.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dump.add_theme_font_size_override("font_size", FONT_SIZE)
	box.add_child(dump)
	refresh_files()


func refresh_files() -> void:
	_paths = ScenarioFolder.list()
	files.clear()
	for path: String in _paths:
		files.add_item(path.get_file())
	files.disabled = _paths.is_empty()
	_load.disabled = _paths.is_empty()


func show_state(state: MatchState, command_count: int) -> void:
	_info.text = tr("DEBUG_INFO") % [state.match_seed, command_count, "%08x" % state.state_hash()]
	var text: String = JSON.stringify(state.to_dict(), "  ")
	if dump.text != text:
		var scroll: float = dump.scroll_vertical
		dump.text = text
		dump.scroll_vertical = scroll


func show_tile(state: MatchState, tile: Vector2i) -> void:
	_tile.text = tr("DEBUG_NO_TILE")
	if state.board.map.contains(tile):
		_tile.text = tr("DEBUG_TILE") % [tile.x, tile.y, state.board.map.at(tile)]


func _label(box: VBoxContainer) -> Label:
	var label: Label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	box.add_child(label)
	return label


func _button(box: VBoxContainer, key: String, pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = tr(key)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	button.pressed.connect(pressed)
	box.add_child(button)
	return button
