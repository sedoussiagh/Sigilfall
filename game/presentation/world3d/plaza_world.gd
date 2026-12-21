class_name PlazaWorld
extends Control
## The plaza in 3D: its ground and the hero of everyone online. The tiles of its map are not drawn: they only say
## where one can walk. Heroes walk in 8 directions, never across the corner of a wall or a pond.
## Names are drawn in 2D on top. Nothing here talks to the relay: PlazaScreen does.

const PICTURE: Shader = preload("res://assets/shaders/picture.gdshader")
const NO_TILE: Vector2i = Vector2i(-1, -1)
## Tiles per second.
const WALK_SPEED: float = 3.0
## Above the feet, where the name is written.
const NAME_HEIGHT: float = 2.3
const NAME_SIZE: int = 15
## Part of a hero that catches the mouse.
const PICK: Vector3 = Vector3(0.7, 1.7, 0.7)
## Zoom levels of WorldCamera used here: the whole plaza, or close to one's own hero.
const ZOOM_FAR: int = 0
const ZOOM_NEAR: int = 2
const MINE: Color = Color("ffd86b")
const OTHER: Color = Color("f3ecdc")
const BUSY: Color = Color("a7b4c2")
const HOVER: Color = Color(1.0, 1.0, 1.0, 0.55)
## Radius of the rings drawn on the ground, in tiles.
const RING: float = 0.38
const RING_POINTS: int = 28
const SELECTED: Color = Color("ffd86b")

var map: MapDef
var camera: WorldCamera = WorldCamera.new()
## Id of the hero the camera follows when close, and that is drawn in gold.
var mine: String = ""
var hovered: Vector2i = NO_TILE
## Id of the hero shown as selected, or "".
var selected: String = ""

var _viewport: SubViewport = SubViewport.new()
var _picture: ShaderMaterial = ShaderMaterial.new()
var _map: WorldMap
var _grid: AStarGrid2D = AStarGrid2D.new()
var _heroes: Dictionary[String, HeroModel] = {}
## Where each hero is now, in tiles (between two tiles while walking).
var _at: Dictionary[String, Vector2] = {}
## Tiles still to walk, the next one first.
var _paths: Dictionary[String, Array] = {}
var _names: Dictionary[String, String] = {}
var _busy: Dictionary[String, bool] = {}
## Per hero, what it says now and for how many seconds more.
var _said: Dictionary[String, Array] = {}


func _ready() -> void:
	_viewport.own_world_3d = true
	GameSettings.apply(_viewport)
	_viewport.add_child(camera)
	SteadyFrames.watch(_viewport)
	add_child(_viewport)
	var picture: TextureRect = TextureRect.new()
	picture.texture = _viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.show_behind_parent = true
	_picture.shader = PICTURE
	picture.material = _picture
	add_child(picture)
	resized.connect(_fit_resolution)
	_fit_resolution()


func setup(layout: MapDef) -> void:
	map = layout
	_map = PlazaScenery.new()
	_map.setup(layout)
	_viewport.add_child(_map)
	_grid.region = Rect2i(Vector2i.ZERO, layout.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for tile: Vector2i in all_tiles():
		_grid.set_point_solid(tile, not layout.is_floor(tile))
	camera.setup(layout.size, size, Rect2(Vector2.ZERO, size))
	camera.set_zoom(ZOOM_FAR, false)


## Renders at the real size of the window.
func _fit_resolution() -> void:
	if not is_inside_tree():
		return
	_viewport.size = Vector2i((size * get_window().get_screen_transform().get_scale().abs()).max(Vector2.ONE * 2.0))
	if map != null:
		camera.setup(map.size, size, Rect2(Vector2.ZERO, size))


func all_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y: int in map.size.y:
		for x: int in map.size.x:
			tiles.append(Vector2i(x, y))
	return tiles


func is_walkable(tile: Vector2i) -> bool:
	return map.contains(tile) and map.is_floor(tile)


## Shortest way on foot, without `from`; empty if there is none.
func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var steps: Array[Vector2i] = []
	if from == to or not is_walkable(from) or not is_walkable(to):
		return steps
	steps.assign(_grid.get_id_path(from, to))
	if not steps.is_empty():
		steps.remove_at(0)
	return steps


## The free tile nearest to `around`, for a hero coming in (a wrong tile from someone else included).
func free_tile(around: Vector2i) -> Vector2i:
	var best: Vector2i = map.center
	var distance: int = 1 << 30
	for tile: Vector2i in all_tiles():
		var gap: Vector2i = (tile - around).abs()
		if is_walkable(tile) and gap.x + gap.y < distance:
			best = tile
			distance = gap.x + gap.y
	return best


func add_hero(id: String, hero: ClassDef, player_name: String, tile: Vector2i, busy: bool) -> void:
	remove_hero(id)
	var model: HeroModel = HeroModel.create(hero.id, 0 if id == mine else 1)
	_heroes[id] = model
	_names[id] = player_name
	_busy[id] = busy
	_at[id] = Vector2(free_tile(tile))
	_paths[id] = []
	model.face_way(Vector3(0, 0, 1))
	_viewport.add_child(model)
	_place(id)


func remove_hero(id: String) -> void:
	if _heroes.has(id):
		_heroes[id].queue_free()
	for table: Dictionary in [_heroes, _at, _paths, _names, _busy, _said]:
		table.erase(id)
	if selected == id:
		selected = ""


func has_hero(id: String) -> bool:
	return _heroes.has(id)


## A bubble over the hero, for a few seconds. A new line replaces the last one.
func say(id: String, text: String) -> void:
	if _heroes.has(id):
		_said[id] = [text, ChatText.bubble_seconds(text)]


func hush(id: String) -> void:
	_said.erase(id)


func is_saying(id: String) -> bool:
	return _said.has(id)


func name_of(id: String) -> String:
	return _names.get(id, "")


func set_busy(id: String, busy: bool) -> void:
	if _busy.has(id):
		_busy[id] = busy
		queue_redraw()


## The tile the hero stands on, or will stand on once its current step is done.
func tile_of(id: String) -> Vector2i:
	var steps: Array = _paths.get(id, [])
	if not steps.is_empty():
		return steps[0]
	return Vector2i(_at.get(id, Vector2(NO_TILE)).round())


## Where the hero will stop.
func goal_of(id: String) -> Vector2i:
	var steps: Array = _paths.get(id, [])
	return steps[-1] if not steps.is_empty() else tile_of(id)


## Walks to `to` from where the hero is. A tile that can't be reached: the hero appears there.
func walk(id: String, to: Vector2i) -> void:
	if not _heroes.has(id):
		return
	var from: Vector2i = tile_of(id)
	var steps: Array[Vector2i] = path(from, to)
	if steps.is_empty() and from != to:
		_at[id] = Vector2(free_tile(to))
		_paths[id] = []
		_place(id)
		return
	# The step under way is finished first.
	var current: Array = _paths[id]
	_paths[id] = ([current[0]] if not current.is_empty() else []) + steps


func _process(delta: float) -> void:
	for id: String in _said.keys():
		_said[id][1] -= delta
		if _said[id][1] <= 0.0:
			_said.erase(id)
	for id: String in _heroes:
		var steps: Array = _paths[id]
		var budget: float = WALK_SPEED * delta
		while budget > 0.0 and not steps.is_empty():
			var next: Vector2 = Vector2(steps[0])
			var gap: Vector2 = next - _at[id]
			if gap.length() <= budget:
				_at[id] = next
				budget -= gap.length()
				steps.pop_front()
			else:
				_at[id] += gap.normalized() * budget
				budget = 0.0
			if gap.length() > 0.0:
				_heroes[id].face_way(Vector3(gap.x, 0.0, gap.y))
		_place(id)
	if _heroes.has(mine):
		var spot: Vector3 = WorldMap.place(_at[mine], map.size)
		if camera.zoom == ZOOM_NEAR:
			camera.look(spot, false)
		_map.reveal([spot], camera.global_position)
	queue_redraw()


func _place(id: String) -> void:
	_heroes[id].position = WorldMap.place(_at[id], map.size)


func zoom_in(near: bool) -> void:
	if _heroes.has(mine):
		camera.look(WorldMap.place(_at[mine], map.size), false)
	camera.set_zoom(ZOOM_NEAR if near else ZOOM_FAR, true)


func turn_camera(steps: int) -> void:
	camera.turn(steps, true)


## The hero under the mouse, or "". One's own hero is never picked.
func hero_at(pixel: Vector2) -> String:
	var at: Vector2 = pixel * _resolution()
	var from: Vector3 = camera.project_ray_origin(at)
	var way: Vector3 = camera.project_ray_normal(at)
	var found: String = ""
	var nearest: float = INF
	for id: String in _heroes:
		if id == mine:
			continue
		var feet: Vector3 = _heroes[id].position
		var hit: Variant = AABB(feet - Vector3(PICK.x * 0.5, 0.0, PICK.z * 0.5), PICK).intersects_ray(from, way)
		if hit != null and from.distance_to(hit) < nearest:
			nearest = from.distance_to(hit)
			found = id
	return found


func tile_at(pixel: Vector2) -> Vector2i:
	if map == null:
		return NO_TILE
	var at: Vector2 = pixel * _resolution()
	var ground: Variant = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if ground == null:
		return NO_TILE
	var tile: Vector2i = Vector2i((Vector2(ground.x, ground.z) + Vector2(map.size) * 0.5).floor())
	return tile if map.contains(tile) else NO_TILE


func _resolution() -> Vector2:
	return Vector2(_viewport.size) / size


func _pixel(at: Vector3) -> Vector2:
	return camera.unproject_position(at) / _resolution()


func _draw() -> void:
	if map == null:
		return
	if is_walkable(hovered):
		_draw_ring(Vector2(hovered), HOVER, 2.0)
	if _heroes.has(mine) and goal_of(mine) != tile_of(mine):
		_draw_ring(Vector2(goal_of(mine)), MINE, 2.0)
	var font: Font = get_theme_default_font()
	for id: String in _heroes:
		var color: Color = MINE if id == mine else (BUSY if _busy[id] else OTHER)
		if id == selected:
			_draw_ring(_at[id], SELECTED, 3.0)
		var text: String = ("⚔ " if _busy[id] else "") + _names[id]
		var head: Vector2 = _pixel(_heroes[id].position + Vector3.UP * NAME_HEIGHT)
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
		var spot: Vector2 = head - Vector2(width * 0.5, 0.0)
		draw_rect(Rect2(spot + Vector2(-6, -NAME_SIZE - 2), Vector2(width + 12, NAME_SIZE + 9)), Color(0.02, 0.05, 0.07, 0.62))
		draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, color)
	# Bubbles last, over every name.
	for id: String in _said:
		var head: Vector2 = _pixel(_heroes[id].position + Vector3.UP * NAME_HEIGHT)
		SpeechBubble.draw(self, head - Vector2(0, NAME_SIZE + 6), _said[id][0], clampf(_said[id][1] * 2.0, 0.0, 1.0))


## A ring on the ground: where the mouse points, where one's hero goes, who is selected. Never a square: no tiles here.
func _draw_ring(at: Vector2, color: Color, width: float) -> void:
	var points: PackedVector2Array = []
	for i: int in RING_POINTS + 1:
		var turn: float = TAU * i / RING_POINTS
		points.append(_pixel(WorldMap.place(at + Vector2(cos(turn), sin(turn)) * RING, map.size) + Vector3.UP * 0.05))
	draw_polyline(points, color, width, true)
