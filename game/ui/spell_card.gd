class_name SpellCard
extends PanelContainer
## What a spell does, beside the column: name and key, then cost, range and wait as small tags,
## then the text with its numbers in color, then the critical chance.

const WIDTH: float = 290.0
## A number, a percent, or a range such as "26 to 34".
const NUMBER: String = "[+-]?\\d+(?: ?%)?(?: (?:to|à) \\d+)?"
## Words around a number that say what it is, in English and French.
const DAMAGE_AFTER: Array[String] = ["damage", "dégâts"]
const SHIELD_BEFORE: Array[String] = ["shield", "bouclier"]
const HEAL_NEAR: Array[String] = ["heal", "soign", "soin", " hp", " pv"]

var _title: Label
var _key: Label
var _tags: HBoxContainer
var _text: RichTextLabel
var _crit: RichTextLabel


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	add_theme_stylebox_override("panel", LaunchTheme.box(Color(Palette.PANEL, 0.97), Color(LaunchTheme.GOLD, 0.7), 12.0))
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 7)
	add_child(lines)
	var head: HBoxContainer = HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(head)
	_title = LaunchTheme.label("", 18, LaunchTheme.GOLD, true)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(_title)
	_key = LaunchTheme.label("", 14, Palette.TEXT)
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key.custom_minimum_size.x = 26.0
	head.add_child(_keycap(_key))
	_tags = HBoxContainer.new()
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tags.add_theme_constant_override("separation", 6)
	lines.add_child(_tags)
	_text = _rich(14)
	lines.add_child(_text)
	_crit = _rich(13)
	lines.add_child(_crit)


## `tags` are pairs of text and edge color.
func show_spell(title: String, key: String, tags: Array[Array], text: String, crit: String) -> void:
	_title.text = title
	_key.text = key
	for old: Node in _tags.get_children():
		old.queue_free()
	for tag: Array in tags:
		_tags.add_child(_tag(tag[0], tag[1]))
	_text.text = colored(text)
	_crit.text = "[color=#%s]%s[/color]" % [Palette.CRITICAL.to_html(false), crit]
	_crit.visible = crit != ""
	reset_size()


## The numbers of a spell text in color: damage red, shield blue, healing green, others bright.
static func colored(text: String) -> String:
	var number: RegEx = RegEx.create_from_string(NUMBER)
	var result: String = ""
	var from: int = 0
	for found: RegExMatch in number.search_all(text):
		var before: String = text.substr(maxi(found.get_start() - 12, 0), mini(found.get_start(), 12)).to_lower()
		var after: String = text.substr(found.get_end(), 12).to_lower()
		var color: Color = Palette.TEXT
		if DAMAGE_AFTER.any(func(word: String) -> bool: return after.contains(word)):
			color = Palette.DANGER
		elif SHIELD_BEFORE.any(func(word: String) -> bool: return before.contains(word)):
			color = Palette.SHIELD
		elif HEAL_NEAR.any(func(word: String) -> bool: return before.contains(word) or after.contains(word)):
			color = Palette.HEAL
		result += text.substr(from, found.get_start() - from)
		result += "[b][color=#%s]%s[/color][/b]" % [color.to_html(false), found.get_string()]
		from = found.get_end()
	return result + text.substr(from)


func _rich(font_size: int) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size.x = WIDTH - 24.0
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("bold_font_size", font_size)
	label.add_theme_color_override("default_color", Palette.TEXT_DIM)
	return label


## A key of the keyboard: a darker edge below, as if raised.
func _keycap(label: Label) -> PanelContainer:
	var cap: PanelContainer = PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box: StyleBoxFlat = LaunchTheme.box(Palette.PANEL_ACTIVE, Palette.TEXT_DIM, 3.0, 5)
	box.border_width_bottom = 3
	box.content_margin_left = 6.0
	box.content_margin_right = 6.0
	cap.add_theme_stylebox_override("panel", box)
	cap.add_child(label)
	return cap


func _tag(text: String, edge: Color) -> PanelContainer:
	var tag: PanelContainer = PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = LaunchTheme.box(Color(Palette.BACKGROUND, 0.8), edge, 2.0, 8)
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	tag.add_theme_stylebox_override("panel", box)
	tag.add_child(LaunchTheme.label(text, 13, edge))
	return tag
