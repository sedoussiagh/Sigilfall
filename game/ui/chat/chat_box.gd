class_name ChatBox
extends VBoxContainer
## The last lines said, and a field to write one. Enter opens the field, Enter sends, Escape closes it.
## Nothing here goes on the network: `sent` is for whoever owns the box.

signal sent(text: String)

const LINES: int = 7
const WIDTH: float = 360.0
## After this long without news, the lines fade a little, so they don't hide the map.
const QUIET: float = 12.0

var field: LineEdit
var _history: VBoxContainer
var _quiet: float = 0.0


func _ready() -> void:
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	_history = VBoxContainer.new()
	_history.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_history.add_theme_constant_override("separation", 1)
	add_child(_history)
	field = LineEdit.new()
	field.placeholder_text = tr("CHAT_PLACEHOLDER")
	field.max_length = ChatText.MAX
	field.custom_minimum_size = Vector2(WIDTH, 32)
	field.add_theme_font_size_override("font_size", 14)
	field.add_theme_stylebox_override("normal", LaunchTheme.box(Color(0.02, 0.05, 0.07, 0.72), Color(1, 1, 1, 0.12), 6.0))
	field.text_submitted.connect(_submit)
	field.focus_exited.connect(func() -> void: _quiet = 0.0)
	add_child(field)


## Gives the field the keyboard.
func open() -> void:
	field.grab_focus()


func is_writing() -> bool:
	return field.has_focus()


## `color`: of the name. A line from the game itself (who came, who left) has no name.
func add_line(who: String, text: String, color: Color = LaunchTheme.GOLD) -> void:
	var line: RichTextLabel = RichTextLabel.new()
	line.bbcode_enabled = true
	line.fit_content = true
	line.scroll_active = false
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.x = WIDTH
	line.add_theme_font_size_override("normal_font_size", 14)
	line.add_theme_font_size_override("bold_font_size", 14)
	line.add_theme_constant_override("outline_size", 4)
	line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	var said: String = escape(text)
	line.text = ("[b][color=%s]%s[/color][/b]  %s" % [color.to_html(false), escape(who), said]) if who != "" else "[i][color=#a7b4c2]%s[/color][/i]" % said
	_history.add_child(line)
	while _history.get_child_count() > LINES:
		var oldest: Node = _history.get_child(0)
		_history.remove_child(oldest)
		oldest.queue_free()
	_quiet = 0.0


## The text as it is, never as markup: "[" can't open a tag.
static func escape(text: String) -> String:
	return text.replace("[", "[lb]")


func _submit(text: String) -> void:
	var line: String = ChatText.clean(text)
	field.clear()
	field.release_focus()
	if line != "":
		sent.emit(line)


func _process(delta: float) -> void:
	_quiet += delta
	_history.modulate.a = 1.0 if is_writing() or _quiet < QUIET else 0.55


func _input(event: InputEvent) -> void:
	if is_writing() and event.is_action_pressed("ui_cancel"):
		field.clear()
		field.release_focus()
		get_viewport().set_input_as_handled()
