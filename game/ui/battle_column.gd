class_name BattleColumn
extends Control
## Everything about this window's hero on one side of the screen: portrait, HP, AP, MP and spells.
## Thin or wide, on the left or on the right: GameSettings remembers it.

signal ability_pressed(ability_id: StringName)
signal end_turn_pressed
signal menu_pressed
signal log_pressed
signal help_pressed
## The mouse is over this spell, or over none.
signal ability_hovered(ability_id: StringName)
## Wider, thinner, or on the other side.
signal layout_changed

const THIN: float = 88.0
const WIDE: float = 252.0
const EDGE: float = 6.0
const PADDING: float = 8.0
const LOW_HP: float = 0.3
const STATUSES: Array[String] = ["chill", "slow", "root", "power", "haste", "energy", "next_basic_bonus"]
const TOOL: float = 22.0
## In front of a bonus, among the effects on the hero.
const BOON_MARK: String = "◆ "
const SHIELD_ICON: Texture2D = preload("res://assets/icons/ui/shield.svg")

var engine: GameEngine
var hero: StringName
var portrait: HeroPortrait
var end_button: Button
var buttons: Dictionary[StringName, SpellButton] = {}
var tools: Dictionary[StringName, Button] = {}
## Cost of the spell aimed or under the mouse: these points blink.
var cost: int = 0

## Ids of the bonuses of this hero.
var boons: Array = []

var _unit: UnitState
var _ap: int
var _mp: int
var _accent: Color
var _frame: Panel
var _tags: VBoxContainer
var _tags_shown: String = "-"
var _points_y: float
var _time: float


func setup(game_engine: GameEngine) -> void:
	engine = game_engine
	end_button = Button.new()
	end_button.focus_mode = Control.FOCUS_NONE
	end_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_button.add_theme_font_size_override("font_size", 13)
	end_button.pressed.connect(func() -> void: end_turn_pressed.emit())
	add_child(end_button)
	_tool(&"widen", "UI_COLUMN_SIZE", toggle_wide)
	_tool(&"swap", "UI_COLUMN_SIDE", toggle_side)
	_tool(&"menu", "UI_MENU", func() -> void: menu_pressed.emit())
	_tool(&"log", "UI_LOG", func() -> void: log_pressed.emit())
	_tool(&"help", "UI_HELP_BUTTON", func() -> void: help_pressed.emit())
	_tags = VBoxContainer.new()
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tags.add_theme_constant_override("separation", 3)
	add_child(_tags)
	_frame = Panel.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)


func toggle_wide() -> void:
	GameSettings.column_wide = not GameSettings.column_wide
	_layout_chosen()


func toggle_side() -> void:
	GameSettings.column_right = not GameSettings.column_right
	_layout_chosen()


func _layout_chosen() -> void:
	GameSettings.write()
	layout_changed.emit()


func show_unit(unit: UnitState, ap: int, mp: int) -> void:
	_unit = unit
	_ap = ap
	_mp = mp
	if hero != unit.class_id:
		_change_hero(unit.class_id)
	if unit.hp > 0:
		portrait.figure.revive()
	for id: StringName in buttons:
		buttons[id].show_wait(unit.cooldowns[id])
	_show_tags()
	queue_redraw()


func boost(effect: StringName) -> int:
	return _unit.boost(effect) if _unit != null else 0


## The portrait answers what happens to its hero.
func react(event: GameEvent) -> void:
	if _unit == null or event.data.get("player", -1) != _unit.player:
		return
	match event.type:
		&"AbilityCast": portrait.figure.play(HeroModel.clip_for(hero, event.data["ability"], event.data["target"] == _unit.pos))
		&"DamageDealt", &"SigilBurned": portrait.figure.play(&"hit_light")
		&"UnitEliminated": portrait.figure.play(&"death")


## `screen` is the size of the whole HUD.
func arrange(screen: Vector2) -> void:
	var wide: bool = GameSettings.column_wide
	size = Vector2(WIDE if wide else THIN, screen.y - EDGE * 2.0)
	position = Vector2(screen.x - size.x - EDGE if GameSettings.column_right else EDGE, EDGE)
	if portrait == null:
		return
	var inner: float = size.x - PADDING * 2.0
	var y: float = PADDING
	portrait.position = Vector2(PADDING, y)
	portrait.size = Vector2(inner, 132.0 if wide else 72.0)
	_frame.position = portrait.position
	_frame.size = portrait.size
	_points_y = portrait.position.y + portrait.size.y + (30.0 if wide else 5.0)
	y = _points_y + (86.0 if wide else 98.0)
	var per_row: int = 3 if wide else 1
	var side: float = 62.0 if wide else 54.0
	var step: Vector2 = Vector2(inner / per_row, side + (40.0 if wide else 5.0))
	var index: int = 0
	for button: SpellButton in buttons.values():
		button.show_name = wide
		button.place(Vector2(PADDING + step.x * (index % per_row), y + step.y * (index / per_row)), side, step.x)
		index += 1
	y += step.y * ceili(float(index) / per_row) + 3.0
	end_button.position = Vector2(PADDING, y)
	end_button.size = Vector2(inner, 42.0)
	y += 48.0
	_place_tools(wide, inner)
	if wide:
		_tags.position = Vector2(PADDING, y)
	else:
		_tags.position = Vector2(-EDGE - 150.0 if GameSettings.column_right else size.x + EDGE, 56.0)
	_tags.size = Vector2(inner if wide else 150.0, 0)
	if _unit != null:
		_tags_shown = "-"
		_show_tags()
	queue_redraw()


func _place_tools(wide: bool, inner: float) -> void:
	var per_row: int = 5 if wide else 3
	var gap: float = (inner - TOOL * per_row) / (per_row - 1)
	var top: float = size.y - PADDING - (TOOL if wide else TOOL * 2.0 + 4.0)
	var index: int = 0
	for button: Button in tools.values():
		button.position = Vector2(PADDING + (TOOL + gap) * (index % per_row), top + (TOOL + 4.0) * (index / per_row))
		button.size = Vector2(TOOL, TOOL)
		index += 1
	var arrow: TextureRect = tools[&"widen"].get_child(0)
	# The arrow points where the edge of the column will go.
	arrow.flip_h = wide != GameSettings.column_right


func _tool(id: StringName, text_key: String, pressed: Callable) -> void:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tr(text_key)
	button.pressed.connect(pressed)
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = load("res://assets/icons/ui/%s.svg" % id)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.position = Vector2(4, 4)
	icon_rect.size = Vector2.ONE * (TOOL - 8.0)
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon_rect)
	add_child(button)
	tools[id] = button


func _change_hero(id: StringName) -> void:
	hero = id
	_accent = LaunchTheme.ACCENTS.get(id, LaunchTheme.GOLD)
	if portrait != null:
		portrait.queue_free()
	portrait = HeroPortrait.create(id, _accent)
	add_child(portrait)
	move_child(portrait, 0)
	var line: StyleBoxFlat = LaunchTheme.box(Color.TRANSPARENT, _accent, 0.0, 0)
	line.draw_center = false
	_frame.add_theme_stylebox_override("panel", line)
	for button: SpellButton in buttons.values():
		remove_child(button)
		button.queue_free()
	buttons.clear()
	var abilities: Array[AbilityDef] = engine.data.classes[id].abilities
	for i: int in abilities.size():
		_add_spell(abilities[i], Hud.ABILITY_KEYS[i])
	layout_changed.emit()


func _add_spell(ability: AbilityDef, key: Key) -> void:
	var button: SpellButton = SpellButton.create(hero, ability, tr("UI_SPACE") if key == KEY_SPACE else Hud.key_label(key))
	button.pressed.connect(func() -> void: ability_pressed.emit(ability.id))
	button.mouse_entered.connect(func() -> void: ability_hovered.emit(ability.id))
	button.mouse_exited.connect(func() -> void: ability_hovered.emit(&""))
	add_child(button)
	buttons[ability.id] = button


## Effects on the hero, one small label each.
func _show_tags() -> void:
	var texts: Array[String] = []
	for id: StringName in boons:
		texts.append(BOON_MARK + EventText.boon(id))
	for status: String in STATUSES:
		if _unit.get(status) > 0:
			texts.append(EventText.status(status, _unit.get(status)))
	if _unit.has_shadow():
		texts.append(tr("UI_SHADOW") % _unit.shadow_timer)
	if _unit.sigil_stacks > 0:
		texts.append(tr("UI_STACKS") % (_unit.sigil_stacks * engine.rules.sigil_stack_damage))
	if "|".join(texts) == _tags_shown:
		return
	_tags_shown = "|".join(texts)
	for tag: Node in _tags.get_children():
		_tags.remove_child(tag)
		tag.queue_free()
	for text: String in texts:
		var tag: Label = Label.new()
		tag.text = text
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_font_size_override("font_size", 13)
		tag.add_theme_color_override("font_color", LaunchTheme.GOLD if text.begins_with(BOON_MARK) else Palette.SIGIL)
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(Palette.BACKGROUND, 0.85)
		box.set_corner_radius_all(4)
		box.content_margin_left = 6.0
		box.content_margin_right = 6.0
		tag.add_theme_stylebox_override("normal", box)
		tag.size_flags_horizontal = Control.SIZE_SHRINK_END if GameSettings.column_right and not GameSettings.column_wide else Control.SIZE_SHRINK_BEGIN
		_tags.add_child(tag)


func _process(delta: float) -> void:
	if _unit == null:
		return
	_time += delta
	var low: bool = _unit.hp <= _unit.max_hp * LOW_HP
	portrait.self_modulate = Color.WHITE.lerp(Color("ff6a6a"), 0.5 + 0.5 * sin(_time * 5.0)) if low else Color.WHITE
	if cost > 0:
		queue_redraw()


func _draw() -> void:
	var back: StyleBoxFlat = LaunchTheme.box(Color(Palette.PANEL, 0.96), Color(_accent, 0.7), 0.0, 8)
	draw_style_box(back, Rect2(Vector2.ZERO, size))
	if _unit == null:
		return
	var wide: bool = GameSettings.column_wide
	var inner: float = size.x - PADDING * 2.0
	var y: float = _points_y
	if wide:
		_text(EventText.player_name(_unit.player) + " · " + engine.class_of(_unit).display_name, PADDING, y - 10.0, inner - 44.0, 17, Palette.PLAYERS[_unit.player].lightened(0.3))
	draw_hp(self, Rect2(PADDING, y, inner, 18.0 if wide else 9.0), _unit)
	if wide:
		_text("%d / %d" % [_unit.hp, _unit.max_hp], PADDING, y + 14.0, inner, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		y += 24.0
	else:
		_text(str(_unit.hp), PADDING, y + 24.0, inner if _unit.shield == 0 else inner * 0.5, 16, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		if _unit.shield > 0:
			draw_shield(self, Vector2(PADDING + inner * 0.5 + 2.0, y + 12.0), _unit.shield)
		y += 32.0
	if wide:
		var half: float = inner * 0.5
		_points(tr("UI_AP") % _ap, _ap, engine.rules.ap_per_turn, cost, Palette.AP, Rect2(PADDING, y, half - 4.0, 0), 22)
		_points(tr("UI_MP") % _mp, _mp, _unit.move, 0, Palette.MP, Rect2(PADDING + half + 4.0, y, half - 4.0, 0), 22)
		if _unit.shield > 0:
			draw_shield(self, Vector2(PADDING + inner - 40.0, portrait.position.y + portrait.size.y + 7.0), _unit.shield)
	else:
		_points(tr("UI_AP") % _ap, _ap, engine.rules.ap_per_turn, cost, Palette.AP, Rect2(PADDING, y, inner, 0), 18)
		_points(tr("UI_MP") % _mp, _mp, _unit.move, 0, Palette.MP, Rect2(PADDING, y + 31.0, inner, 0), 18)


## A number, and one dot per point. The last `spent` ones blink.
func _points(text: String, left: int, usual: int, spent: int, color: Color, area: Rect2, font_size: int) -> void:
	_text(text, area.position.x, area.position.y + font_size, area.size.x, font_size, color, HORIZONTAL_ALIGNMENT_CENTER)
	var total: int = maxi(left, usual)
	var step: float = minf(12.0, area.size.x / total)
	var at: Vector2 = Vector2(area.get_center().x - step * (total - 1) * 0.5, area.position.y + font_size + 8.0)
	for i: int in total:
		var alpha: float = 1.0
		if i >= left - spent and spent <= left:
			alpha = 0.35 + 0.35 * sin(_time * 8.0)
		if i < left:
			draw_circle(at, 3.6, Color(color, alpha))
		if i >= left - spent or i >= left:
			draw_arc(at, 3.6, 0.0, TAU, 14, Color(color, 0.8) if i < left else Color(Palette.TEXT_DIM, 0.6), 1.0, true)
		at.x += step


func _text(text: String, x: float, y: float, width: float, font_size: int, color: Color, side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(get_theme_default_font(), Vector2(x, y), text, side, width, font_size, 4, Color(0, 0, 0, 0.7))
	draw_string(get_theme_default_font(), Vector2(x, y), text, side, width, font_size, color)


static func draw_hp(on: Control, bar: Rect2, unit: UnitState) -> void:
	on.draw_rect(bar, Color("2c0a0e"))
	on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * unit.hp / unit.max_hp, bar.size.y)), Palette.HP)
	on.draw_rect(bar, Color(0, 0, 0, 0.8), false, 1.0)


static func draw_shield(on: Control, at: Vector2, amount: int) -> void:
	on.draw_texture_rect(SHIELD_ICON, Rect2(at, Vector2(13, 13)), false, Palette.SHIELD)
	on.draw_string(on.get_theme_default_font(), at + Vector2(14, 12), str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.SHIELD)
