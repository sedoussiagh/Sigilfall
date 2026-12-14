class_name LessonCoach
extends PanelContainer
## The tutorial's band at the top of the board: the goal now, then the next one once it is done.
## Wrong clicks do no harm: they are the rules of a normal match. The spell to cast breathes.

const WIDTH: float = 360.0
const GLOW: Color = Color(1.5, 1.35, 0.85)

var screen: MatchScreen
var _lesson: Dictionary
var _goals: Array = []
var _step: int = 0
var _title: Label
var _text: Label
var _count: Label
var _buttons: HBoxContainer
var _glow: Tween
var _lit: Control


func setup(match_screen: MatchScreen) -> void:
	screen = match_screen
	_lesson = Lessons.all()[screen.options.lesson]
	_goals = _lesson["goals"]
	_build()
	screen.controller.events_applied.connect(_on_events)
	screen.hud.ability_looked.connect(func(id: StringName) -> void:
		if id != &"":
			var looked: Array[GameEvent] = [GameEvent.new(&"look")]
			_on_events(looked))
	_show_step()


func is_done() -> bool:
	return _step >= _goals.size()


func goal() -> String:
	return "" if is_done() else String(_goals[_step])


func _on_events(events: Array[GameEvent]) -> void:
	for event: GameEvent in events:
		if not is_done() and Lessons.reaches(goal(), event.type, event.data, screen.options.local_player):
			_step += 1
			_show_step()


func _build() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.07, 0.1, 0.9)
	box.border_color = Color("d9b978")
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(12)
	add_theme_stylebox_override("panel", box)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	_title = _label(14, Color("d9b978"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(_title)
	_count = _label(13, Color("a7b4c2"))
	top.add_child(_count)
	_text = _label(17, Color("f3ecdc"))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDTH
	column.add_child(_text)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	_buttons.add_theme_constant_override("separation", 8)
	column.add_child(_buttons)


func _show_step() -> void:
	var lessons: int = Lessons.all().size()
	var id: String = _lesson["id"]
	_title.text = tr("LESSON_TITLE") % [screen.options.lesson + 1, lessons, tr("LESSON_" + id)]
	for child: Node in _buttons.get_children():
		child.queue_free()
	_light(&"")
	if is_done():
		_count.text = ""
		_text.text = tr("LESSON_DONE")
		if screen.options.lesson + 1 < lessons:
			_button("LESSON_NEXT", func() -> void: _go(screen.options.lesson + 1))
		_button("LESSON_MENU", func() -> void: screen.menu_requested.emit())
	else:
		_count.text = tr("LESSON_STEP") % [_step + 1, _goals.size()]
		_text.text = tr("LESSON_%s_%d" % [id, _step + 1])
		_button("LESSON_RESTART", func() -> void: _go(screen.options.lesson))
		_button("LESSON_SKIP", func() -> void:
			if screen.options.lesson + 1 < lessons:
				_go(screen.options.lesson + 1)
			else:
				screen.menu_requested.emit())
		if goal().begins_with("cast:"):
			_light(StringName(goal().get_slice(":", 1)))
	reset_size()
	_place()


## Starts this lesson anew, or the next one, in the same window.
func _go(index: int) -> void:
	var next: MatchOptions = Lessons.options(index, screen.options.names[0])
	for field: String in ["lesson", "class_ids", "bot_level", "names", "opponent", "map_id", "use_timer"]:
		screen.options.set(field, next.get(field))
	screen.rematch_requested.emit()


## The spell to cast breathes in the column.
func _light(ability: StringName) -> void:
	if _glow != null:
		_glow.kill()
		_glow = null
	if is_instance_valid(_lit):
		_lit.self_modulate = Color.WHITE
	_lit = screen.hud.ability_buttons.get(ability)
	if _lit == null:
		return
	_glow = _lit.create_tween().set_loops()
	_glow.tween_property(_lit, "self_modulate", GLOW, 0.5).set_trans(Tween.TRANS_SINE)
	_glow.tween_property(_lit, "self_modulate", Color.WHITE, 0.5).set_trans(Tween.TRANS_SINE)


func _place() -> void:
	var area: Rect2 = screen.hud.board_rect()
	# Top right: the board is in the middle and the start tiles at its top and bottom.
	position = Vector2(area.end.x - size.x - 10.0, area.position.y + 8.0)


func _label(font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(key: String, pressed: Callable) -> void:
	var button: Button = Button.new()
	button.text = tr(key)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(pressed)
	_buttons.add_child(button)
