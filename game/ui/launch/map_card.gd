class_name MapCard
extends Button
## A map to choose, drawn small from its tiles. Without a map: chosen at random.

const SIZE: Vector2 = Vector2(59, 50)
const FLOOR: Dictionary[StringName, Color] = {
	&"temple": Color("a79b78"), &"frost": Color("c3d3de"), &"ash": Color("7d675c")}

const PROPS: Dictionary[String, Color] = {
	MapDef.BARREL: Color("c0402a"), MapDef.PILLAR: Color("5d5f68"), MapDef.SLAB: Color("62b4cf")}

var map: MapDef


static func create(layout: MapDef) -> MapCard:
	var card: MapCard = MapCard.new()
	card.map = layout
	card.custom_minimum_size = SIZE
	card.toggle_mode = true
	if layout == null:
		card.text = "?"
		card.add_theme_font_size_override("font_size", 24)
	return card


func _draw() -> void:
	if map != null:
		var tile: float = floorf(minf((size.x - 8.0) / map.size.x, (size.y - 8.0) / map.size.y))
		var corner: Vector2 = ((size - Vector2(map.size) * tile) * 0.5).floor()
		for at: Vector2i in map.all_tiles():
			draw_rect(Rect2(corner + Vector2(at) * tile, Vector2.ONE * tile), _color_of(map.at(at)))
			if map.props.has(at):
				draw_rect(Rect2(corner + Vector2(at) * tile, Vector2.ONE * tile), PROPS[map.props[at]["kind"]])
	if button_pressed:
		draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), LaunchTheme.GOLD, false, 2.0)


func _color_of(tile_char: String) -> Color:
	match tile_char:
		MapDef.WALL: return Color("2b2f36")
		MapDef.CHASM: return Color("2f7f96") if map.theme == &"frost" else Color("0a0d11")
		MapDef.GRASS: return Color("5f9a55")
		MapDef.CENTER: return LaunchTheme.GOLD
		"1": return Palette.PLAYERS[0]
		"2": return Palette.PLAYERS[1]
	return FLOOR.get(map.theme, FLOOR[&"temple"])
