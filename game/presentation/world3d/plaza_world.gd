class_name PlazaWorld
extends Control
## The plaza in 3D: the Sanctuary of Sigils (doc 19) and the hero of everyone online, in one fixed view, as a map of
## Dofus. The tiles of its map are not drawn: they only say where one can walk. Heroes walk in 8 directions, never across the corner of a wall or a pond.
## Names are drawn in 2D on top. Nothing here talks to the relay: PlazaScreen does.

const PICTURE: Shader = preload("res://assets/shaders/picture.gdshader")
const NO_TILE: Vector2i = Vector2i(-1, -1)
## Tiles per second.
const WALK_SPEED: float = 3.0
## A way longer than this many tiles is run, faster, with the clip of the dash.
const RUN_FROM: int = 3
const RUN_SPEED: float = 5.5
## Above the feet, where the name is written.
const NAME_HEIGHT: float = 2.3
const NAME_SIZE: int = 15
## Part of a hero that catches the mouse.
const PICK: Vector3 = Vector3(0.7, 1.7, 0.7)
## Zoom levels of WorldCamera used here: the whole plaza, or close to one's own hero.
## The fixed view: the island fills a 16:9 window from this far (the camera of tools/blender/plaza_blockout.py).
const DISTANCE: float = 45.0
## The view looks a little north of the middle of the island.
const FOCUS: float = 0.3
## Distance of the view at each zoom, and how fast it gets there.
const ZOOMS: Array[float] = [1.0, 0.66, 0.42]
const ZOOM_SPEED: float = 7.0
## Places one walks to and uses, and how near (pixels) a click must be to the middle of one.
const USABLE: Array[String] = ["dummy", "lectern"]
const PLACE_HEIGHT: float = 1.0
const PLACE_REACH: float = 46.0
const PLACE_NAME_HEIGHT: float = 2.9
const MINE: Color = Color("ffd86b")
const OTHER: Color = Color("f3ecdc")
const BUSY: Color = Color("a7b4c2")
## Radius of the rings drawn on the ground, in tiles.
const RING: float = 0.38
const RING_POINTS: int = 28
const SELECTED: Color = Color("ffd86b")

var map: MapDef
var camera: WorldCamera = WorldCamera.new()
## Id of the hero the camera follows when close, and that is drawn in gold.
var mine: String = ""
## The tile under the mouse (not drawn: the ring shows only once clicked).
var hovered: Vector2i = NO_TILE
## 0: the whole Sanctuary; higher: closer, following one's hero.
var zoom: int = 0
## Id of the hero shown as selected, or "".
var selected: String = ""
## name -> tile of the places of the map ("places" of plaza.map.json).
var places: Dictionary[String, Vector2i] = {}
## The usable place under the mouse, or "".
var hovered_place: String = ""
var _scale: float = 1.0
var _focus: Vector3 = Vector3.ZERO
## Ids of the heroes who run on their way now.
var _running: Dictionary[String, bool] = {}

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
	# The camera stays 19 m away or more: a near plane far out keeps the depth fine enough
	# for the flat layers of the ground (the Sigil flickered with the default 0.05).
	camera.near = 2.0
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
	_focus = _home()
	_map = SanctuaryScenery.new()
	_map.setup(layout)
	_viewport.add_child(_map)
	_grid.region = Rect2i(Vector2i.ZERO, layout.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for tile: Vector2i in all_tiles():
		_grid.set_point_solid(tile, not layout.is_floor(tile))
	_frame()


## Renders at the real size of the window.
func _fit_resolution() -> void:
	if not is_inside_tree():
		return
	_viewport.size = Vector2i((size * get_window().get_screen_transform().get_scale().abs()).max(Vector2.ONE * 2.0))
	_frame()


## The whole Sanctuary at zoom 0; a narrower window steps back to keep its sides. Closer, the view follows one's hero.
func _frame() -> void:
	var aspect: float = size.x / maxf(size.y, 1.0)
	camera.basis = Basis(Vector3.UP, WorldCamera.YAW_START) * Basis(Vector3.RIGHT, -WorldCamera.PITCH)
	camera.position = _focus + camera.basis.z * DISTANCE * maxf(1.0, (16.0 / 9.0) / aspect) * _scale


## Where the whole view looks: a little north of the middle of the island.
func _home() -> Vector3:
	var turn: Basis = Basis(Vector3.UP, WorldCamera.YAW_START)
	return -turn.z * FOCUS


## step: +1 closer, -1 farther. animated false: at once (pictures).
func zoom_by(step: int, animated: bool = true) -> void:
	zoom = clampi(zoom + step, 0, ZOOMS.size() - 1)
	if not animated:
		_scale = ZOOMS[zoom]
		_focus = _focus_wanted()
		_frame()


func _focus_wanted() -> Vector3:
	if zoom == 0 or not _heroes.has(mine):
		return _home()
	return WorldMap.place(_at[mine], map.size) + Vector3.UP * 0.8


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
## Where heroes come in: the top of the stairs.
func arrival() -> Vector2i:
	return places.get("arrival", map.center)


## Off the island: the arrival.
func free_tile(around: Vector2i) -> Vector2i:
	var best: Vector2i = arrival()
	if not is_walkable(around):
		around = arrival()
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


## Not walking: arrived, or never left.
func is_still(id: String) -> bool:
	return _paths.get(id, []).is_empty()


func remove_hero(id: String) -> void:
	if _heroes.has(id):
		_heroes[id].queue_free()
	for table: Dictionary in [_heroes, _at, _paths, _names, _busy, _said, _running]:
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
	_running[id] = _paths[id].size() > RUN_FROM
	_heroes[id].set_move(HeroModel.Move.DASH if _running[id] else HeroModel.Move.WALK)


func _process(delta: float) -> void:
	for id: String in _said.keys():
		_said[id][1] -= delta
		if _said[id][1] <= 0.0:
			_said.erase(id)
	for id: String in _heroes:
		var steps: Array = _paths[id]
		var budget: float = (RUN_SPEED if _running.get(id, false) else WALK_SPEED) * delta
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
	var weight: float = minf(1.0, delta * ZOOM_SPEED)
	_scale = lerpf(_scale, ZOOMS[zoom], weight)
	_focus = _focus.lerp(_focus_wanted(), weight)
	_frame()
	queue_redraw()


func _place(id: String) -> void:
	_heroes[id].position = WorldMap.place(_at[id], map.size)


## The usable place drawn at this pixel, or "".
func place_at(pixel: Vector2) -> String:
	for place: String in USABLE:
		if places.has(place) and pixel.distance_to(_pixel(_place_point(place, PLACE_HEIGHT))) < PLACE_REACH:
			return place
	return ""


func _place_point(place: String, height: float) -> Vector3:
	return WorldMap.place(Vector2(places[place]), map.size) + Vector3.UP * height


## The walkable tile nearest to a place, from where one uses it.
func near_place(place: String) -> Vector2i:
	var best: Vector2i = PlazaWorld.NO_TILE
	var distance: float = INF
	for tile: Vector2i in all_tiles():
		var gap: float = Vector2(tile - places[place]).length()
		if is_walkable(tile) and gap < distance:
			best = tile
			distance = gap
	return best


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
	if hovered_place != "":
		var text: String = tr("PLAZA_PLACE_" + hovered_place.to_upper())
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE + 3).x
		var spot: Vector2 = _pixel(_place_point(hovered_place, PLACE_NAME_HEIGHT)) - Vector2(width * 0.5, 0.0)
		draw_rect(Rect2(spot + Vector2(-8, -NAME_SIZE - 5), Vector2(width + 16, NAME_SIZE + 13)), Color(0.02, 0.05, 0.07, 0.75))
		draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE + 3, MINE)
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
