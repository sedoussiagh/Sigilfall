class_name LaunchDialog
extends Control
## Dark veil and a panel in the middle, with a title and a close button. Esc or a click beside it closes it.

signal closed

const WIDTH: float = 540.0

var content: VBoxContainer = VBoxContainer.new()


func build(screen_size: Vector2, title: String) -> void:
	size = screen_size
	var veil: ColorRect = ColorRect.new()
	veil.color = Color(0.01, 0.03, 0.04, 0.72)
	veil.size = size
	veil.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close())
	add_child(veil)
	var center: CenterContainer = CenterContainer.new()
	center.size = size
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = WIDTH
	panel.add_theme_stylebox_override("panel", LaunchTheme.box(Color(0.03, 0.065, 0.09, 0.97), Color(LaunchTheme.GOLD, 0.7), 26.0, 14))
	center.add_child(panel)
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	var heading: Label = LaunchTheme.label(title, 30, LaunchTheme.GOLD, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)


func close() -> void:
	closed.emit()
	queue_free()


func add_text(text: String, color: Color = LaunchTheme.MIST) -> Label:
	var line: Label = LaunchTheme.label(text, 15, color)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(line)
	return line


func add_button(text: String, pressed: Callable, parent: Control = content) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button


func add_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	content.add_child(row)
	return row


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
