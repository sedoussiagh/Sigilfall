class_name HeroCard
extends Button
## A hero to choose: animated portrait and name. Moves when the mouse is over it.

const SIZE: Vector2 = Vector2(136, 178)
const NAME_HEIGHT: float = 34.0

var hero: StringName
var accent: Color
var _figure: HeroFigure
var _frame: Panel


static func create(def: ClassDef, color: Color, playable: bool) -> HeroCard:
	var card: HeroCard = HeroCard.new()
	card.hero = def.id
	card.accent = color
	card.disabled = not playable
	card.toggle_mode = true
	card.custom_minimum_size = SIZE
	card._build(def, playable)
	return card


func _build(def: ClassDef, playable: bool) -> void:
	var picture: HeroPortrait = HeroPortrait.create(hero, accent, playable)
	picture.position = Vector2(3, 3)
	picture.size = Vector2(SIZE.x - 6.0, SIZE.y - NAME_HEIGHT - 3.0)
	add_child(picture)
	_figure = picture.figure
	var title: Label = LaunchTheme.label(def.display_name, 18, LaunchTheme.IVORY if playable else LaunchTheme.LOCKED, true)
	title.position = Vector2(0, SIZE.y - NAME_HEIGHT - 1.0)
	title.size = Vector2(SIZE.x, NAME_HEIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)
	if not playable:
		var soon: Label = LaunchTheme.label(tr("LAUNCH_SOON"), 13, LaunchTheme.MIST)
		soon.position = Vector2(0, SIZE.y - NAME_HEIGHT - 28.0)
		soon.size = Vector2(SIZE.x, 22)
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(soon)
	_frame = Panel.new()
	_frame.size = SIZE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line: StyleBoxFlat = LaunchTheme.box(Color.TRANSPARENT, accent)
	line.draw_center = false
	line.set_border_width_all(3)
	_frame.add_theme_stylebox_override("panel", line)
	_frame.hide()
	add_child(_frame)
	toggled.connect(func(on: bool) -> void: _frame.visible = on)
	mouse_entered.connect(_on_hover)


func _on_hover() -> void:
	_figure.show_off()
