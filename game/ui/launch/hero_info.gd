class_name HeroInfo
extends VBoxContainer
## Who the hero is: name, specialty, description, life, steps and strengths.

const WIDTH: float = 316.0
const PIPS: int = 5
## Strengths out of 5: power, defense, mobility, difficulty. For the player, not used by the rules.
const PROFILE: Dictionary[StringName, Array] = {&"pyra": [5, 2, 4, 4], &"kael": [4, 5, 2, 2],
	&"warden": [3, 4, 3, 3], &"shade": [4, 2, 5, 5], &"nyra": [4, 3, 4, 4], &"morgrave": [5, 1, 3, 3], &"aela": [4, 1, 5, 2], &"ren": [4, 3, 5, 2]}

## Difficulty at most this: shown as a good hero to start with.
const EASY: int = 2
const EASY_COLOR: Color = Color("7be07b")


static func is_easy(hero: StringName) -> bool:
	return PROFILE.get(hero, [3, 3, 3, 3])[3] <= EASY


## A small green tag: "good to start with".
static func easy_tag(font_size: int) -> Label:
	var tag: Label = LaunchTheme.label(TranslationServer.translate("LAUNCH_EASY"), font_size, Color("0c1d10"))
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = EASY_COLOR
	box.set_corner_radius_all(6)
	box.content_margin_left = 6.0
	box.content_margin_right = 6.0
	tag.add_theme_stylebox_override("normal", box)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tag


func show_hero(def: ClassDef, accent: Color) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	custom_minimum_size.x = WIDTH
	add_theme_constant_override("separation", 4)
	add_child(LaunchTheme.label(tr("HERO_%s_role" % def.id).to_upper(), 14, accent.lightened(0.15)))
	if is_easy(def.id):
		var tag: Label = easy_tag(13)
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add_child(tag)
	var title: Label = LaunchTheme.label(def.display_name.to_upper(), 60, LaunchTheme.IVORY, true)
	title.add_theme_color_override("font_shadow_color", Color(accent.darkened(0.5), 0.9))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.add_theme_constant_override("line_spacing", 0)
	add_child(title)
	add_child(LaunchTheme.rule(accent, WIDTH))
	add_child(_gap(6))
	var story: Label = LaunchTheme.label(tr("HERO_%s_story" % def.id), 15, LaunchTheme.IVORY)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size.x = WIDTH
	add_child(story)
	add_child(_gap(8))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.add_child(_number(def.hp, tr("LAUNCH_HP"), Palette.DANGER.lightened(0.25)))
	row.add_child(_number(def.move, tr("LAUNCH_MOVE"), Palette.MP))
	add_child(row)
	add_child(_gap(6))
	var profile: Array = PROFILE.get(def.id, [3, 3, 3, 3])
	for i: int in profile.size():
		add_child(_strength(tr("HERO_STAT_%d" % i), profile[i], accent))


func _number(value: int, title: String, color: Color) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.add_child(LaunchTheme.label(str(value), 26, color, true))
	var text: Label = LaunchTheme.label(title, 13, LaunchTheme.MIST)
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	return row


func _strength(title: String, value: int, accent: Color) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var text: Label = LaunchTheme.label(title, 14, LaunchTheme.MIST)
	text.custom_minimum_size.x = 100
	row.add_child(text)
	var pips: Control = Control.new()
	pips.custom_minimum_size = Vector2(PIPS * 26.0, 20)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.draw.connect(func() -> void:
		for i: int in PIPS:
			LaunchTheme.draw_diamond(pips, Vector2(10.0 + i * 26.0, 11.0), 7.0, accent if i < value else Color(1, 1, 1, 0.13)))
	row.add_child(pips)
	return row


func _gap(height: float) -> Control:
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = height
	return gap
