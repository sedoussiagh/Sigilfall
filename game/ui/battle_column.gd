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
## How long the stars kept from the last turn shine, and the delay between two of them.
const KEPT_TIME: float = 1.8
const KEPT_STAGGER: float = 0.15
const STATUSES: Array[String] = ["chill", "slow", "root", "power", "haste", "energy", "next_basic_bonus", "thirst"]
const TOOL: float = 22.0
## In front of a bonus, among the effects on the hero.
const BOON_MARK: String = "◆ "
const SHIELD_ICON: Texture2D = preload("res://assets/icons/ui/shield.svg")

var engine: GameEngine
var hero: StringName
## With the style.
var _hero_key: StringName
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
var _plate: Relief
var _frame: Relief
## Hollow in the stone that holds the points.
var _well: Relief
var _gauge: Gauge
## Shield, over the portrait.
var _badge: Control
var _tags: VBoxContainer
var _tags_shown: String = "-"
var _points_y: float
var _time: float
## Points kept from the last turn: their stars light up, with where they come from, then it fades.
var _kept: int = 0
var _kept_text: String = ""
var _kept_since: float = -10.0
var _round_turn: int = 0


func setup(game_engine: GameEngine) -> void:
	engine = game_engine
	_plate = Relief.create({"corner": 14.0, "face": Color("232b3f")})
	add_child(_plate)
	_well = Relief.create({"corner": 7.0, "rim": 1.5, "bevel": 3.0, "depth": -1.0, "face": Relief.SUNK, "metal": Relief.IRON})
	add_child(_well)
	_gauge = Gauge.create(13)
	add_child(_gauge)
	end_button = Button.new()
	end_button.focus_mode = Control.FOCUS_NONE
	end_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_button.add_theme_font_size_override("font_size", 13)
	end_button.add_theme_color_override("font_color", Color("fff2cf"))
	end_button.add_theme_constant_override("outline_size", 4)
	end_button.add_theme_color_override("font_outline_color", Color(0.15, 0.07, 0.0, 0.8))
	Relief.dress(end_button, {"corner": 9.0, "rim": 3.0, "face": Color("9a6420")})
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
	_frame = Relief.create({"corner": 4.0, "rim": 4.5, "hollow": true})
	_frame.show_behind_parent = false
	add_child(_frame)
	_badge = Control.new()
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.draw.connect(_draw_badge)
	add_child(_badge)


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
	if _hero_key != unit.hero:
		_hero_key = unit.hero
		_change_hero(unit.class_id)
	if unit.hp > 0:
		portrait.figure.revive()
	for id: StringName in buttons:
		buttons[id].show_wait(unit.cooldowns[id])
	_gauge.show_hp(unit, GameSettings.column_wide)
	_badge.visible = unit.shield > 0
	_badge.queue_redraw()
	_show_tags()
	queue_redraw()


func boost(effect: StringName) -> int:
	return _unit.boost(effect) if _unit != null else 0


## The portrait answers what happens to its hero.
func react(event: GameEvent) -> void:
	if _unit == null or event.data.get("player", -1) != _unit.player:
		return
	match event.type:
		&"AbilityCast":
			var clip: StringName = HeroModel.clip_for(hero, event.data["ability"], event.data["target"] == _unit.pos)
			# The ultimates jump out of this small picture.
			portrait.figure.play(HeroModel.SELF_CLIP if clip.begins_with("ult_") else clip)
		&"DamageDealt", &"SigilBurned": portrait.figure.play(&"hit_light")
		&"TurnStarted": _round_turn = event.data["round_turn"]
		&"TurnReady":
			_kept = event.data.get("saved", 0)
			_kept_text = tr("UI_AP_COMEBACK_SHORT" if _round_turn == 1 else "UI_AP_KEPT_SHORT") % _kept if _kept > 0 else ""
			_kept_since = _time
		&"UnitEliminated": portrait.figure.play(&"death")


## `screen` is the size of the whole HUD.
func arrange(screen: Vector2) -> void:
	var wide: bool = GameSettings.column_wide
	size = Vector2(WIDE if wide else THIN, screen.y - EDGE * 2.0)
	position = Vector2(screen.x - size.x - EDGE if GameSettings.column_right else EDGE, EDGE)
	_plate.cover(Rect2(Vector2.ZERO, size))
	if portrait == null:
		return
	var inner: float = size.x - PADDING * 2.0
	var y: float = PADDING
	portrait.position = Vector2(PADDING, y)
	portrait.size = Vector2(inner, 132.0 if wide else 72.0)
	_frame.cover(portrait.get_rect().grow(1.0))
	_badge.position = portrait.get_rect().end - Vector2(34.0, 34.0)
	_points_y = portrait.position.y + portrait.size.y + (30.0 if wide else 5.0)
	_gauge.position = Vector2(PADDING, _points_y)
	_gauge.size = Vector2(inner, 22.0 if wide else 18.0)
	_well.cover(Rect2(PADDING, _points_y + (28.0 if wide else 22.0), inner, 46.0 if wide else 70.0))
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
		_gauge.show_hp(_unit, wide)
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
	Relief.dress(button, {"corner": 5.0, "rim": 1.8, "bevel": 3.0, "metal": Relief.IRON})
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
	move_child(portrait, _plate.get_index() + 1)
	_plate.change({"metal": Relief.GOLD.lerp(_accent, 0.35)})
	# A button freed under the mouse never says it was left.
	if not buttons.is_empty():
		ability_hovered.emit(&"")
	for button: SpellButton in buttons.values():
		remove_child(button)
		button.queue_free()
	buttons.clear()
	var abilities: Array[AbilityDef] = engine.data.heroes[_hero_key].abilities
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
		var needs: StringName = engine.data.boons[id].needs
		var asleep: bool = needs != &"" and engine.data.heroes[_unit.hero].ability(needs) == null
		# For a spell of another style: kept, does nothing this round (docs/15 section 14).
		texts.append(BOON_MARK + EventText.boon(id) + (tr("UI_BOON_ASLEEP") if asleep else ""))
	for status: String in STATUSES:
		if _unit.get(status) > 0:
			texts.append(EventText.status(status, _unit.get(status)))
	if _unit.has_shadow():
		texts.append(tr("UI_SHADOW") % _unit.shadow_timer)
	if _unit.is_spear_planted():
		texts.append(tr("UI_SPEAR"))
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
	if cost > 0 or _time - _kept_since < KEPT_TIME:
		queue_redraw()


func _draw() -> void:
	if _unit == null:
		return
	var inner: float = size.x - PADDING * 2.0
	if GameSettings.column_wide:
		var title: String = EventText.player_name(_unit.player) + " · " + engine.class_of(_unit).display_name
		Relief.write(self, title, Vector2(PADDING, _points_y - 9.0), inner, 17, Palette.PLAYERS[_unit.player].lightened(0.35))
		var half: float = inner * 0.5
		_points(tr("UI_AP") % _ap, _ap, engine.rules.ap_per_turn, cost, Palette.AP, Rect2(PADDING, _points_y + 30.0, half, 0), 21, true)
		_points(tr("UI_MP") % _mp, _mp, _unit.move, 0, Palette.MP, Rect2(PADDING + half, _points_y + 30.0, half, 0), 21, false)
	else:
		_points(tr("UI_AP") % _ap, _ap, engine.rules.ap_per_turn, cost, Palette.AP, Rect2(PADDING, _points_y + 24.0, inner, 0), 17, true)
		_points(tr("UI_MP") % _mp, _mp, _unit.move, 0, Palette.MP, Rect2(PADDING, _points_y + 57.0, inner, 0), 17, false)


## A number, and one star (AP) or tilted square (MP) per point. The last `spent` ones blink.
func _points(text: String, left: int, usual: int, spent: int, color: Color, area: Rect2, font_size: int, star: bool) -> void:
	Relief.write(self, text, area.position + Vector2(0, font_size), area.size.x, font_size, color.lightened(0.1))
	var total: int = maxi(left, usual)
	var step: float = minf(13.0, (area.size.x - 12.0) / total)
	var radius: float = minf(6.2, step * 0.48)
	var at: Vector2 = Vector2(area.get_center().x - step * (total - 1) * 0.5, area.position.y + font_size + 8.0)
	for i: int in total:
		var blinks: bool = i >= left - spent and i < left and spent <= left
		var dark: float = 0.4 + 0.4 * sin(_time * 8.0) if blinks else 0.0
		var shade: Color = color.lerp(Color(0.2, 0.2, 0.25), dark)
		if star and i >= usual and i < usual + _kept and i < left:
			_draw_kept_star(at, radius, color, i - usual)
		elif star:
			Relief.draw_star(self, at, radius, shade, i < left)
		else:
			Relief.draw_diamond(self, at, radius, shade, i < left)
		at.x += step
	var age: float = _time - _kept_since
	if star and GameSettings.column_wide and _kept > 0 and _kept_text != "" and age < KEPT_TIME:
		var alpha: float = minf(1.0, age / 0.2) * minf(1.0, (KEPT_TIME - age) / 0.4)
		draw_string(get_theme_default_font(), Vector2(area.position.x, at.y + radius + 14.0), _kept_text, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 13,
			Color(color.lightened(0.3), alpha))


## A star kept from the last turn, while it arrives: it pops one after the other, a ring of light goes out of it,
## and the reason is written under the stars (only in the wide column: the thin one has no room, the text over the hero says it).
func _draw_kept_star(at: Vector2, radius: float, color: Color, index: int) -> void:
	var age: float = _time - _kept_since - index * KEPT_STAGGER
	if age < 0.0 or age > KEPT_TIME:
		Relief.draw_star(self, at, radius, color, age >= 0.0)
		return
	var weight: float = age / KEPT_TIME
	var pop: float = 1.0 + 0.9 * maxf(0.0, 1.0 - age / 0.35) * sin(minf(age / 0.35, 1.0) * PI)
	var ring: float = radius * (1.2 + 2.6 * minf(age / 0.6, 1.0))
	draw_arc(at, ring, 0.0, TAU, 24, Color(color.lightened(0.5), maxf(0.0, 1.0 - age / 0.6)), 2.0, true)
	draw_circle(at, radius * 1.7, Color(color, 0.35 * (1.0 - weight)))
	Relief.draw_star(self, at, radius * pop, color.lerp(Color.WHITE, 0.6 * (1.0 - weight)), true)


## A small shield in steel and blue, one half in the light.
func _draw_badge() -> void:
	_badge.draw_texture_rect(SHIELD_ICON, Rect2(0, 2, 38, 38), false, Color(0.02, 0.04, 0.08, 0.9))
	_badge.draw_texture_rect(SHIELD_ICON, Rect2(1, 0, 36, 36), false, Color("c9d6e6"))
	_badge.draw_texture_rect(SHIELD_ICON, Rect2(4, 3, 30, 30), false, Color("2d6fa8"))
	_badge.draw_texture_rect_region(SHIELD_ICON, Rect2(4, 3, 15, 30), Rect2(0, 0, 64, 128), Color("4a9bd8"))
	Relief.write(_badge, str(_unit.shield), Vector2(0, 23), 38, 14, Color.WHITE)


static func draw_shield(on: Control, at: Vector2, amount: int) -> void:
	on.draw_texture_rect(SHIELD_ICON, Rect2(at, Vector2(13, 13)), false, Palette.SHIELD)
	on.draw_string(on.get_theme_default_font(), at + Vector2(14, 12), str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.SHIELD)
