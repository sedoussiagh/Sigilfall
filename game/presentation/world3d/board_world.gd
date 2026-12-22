class_name BoardWorld
extends BoardDisplay
## The board in 3D. Bars and texts are drawn in 2D on top.

const PICTURE: Shader = preload("res://assets/shaders/picture.gdshader")
const HEAD: float = 2.1
const CHEST: float = 1.0
## Part of a hero that catches the mouse. Low enough to leave the tile behind it clickable.
const PICK: Vector3 = Vector3(0.56, 0.56, 0.56)
## Head to feet, only while the hero is a target of the aimed spell (seen in a played match:
## a click on the chest aimed at the tile behind). Otherwise that tile behind stays clickable.
const BODY: Vector3 = Vector3(0.5, 1.4, 0.5)
const SHARD_LETTER: float = 1.85
## The beam where the next shard falls: its height, how long it takes to come down from the sky, its sparks,
## and the height of the ghost of the shard that turns in it (its name is written over it).
const BEAM_HIGH: float = 6.0
const BEAM_GROW: float = 0.7
const BEAM_SPARKS: int = 7
const BEAM_GHOST: float = 2.3
const SHARD_SIZE: float = 1.35
const SHARD_GREATER_SIZE: float = 1.55
## Abilities without anything flying to the target.
const NO_BOLT: Array[StringName] = [
	&"comet", &"frozen_wall", &"shatter", &"glide", &"blizzard", &"shadow_step", &"shadow_swap",
	&"blast_jump", &"nova", &"trap", &"shadow_burst", &"shockwave", &"recall", &"vault", &"lightning_rod", &"arc",
	&"red_waltz", &"black_rush", &"quench", &"sentence", &"blood_tithe", &"crimson_harvest",
	&"leap", &"arrow_rain", &"wolf_trap", &"crossing", &"wind_blade", &"flying_slash",
	&"ember_rain", &"fire_wall", &"ground_slam", &"frost_step", &"tidal_wave", &"surf"]
const GLIDE: StringName = &"glide"
const CHAIN: StringName = &"chain_hook"
## Height of a jump: this much, and this much more per tile, up to JUMP_TOP.
const JUMP_BASE: float = 1.1
const JUMP_PER_TILE: float = 0.5
const JUMP_TOP: float = 2.8
## Flies to its target: the camera looks at the whole way, the hero high above it.
const LEAP: StringName = &"tyrants_fall"
## Tiles the camera moves at strength 1.
const SHAKE: float = 0.2
## Longest side of the name of an ultimate on the screen, and how long it stays after the hit (share of the time before).
const TITLE_SIZE: int = 46
const TITLE_STAYS: float = 0.55
## Spells whose camera goes to the enemy, not to the hero.
const ON_TARGET: Array[StringName] = [&"assassinate"]
## The winner stands on the left of the last screen: this far from the middle, in tiles.
const ASIDE: float = 2.1
const BAR: Vector2 = Vector2(46.0, 6.0)
## A name over its health bar, in pixels: two of them never overlap (seen in melee: "Alice" over "Joueur 2").
const PLATE: Vector2 = Vector2(84.0, 30.0)
## Sigil stacks: runes that turn around the hero, at this height and distance, this many turns a second.
const ORBIT: Vector3 = Vector3(1.15, 0.6, 0.3)
const RUNE_SIZE: float = 0.75
## A new rune comes from this far and closes in.
const RUNE_IN: Vector2 = Vector2(2.2, 0.45)

## Part of the view not covered by the HUD. Set before adding to the tree; empty = everything.
var free_area: Rect2
var camera: WorldCamera = WorldCamera.new()
var marks: TileMarks
var effects: TileEffects
var objects: TileObjects
var props: TileProps
var fx: SpellFx

var _viewport: SubViewport = SubViewport.new()
var _map: WorldMap
var _heroes: Array[HeroModel] = []
## Landing place of a push or a dash. Built before the fight, where a late frame isn't seen.
var _ghosts: Array[HeroModel] = [null, null]
var _shards: Dictionary[Vector2i, MeshInstance3D] = {}
## Under each shard: its glow on the floor, a light column and three sparks going round.
var _shard_glows: Dictionary[Vector2i, Node3D] = {}
## One per shard type, shared by its shards.
var _shard_materials: Dictionary[StringName, ShaderMaterial] = {}
## The beam and its parts: shaft, core, disc and dashed ring on the floor, a wave going out, falling sparks, the ghost shard.
var _beam: Node3D
var _beam_shaft: MeshInstance3D
var _beam_core: MeshInstance3D
var _beam_disc: MeshInstance3D
var _beam_ring: MeshInstance3D
var _beam_wave: MeshInstance3D
var _beam_sparks: Node3D
var _beam_ghost: MeshInstance3D
## Where the beam stands now, and since when: it comes down again when it moves.
var _beam_tile: Vector2i = Vector2i(-99, -99)
## Kind of shard the beam has the colors of: &"" before the first one.
var _beam_kind: StringName = &""
var _beam_since: float = -10.0
var _bolt: MeshInstance3D
var _fly_from: Vector3
## Ground run by each hero since its last footstep, and where it was.
var _walked: Array[float] = [0.0, 0.0]
var _feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Blur out from the last hard blow: strength now, and where on the picture.
var _blur: float = 0.0
var _blur_at: Vector3
var _hot: bool = false
## Ground between two footsteps, by way of moving.
const STEP: Dictionary[HeroModel.Move, float] = {HeroModel.Move.WALK: 0.5, HeroModel.Move.DASH: 0.3, HeroModel.Move.PUSH: 0.25}
## Blur of the hardest blow, how fast it goes (per second of shake).
const BLUR: float = 1.0
## Heat over a burning tile, against the one of a spell.
const TILE_HEAT: float = 0.45
## Color of the last spell cast: the hero it hits flashes in it.
var _hit_color: Color = Color.WHITE
## Size of a flying ball against its glow.
const BALL_HEART: float = 0.5
var _ball: Mesh
## Between Kael and what his hook holds.
var _chain: MeshInstance3D
var _chain_from: int = -1
var _time: float
var _animated: bool = false
## Whose turn the camera last framed.
var _framed: int = -1
var _picture: ShaderMaterial = ShaderMaterial.new()
## The ultimate being shown: its name, how dark the world is, how visible the name is.
var _title: String
var _title_color: Color
## Smaller, under the name of a hero who comes in.
var _title_player: String
## Nothing but the world on the screen: no bar, no name over the heads.
var _bare: bool = false
var _title_weight: float = 0.0
var _staging: Tween
var _shake: float = 0.0
var _shake_length: float = 1.0
## Per hero, its three runes, and how many were shown last.
var _runes: Array[Array] = [[], []]
var _rune_count: Array[int] = [0, 0]
var _rune_age: Array[float] = [1.0, 1.0]


func _ready() -> void:
	super._ready()
	if not free_area.has_area():
		free_area = Rect2(Vector2.ZERO, size)
	_viewport.own_world_3d = true
	GameSettings.apply(_viewport)
	_viewport.add_child(camera)
	SteadyFrames.watch(_viewport)
	add_child(_viewport)
	var picture: TextureRect = TextureRect.new()
	picture.texture = _viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.show_behind_parent = true
	_picture.shader = PICTURE
	picture.material = _picture
	add_child(picture)
	get_window().size_changed.connect(_fit_resolution)
	_fit_resolution()


## Renders at the real size of the window, not at the size the interface was designed for.
func _fit_resolution() -> void:
	_viewport.size = Vector2i((size * get_window().get_screen_transform().get_scale().abs()).max(Vector2.ONE * 2.0))


func show_state(state: MatchState) -> void:
	if _map == null or _map.map != state.board.map:
		_build(state)
	for unit: UnitState in state.units:
		if unit.hp > 0:
			_heroes[unit.player].revive()
	_chain_from = -1
	super.show_state(state)
	_animated = true


func _build(state: MatchState) -> void:
	if _map != null:
		for node: Node in [_map, marks, effects, objects, props, fx, _beam, _bolt, _chain] + _heroes + _ghosts + _shards.values() + _shard_glows.values():
			if node != null:
				node.queue_free()
		_heroes.clear()
		_shards.clear()
		_shard_glows.clear()
		_ghosts = [null, null]
	var map: MapDef = state.board.map
	_build_map(map)
	marks = TileMarks.create(map.size)
	effects = TileEffects.create(map.size)
	objects = TileObjects.create(map.size)
	props = TileProps.create(map)
	fx = SpellFx.new()
	_chain = Toon.instance(Toon.cylinder(0.045, 0.045, 1.0, 6), Toon.material(Color("c9ced8")))
	_chain.hide()
	_ball = Toon.sphere(0.16, 12)
	_make_beam()
	_bolt = Toon.instance(_ball, null)
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.hide()
	for unit: UnitState in state.units:
		_heroes.append(HeroModel.create(unit.class_id, unit.player))
		SpellFx.make_shapes(unit.class_id)
		_heroes.back().set_bounce(_map.bounce())
		_runes[unit.player] = []
		for i: int in 3:
			var rune: MeshInstance3D = SpellFx.mote(SpellFx.VIOLET)
			rune.scale = Vector3.ONE * RUNE_SIZE
			rune.hide()
			_heroes.back().add_child(rune)
			_runes[unit.player].append(rune)
		_rune_count[unit.player] = 0
		_ghosts[unit.player] = HeroModel.create(unit.class_id, unit.player, true)
		_ghosts[unit.player].hide()
		if unit.class_id == &"shade":
			objects.prepare_shadow(unit)
	for node: Node in [marks, effects, objects, props, fx, _beam, _bolt, _chain] + _heroes + _ghosts:
		_viewport.add_child(node)
	fx.ambient(map.id, Vector2(map.size) * 0.5)
	camera.setup(map.size, size, free_area)
	camera.zoom = 0 if GameSettings.reduce_motion else WorldCamera.DUEL
	_framed = -1


func _build_map(layout: MapDef) -> void:
	_map = TacticalMap.new() if GameSettings.tactical else ScenicMap.new()
	_map.setup(layout)
	_viewport.add_child(_map)
	for hero: HeroModel in _heroes:
		hero.set_bounce(_map.bounce())
	var tints: Array[Color] = _map.grade_tints()
	_picture.set_shader_parameter("shadow_tint", Vector3(tints[0].r, tints[0].g, tints[0].b))
	_picture.set_shader_parameter("light_tint", Vector3(tints[1].r, tints[1].g, tints[1].b))


## Tactical mode on or off, from GameSettings. The heroes and the marks stay.
func rebuild_map() -> void:
	_map.queue_free()
	_build_map(shown.board.map)
	props.rebuild(shown.board)
	refresh()


func fit(area: Rect2) -> void:
	free_area = area
	if _map != null:
		camera.setup(_map.map.size, size, free_area)
		refresh()


func turn_camera(steps: int, animated: bool = true) -> void:
	camera.turn(steps, animated)
	refresh()


func zoom_camera(steps: int, animated: bool = true) -> void:
	camera.set_zoom(camera.zoom + steps, animated)
	refresh()


func refresh() -> void:
	if shown == null or _map == null:
		return
	for player: int in 2:
		_place_hero(player)
		_heroes[player].set_armed(not shown.units[player].is_spear_planted())
		_heroes[player].set_active(shown.phase == MatchState.Phase.TURN and shown.active_player == player)
	marks.update(highlights, hovered)
	effects.update(shown.board)
	objects.instant = not _animated
	objects.update(shown, visible_traps(), unit_tiles)
	props.instant = not _animated
	props.update(shown.board)
	_place_ghost()
	_place_shards()
	if shown.active_unit().is_placed():
		camera.look(_spot(Vector2(shown.active_unit().pos)), _animated)
	_frame_duel()
	_reveal()
	queue_redraw()


## The two heroes and every tile the player can click now. The whole board until they are both on it.
func _frame_duel() -> void:
	var tiles: Array[Vector2i] = []
	if shown.units[0].is_placed() and shown.units[1].is_placed():
		tiles = [shown.units[0].pos, shown.units[1].pos]
	else:
		tiles = [Vector2i.ZERO, shown.board.map.size - Vector2i.ONE]
	var heroes: Rect2 = _ground_of(tiles)
	tiles.append_array(highlights.reachable.keys())
	tiles.append_array(highlights.targets)
	camera.frame(heroes, _ground_of(tiles), _framed != shown.active_player, _animated)
	_framed = shown.active_player


func _ground_of(tiles: Array[Vector2i]) -> Rect2:
	var area: Rect2i = Rect2i(tiles[0], Vector2i.ONE)
	for tile: Vector2i in tiles:
		area = area.merge(Rect2i(tile, Vector2i.ONE))
	return Rect2(Vector2(area.position) - Vector2(shown.board.map.size) * 0.5, Vector2(area.size))


func center_of(tile: Vector2) -> Vector2:
	return _pixel(_spot(tile))


## A hero's body counts as its tile, even where it hides the tile behind.
func tile_at(pixel: Vector2) -> Vector2i:
	if shown == null:
		return NO_TILE
	var at: Vector2 = pixel * _resolution()
	var from: Vector3 = camera.project_ray_origin(at)
	var way: Vector3 = camera.project_ray_normal(at)
	var tile: Vector2i = NO_TILE
	var ground: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, way)
	if ground != null:
		var half: Vector2 = Vector2(shown.board.map.size) * 0.5
		tile = Vector2i((Vector2(ground.x, ground.z) + half).floor())
		if not shown.board.map.contains(tile):
			tile = NO_TILE
	var aimed: bool = highlights != null and not highlights.targets.is_empty() and not highlights.targets.has(tile)
	for unit: UnitState in shown.units:
		if unit.is_placed():
			var box: Vector3 = BODY if aimed and highlights.targets.has(unit.pos) else PICK
			var corner: Vector3 = _spot(Vector2(unit.pos)) - Vector3(box.x * 0.5, 0.0, box.z * 0.5)
			if AABB(corner, box).intersects_ray(from, way) != null:
				return unit.pos
	return tile


func begin_cast(player: int, ability_id: StringName, target: Vector2i, duration: float) -> void:
	if duration <= 0.0:
		return
	var hero: HeroModel = _heroes[player]
	var from: Vector3 = hero.position + Vector3.UP * CHEST
	var to: Vector3 = _spot(Vector2(target)) + Vector3.UP * CHEST
	hero.face(to)
	hero.cast(ability_id, target == shown.units[player].pos, duration)
	var spell_key: StringName = "%s_%s" % [hero.class_id, ability_id]
	_hit_color = SpellFx.color_of(spell_key, true)
	if ability_id != &"basic" or SpellFx.BOLTS.has(spell_key):
		hero.charge(SpellFx.color_of(spell_key, true), duration * 0.6)
	var ultimate: bool = is_ultimate(player, ability_id)
	if ultimate:
		_stage(player, ability_id, target, duration)
	# The effect itself lasts as long as for any spell.
	_show_spell(player, ability_id, target, duration, duration * (HeroModel.IMPACT / HeroModel.ULTIMATE if ultimate else 1.0))
	if ability_id == CHAIN:
		var thrown: Tween = _chain.create_tween()
		thrown.tween_interval(duration * 0.6)
		thrown.tween_callback(func() -> void: _chain_from = player)
	if not ultimate and MapDef.distance(shown.units[player].pos, target) > 1 and not ability_id in NO_BOLT:
		var key: StringName = "%s_%s" % [hero.class_id, ability_id]
		var shape: Array = SpellFx.BOLTS.get(key, [1.0, 0.0, SpellFx.color_of(key, true)])
		_bolt.material_override = Toon.flat(Color.WHITE.lerp(shape[2], 0.55))
		_bolt.position = from
		_bolt.basis = Basis.IDENTITY
		_bolt.mesh = _ball
		if SpellFx.POINTED.has(key):
			_bolt.mesh = SpellFx.pointed(key)
			_bolt.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
		# A ball is only the heart of the glow its trail draws around it.
		_bolt.scale = Vector3.ONE * shape[0] * (1.0 if SpellFx.POINTED.has(key) else BALL_HEART)
		var tween: Tween = _bolt.create_tween()
		tween.tween_interval(duration * 0.6)
		tween.tween_callback(func() -> void:
			var start: Vector3 = hero.hand_position()
			_bolt.position = start
			_fly_from = start
			fx.launch(start, shape[2], duration * 0.5)
			fx.carry_light(_bolt, shape[2], 0.8 + shape[0] * 0.7, duration * 0.35))
		tween.tween_callback(_bolt.show)
		tween.tween_callback(func() -> void: fx.trail(_bolt, shape[2], shape[0], duration * 0.35, shape[3] if shape.size() > 3 else SpellFx.Bit.SPARK))
		tween.tween_method(_fly_out.bind(to, shape[1]), 0.0, 1.0, duration * 0.35)
		tween.tween_callback(_bolt.hide)


## What some spells draw on the ground or on their target, when they hit.
func _show_spell(player: int, ability_id: StringName, target: Vector2i, duration: float, length: float) -> void:
	var here: Vector2i = shown.units[player].pos
	var key: StringName = "%s_%s" % [shown.units[player].class_id, ability_id]
	var path: Array[Vector3] = _path_of(player, ability_id, target)
	var at: Vector3 = _struck_by(player, ability_id, target, path)
	fx.prepare(key, path, at, duration)
	_after(duration, fx.hit.bind(key, path, at, length))
	if ability_id == GLIDE:
		var tiles: Array[Vector2i] = Targeting.slide_tiles(shown, here, target - here)
		if not tiles.is_empty():
			_after(duration, objects.trail.bind(Vector2(here), Vector2(tiles.back()), duration))


## The world gets dark, the camera comes near the hero, the name of the spell appears. All of it goes when it hits.
func _stage(player: int, ability_id: StringName, target: Vector2i, duration: float) -> void:
	_title_player = ""
	_title = tr("ABILITY_%s_%s" % [shown.units[player].class_id, ability_id]).to_upper()
	_title_color = _heroes[player].accent()
	if _staging != null:
		_staging.kill()
	_staging = create_tween()
	_staging.tween_method(_darken, 0.0, 1.0, duration * 0.35)
	_staging.tween_interval(duration * 0.6)
	_staging.tween_method(_darken, 1.0, 0.0, duration * 0.3)
	_staging.parallel().tween_method(_show_title, 1.0, 0.0, duration * 0.4).set_delay(duration * TITLE_STAYS)
	if GameSettings.reduce_motion:
		return
	var focus: Vector3 = _spot(Vector2(target)) if ability_id in ON_TARGET else _heroes[player].position
	if ability_id == LEAP:
		focus = (_heroes[player].position + _spot(Vector2(target))) * 0.5 + Vector3.UP * HeroModel.LEAP_HEIGHT * 0.75
	camera.close_up(focus, duration * 0.6)
	_after(duration * 0.96, func() -> void: camera.end_close_up(duration * 0.45))


func _darken(weight: float) -> void:
	_map.dim(weight)
	_picture.set_shader_parameter("gloom", weight)
	# The name comes with the dark, but leaves later.
	if weight > _title_weight:
		_title_weight = weight
	queue_redraw()


func _show_title(weight: float) -> void:
	_title_weight = weight
	queue_redraw()


func _draw_title() -> void:
	if _title_weight <= 0.0:
		return
	var middle: Vector2 = Vector2(free_area.get_center().x, free_area.end.y - 92.0)
	var wide: float = LaunchTheme.title_font().get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
	var reach: float = (wide * 0.5 + 60.0) * (0.6 + 0.4 * _title_weight)
	for side: float in [-1.0, 1.0]:
		var line: PackedVector2Array = [middle + Vector2(0, 16), middle + Vector2(side * reach, 16)]
		draw_polyline_colors(line, [Color(_title_color, _title_weight), Color(_title_color, 0.0)], 3.0, true)
	var at: Vector2 = middle - Vector2(wide * 0.5, 0.0)
	_text(middle + Vector2(0, 34), _title_player, 20, Color(Palette.TEXT, _title_weight))
	draw_string_outline(LaunchTheme.title_font(), at, _title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, 10, Color(0.02, 0.02, 0.05, 0.85 * _title_weight))
	draw_string(LaunchTheme.title_font(), at, _title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, Color(_title_color, _title_weight))


## From the hero to the end of the spell: the whole line for Inferno, else the target.
func _path_of(player: int, ability_id: StringName, target: Vector2i) -> Array[Vector3]:
	var here: Vector2i = shown.units[player].pos
	var path: Array[Vector3] = [_spot(Vector2(here))]
	var hero: ClassDef = classes.get(shown.units[player].hero)
	var ability: AbilityDef = hero.ability(ability_id) if hero != null else null
	if ability != null and ability.has_op("damage_line"):
		for tile: Vector2i in Targeting.line_tiles(shown, here, target - here, ability.targeting["length"]):
			path.append(_spot(Vector2(tile)))
	else:
		path.append(_spot(Vector2(target)))
	return path


## Where a spell strikes: the tile clicked. For a line, which any of its tiles can aim: the enemy on it, else its end.
func _struck_by(player: int, ability_id: StringName, target: Vector2i, path: Array[Vector3]) -> Vector3:
	var hero: ClassDef = classes.get(shown.units[player].hero)
	var ability: AbilityDef = hero.ability(ability_id) if hero != null else null
	if ability == null or not ability.has_op("damage_line") or path.size() < 2:
		return _spot(Vector2(target))
	var enemy: Vector3 = _spot(Vector2(shown.units[1 - player].pos))
	return enemy if enemy in path else path.back()


## Leaves from the hand, wherever it is when the spell goes.
func _fly_out(weight: float, to: Vector3, height: float) -> void:
	_fly(weight, _fly_from, to, height)
	# Pointed things look where they go, along the curve too.
	if _bolt.mesh != _ball:
		var ahead: Vector3 = _fly_from.lerp(to, minf(1.0, weight + 0.05)) + Vector3.UP * sin(minf(1.0, weight + 0.05) * PI) * height
		if ahead.distance_to(_bolt.position) > 0.001:
			_bolt.basis = Basis(Quaternion(Vector3.UP, (ahead - _bolt.position).normalized())) * Basis.from_scale(_bolt.scale)


func _fly(weight: float, from: Vector3, to: Vector3, height: float) -> void:
	_bolt.position = from.lerp(to, weight) + Vector3.UP * sin(weight * PI) * height


func _after(delay: float, action: Callable) -> void:
	var tween: Tween = objects.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(action)


func end_cast() -> void:
	_bolt.hide()


func begin_strike(tile: Vector2i, duration: float) -> void:
	for strike: Dictionary in shown.board.strikes:
		if duration > 0.0 and strike["pos"] == tile and strike.has("way") and strike["owner"] == shown.active_player:
			var line: Array[Vector3] = []
			for under: Vector2i in shown.board.tiles_under(strike):
				line.append(_spot(Vector2(under)))
			effects.drop_sword(shown.board.middle_of(strike), duration)
			_after(duration, fx.hit.bind(&"sentence_lands", line, line[line.size() / 2], duration))
			return
	if duration > 0.0:
		effects.fall(tile, duration)
		_after(duration, fx.comet_lands.bind(_spot(Vector2(tile)), 1.0, duration))


func begin_entrance(player: int, duration: float) -> void:
	var hero: HeroModel = _heroes[player]
	_bare = true
	_title = classes[hero.class_id].display_name.to_upper()
	_title_player = "%s · %s" % [EventText.player_name(player), EventText.style_name(classes[shown.units[player].hero])]
	_title_color = hero.accent()
	# Mostly towards us, a little towards the enemy.
	var to_us: Vector3 = (camera.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	hero.face(hero.position + to_us * 1.5 + hero.position.direction_to(_heroes[1 - player].position))
	_heroes[1 - player].face(hero.position)
	if _staging != null:
		_staging.kill()
	_staging = create_tween()
	_staging.tween_method(_show_title, 0.0, 1.0, duration * 0.25).set_delay(duration * 0.15)
	_staging.tween_interval(duration * 0.4)
	_staging.tween_method(_show_title, 1.0, 0.0, duration * 0.2)
	camera.close_up(hero.position, duration * 0.4)
	_after(duration * 0.12, hero.cheer)


func end_entrance(duration: float) -> void:
	_bare = false
	if _staging != null:
		_staging.kill()
	_show_title(0.0)
	for player: int in 2:
		_heroes[player].face(_heroes[1 - player].position)
	camera.end_close_up(duration)


func begin_victory(player: int, duration: float) -> void:
	var hero: HeroModel = _heroes[player]
	_bare = true
	fit(Rect2(Vector2.ZERO, size))
	camera.close_up(hero.position + camera.basis.x * ASIDE, duration)
	hero.face(hero.position + camera.basis.z)
	hero.cheer()
	hero.jump(duration * 0.5, 0.8)
	# A column of its light, then bursts of its color and gold, more and more spread, as fireworks.
	fx.pillar(hero.position, hero.accent(), 0.5, duration * 3.0)
	fx.light_up(hero.position, hero.accent(), 3.5, duration * 3.0)
	fx.ring(hero.position, SpellFx.GOLD, 2.2, duration * 1.2)
	for i: int in 6:
		_after(duration * (0.3 + i * 0.6), fx.celebrate.bind(hero.position, hero.accent(), duration * 1.6))
		var aside: Vector3 = Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * (1.2 + i * 0.15)
		_after(duration * (0.6 + i * 0.6), fx.burst.bind(hero.position + aside + Vector3.UP * (2.2 + 0.3 * (i % 2)),
			SpellFx.GOLD if i % 2 == 0 else hero.accent(), SpellFx.Bit.SPARK, 1.3, 22, duration * 1.4))
	fx.embers(hero.position + Vector3.UP * 0.4, SpellFx.GOLD, 1.6, 30, duration * 6.0)


func begin_explosion(tile: Vector2i, duration: float) -> void:
	if duration > 0.0:
		fx.barrel_blows(_spot(Vector2(tile)), duration)


func begin_fall(tile: Vector2i, direction: Vector2i, tiles: Array[Vector2i], duration: float) -> void:
	if duration <= 0.0:
		return
	props.topple(tile, direction, duration)
	for hit: Vector2i in tiles:
		_after(duration * 0.95, fx.rubble.bind(_spot(Vector2(hit)), duration))


func begin_crumble(tile: Vector2i, duration: float) -> void:
	if duration > 0.0:
		fx.crumble(_spot(Vector2(tile)), duration)


## The spear flies back to the hand.
func begin_spear_back(player: int, from: Vector2i, duration: float) -> void:
	if duration <= 0.0:
		return
	var here: Vector3 = _heroes[player].position + Vector3.UP * CHEST
	var there: Vector3 = _spot(Vector2(from)) + Vector3.UP * CHEST
	_bolt.material_override = Toon.flat(_heroes[player].accent())
	_bolt.mesh = SpellFx.pointed(&"nyra_spear_throw")
	_bolt.position = there
	_bolt.scale = Vector3.ONE
	_bolt.basis = Basis(Quaternion(Vector3.UP, (there - here).normalized()))
	_bolt.show()
	fx.trail(_bolt, _heroes[player].accent(), 1.0, duration)
	fx.beam(there, here, _heroes[player].accent(), 0.2, duration * 2.0)
	var tween: Tween = _bolt.create_tween()
	tween.tween_method(_fly.bind(there, here, 0.0), 0.0, 1.0, duration)
	tween.tween_callback(_bolt.hide)


func begin_trap(tile: Vector2i, player: int, duration: float) -> void:
	if duration <= 0.0:
		return
	if shown.units[player].class_id == &"aela":
		fx.jaws_close(_spot(Vector2(tile)), duration)
	else:
		fx.trap_springs(_spot(Vector2(tile)), duration)


func begin_jump(player: int, duration: float, tiles: int) -> void:
	if duration > 0.0:
		_heroes[player].jump(duration, clampf(JUMP_BASE + JUMP_PER_TILE * tiles, HeroModel.JUMP_HEIGHT, JUMP_TOP))


func show_landing(player: int, ability_id: StringName, duration: float) -> void:
	var key: StringName = "%s_%s_lands" % [shown.units[player].class_id, ability_id]
	if duration > 0.0 and SpellFx.HIT.has(key):
		var at: Vector3 = _heroes[player].position
		fx.hit(key, [at], at, duration)


func show_cut(player: int, target: int, ability_id: StringName, duration: float) -> void:
	var key: StringName = "%s_%s_cuts" % [shown.units[player].class_id, ability_id]
	if duration > 0.0 and SpellFx.HIT.has(key):
		var path: Array[Vector3] = [_heroes[player].position, _heroes[target].position]
		fx.hit(key, path, path[1], duration)


func begin_leap(player: int, duration: float) -> void:
	if duration > 0.0:
		_heroes[player].leap(duration)


func show_hit(player: int, duration: float, from: Vector2i = NO_TILE, power: float = 0.0) -> void:
	if duration <= 0.0:
		return
	var hero: HeroModel = _heroes[player]
	var away: Vector3 = Vector3.ZERO if from == NO_TILE else hero.position - _spot(Vector2(from))
	_blur_at = hero.position + Vector3.UP * CHEST
	hero.hit(duration, Vector3(away.x, 0.0, away.z), power, _hit_color if from != NO_TILE else Color.WHITE)
	fx.blood(hero.position, power, duration * 1.4)


func show_critical(player: int, duration: float) -> void:
	super(player, duration)
	if duration <= 0.0:
		return
	var chest: Vector3 = _heroes[player].position + Vector3.UP * CHEST
	fx.star(chest, Palette.CRITICAL, 1.1, duration)
	fx.flash(chest, Palette.CRITICAL, 0.7, duration * 0.5)
	fx.burst(chest, SpellFx.YOLK, SpellFx.Bit.SPARK, 1.5, 22, duration * 0.45)


## Stone bits and dust where the hero meets the obstacle, and cracks under it.
func show_collision(player: int, way: Vector2i, duration: float) -> void:
	if duration <= 0.0:
		return
	var side: Vector3 = Vector3(way.x, 0.0, way.y) * 0.48
	var foot: Vector3 = _heroes[player].position + side
	fx.burst(foot + Vector3.UP * 0.7, SpellFx.STONE, SpellFx.Bit.SHARD, 1.4, 24, duration * 2.0)
	fx.burst(foot + Vector3.UP * 0.2, SpellFx.DUST, SpellFx.Bit.PUFF, 0.9, 10, duration * 3.0)
	fx.star(foot + Vector3.UP * 0.8, Color.WHITE, 1.3, duration)
	fx.cracks(foot, SpellFx.STONE, 0.7, duration * 6.0)


## The hero sways over the edge; pebbles fall into the chasm.
func begin_push(player: int, from: Vector2i, to: Vector2i, duration: float) -> void:
	if duration <= 0.0 or not shown.units[player].is_placed():
		return
	var hero: HeroModel = _heroes[player]
	var start: Vector3 = _spot(Vector2(from))
	var way: Vector3 = _spot(Vector2(to)) - start
	if way == Vector3.ZERO:
		# Blocked at once: still thrown a little away from the enemy.
		way = (start - _heroes[1 - player].position) * Vector3(1.0, 0.0, 1.0)
	if way == Vector3.ZERO:
		return
	hero.shove(way, duration)
	fx.burst(start + Vector3.UP * 0.15, SpellFx.DUST, SpellFx.Bit.PUFF, 0.7, 8, duration * 2.5)
	if from == to:
		return
	# Skids on landing: a ring of dust and grit thrown ahead.
	_after(duration * 0.85, func() -> void:
		var landing: Vector3 = _spot(Vector2(to))
		fx.ring(landing, SpellFx.DUST, 0.9, duration * 1.6)
		fx.burst(landing + way.normalized() * 0.3 + Vector3.UP * 0.1, SpellFx.DUST, SpellFx.Bit.PUFF, 0.8, 9, duration * 3.0)
		fx.burst(landing + Vector3.UP * 0.1, SpellFx.STONE, SpellFx.Bit.SHARD, 0.5, 5, duration * 2.0))


func face_foes() -> void:
	for player: int in 2:
		if shown.units[player].is_placed() and shown.units[1 - player].is_placed():
			_heroes[player].face_way(_spot(unit_tiles[1 - player]) - _spot(unit_tiles[player]))


func show_round_won(player: int, duration: float) -> void:
	if duration <= 0.0 or shown.units[player].hp <= 0:
		return
	var hero: HeroModel = _heroes[player]
	hero.face(hero.position + camera.basis.z)
	hero.cheer()
	fx.celebrate(hero.position, hero.accent(), duration * 0.8)


func show_brink(player: int, way: Vector2i, duration: float) -> void:
	if duration <= 0.0:
		return
	var hero: HeroModel = _heroes[player]
	var lip: Vector3 = hero.position + Vector3(way.x, 0.0, way.y) * 0.5
	fx.burst(lip, SpellFx.STONE, SpellFx.Bit.SHARD, 0.5, 9, duration * 1.4)
	fx.burst(lip + Vector3.UP * 0.1, SpellFx.DUST, SpellFx.Bit.PUFF, 0.6, 6, duration)
	if not GameSettings.reduce_motion:
		hero.teeter(Vector3(way.x, 0.0, way.y), duration)


## A column of the shard's color, bits all around.
func show_shard_taken(player: int, type: StringName, duration: float) -> void:
	if duration <= 0.0:
		return
	var color: Color = Palette.SHARDS.get(type, Palette.SIGIL)
	var at: Vector3 = _heroes[player].position
	fx.pillar(at, color, 0.55, duration * 2.2)
	fx.burst(at + Vector3.UP * CHEST, color, SpellFx.Bit.SHARD, 1.2, 14, duration * 1.6)
	fx.ring(at, color, 0.9, duration)
	fx.light_up(at, color, 1.6, duration * 2.0)


func shake(strength: float, duration: float) -> void:
	if duration > 0.0 and not GameSettings.reduce_motion:
		_shake = maxf(_shake, strength)
		_shake_length = duration
		if GameSettings.quality != GameSettings.Quality.LOW:
			_blur = maxf(_blur, strength * BLUR)


## Bars and texts are outside the 3D scene: they go on.
func hold(still: bool) -> void:
	_viewport.process_mode = Node.PROCESS_MODE_DISABLED if still else Node.PROCESS_MODE_INHERIT


func close_up(player: int, duration: float, slow: float) -> void:
	fx.slow_down(slow)
	if duration > 0.0 and not GameSettings.reduce_motion:
		camera.close_up(_heroes[player].position, duration)


func end_close_up(duration: float) -> void:
	camera.end_close_up(duration)


func _shake_camera(delta: float) -> void:
	if _shake <= 0.0:
		return
	_shake = maxf(0.0, _shake - delta / _shake_length)
	var reach: float = SHAKE * _shake * _shake
	camera.h_offset = sin(_time * 71.0) * reach
	camera.v_offset = cos(_time * 93.0) * reach
	queue_redraw()


func begin_turn(_player: int) -> void:
	fx.age_marks()


## Dust under the feet every few steps; nothing for a hero put somewhere else at once.
func _bend_grass() -> void:
	var feet: PackedVector3Array = [Vector3.ONE * 1000.0, Vector3.ONE * 1000.0]
	for player: int in mini(_heroes.size(), 2):
		if _heroes[player].visible:
			feet[player] = _heroes[player].position
	if _map != null:
		_map.push_grass(feet)


func _leave_footsteps() -> void:
	for player: int in _heroes.size():
		var hero: HeroModel = _heroes[player]
		var moved: float = hero.position.distance_to(_feet[player])
		_feet[player] = hero.position
		if not hero.visible or moved > 1.0 or moved < 0.0005:
			_walked[player] = 0.0
			continue
		_walked[player] += moved
		var kind: HeroModel.Move = hero.move_kind()
		if _walked[player] >= STEP[kind]:
			_walked[player] = 0.0
			fx.footstep(hero.position, kind, hero.accent())


## The blur after a blow and the air over fire, given to the shader of the picture.
func _bend_picture(delta: float) -> void:
	if _blur > 0.0:
		_blur = maxf(0.0, _blur - delta / maxf(0.05, _shake_length * 0.5))
		_picture.set_shader_parameter("blur", _blur * _blur)
		_picture.set_shader_parameter("blur_at", _uv(_blur_at))
	var places: Array[Array] = fx.hot_places()
	if shown != null:
		for tile: Vector2i in shown.board.fire.keys().slice(0, SpellFx.HEAT_PLACES):
			places.append([_spot(Vector2(tile)) + Vector3.UP * 0.6, 0.7, TILE_HEAT])
	if places.is_empty() and not _hot:
		return
	_hot = not places.is_empty()
	var heat: PackedVector4Array = PackedVector4Array()
	heat.resize(SpellFx.HEAT_PLACES)
	var high: float = maxf(1.0, _viewport.size.y)
	for i: int in mini(places.size(), SpellFx.HEAT_PLACES):
		var at: Vector3 = places[i][0]
		if camera.is_position_behind(at):
			continue
		var side: Vector3 = at + camera.global_basis.x * places[i][1]
		var radius: float = camera.unproject_position(at).distance_to(camera.unproject_position(side)) / high
		var where: Vector2 = _uv(at)
		heat[i] = Vector4(where.x, where.y, radius, places[i][2])
	_picture.set_shader_parameter("heat", heat)
	_picture.set_shader_parameter("aspect", float(_viewport.size.x) / high)


## Where a point is on the 3D picture, from 0 to 1.
func _uv(at: Vector3) -> Vector2:
	return camera.unproject_position(at) / Vector2(_viewport.size).max(Vector2.ONE)


func begin_death(player: int, duration: float) -> void:
	if duration > 0.0:
		_heroes[player].die(duration)
		fx.fall(_heroes[player].position, _heroes[player].accent(), duration)


func begin_move(player: int, to: Vector2i, kind: HeroModel.Move) -> void:
	_heroes[player].set_move(kind)
	if kind != HeroModel.Move.PUSH:
		_heroes[player].face(_spot(Vector2(to)))


func _place_hero(player: int) -> void:
	var unit: UnitState = shown.units[player]
	var hero: HeroModel = _heroes[player]
	hero.visible = unit.is_placed() and unit_alpha[player] > 0.0
	if hero.visible:
		hero.position = _spot(unit_tiles[player])
		hero.set_fade(unit_alpha[player])
		# Rooted only comes from ice (Shatter, or chill reaching 3): all the crystals.
		hero.set_chill(0 if unit.hp <= 0 else HeroModel.FROST_MAX if unit.root > 0 else unit.chill)
		if hero.set_shield(unit.shield > 0) and unit.hp > 0:
			var look: Array = hero.shield_burst()
			fx.burst(hero.position + Vector3.UP * 0.9, look[0], look[1], 1.1, 18, 0.6)


func _place_ghost() -> void:
	for player: int in 2:
		var wanted: bool = highlights.ghost != NO_TILE and highlights.ghost_player == player
		_ghosts[player].visible = wanted
		if wanted:
			_ghosts[player].position = _spot(Vector2(highlights.ghost))


func _place_shards() -> void:
	var board: BoardState = shown.board
	for tile: Vector2i in _shards.keys():
		if not board.shards.has(tile):
			_shards[tile].queue_free()
			_shards.erase(tile)
			_shard_glows[tile].queue_free()
			_shard_glows.erase(tile)
	for tile: Vector2i in board.shards:
		if not _shards.has(tile):
			var greater: bool = board.shards[tile]["greater"]
			var type: StringName = StringName(board.shards[tile]["type"])
			_shards[tile] = Toon.instance(PropKit.load_kit(ScenicMap.KIT)[&"shard_greater" if greater else &"shard"], null, _spot(Vector2(tile)))
			_shards[tile].scale = Vector3.ONE * (SHARD_GREATER_SIZE if greater else SHARD_SIZE)
			# Surface 0 is the crystal, surface 1 its outline.
			_shards[tile].set_surface_override_material(0, _shard_material(type))
			_viewport.add_child(_shards[tile])
			_shard_glows[tile] = _shard_glow(Palette.SHARDS.get(type, Palette.SIGIL), greater)
			_shard_glows[tile].position = _spot(Vector2(tile))
			_viewport.add_child(_shard_glows[tile])
	_beam.visible = not board.beam.is_empty()
	if not _beam.visible:
		_beam_tile = Vector2i(-99, -99)
		return
	_beam.position = _spot(Vector2(board.beam["pos"]))
	if board.beam["pos"] != _beam_tile:
		_beam_tile = board.beam["pos"]
		_beam_since = _time
	# New materials only for a new kind of shard: making them took 10 to 20 ms, at every step of a turn.
	var kind: StringName = StringName(board.beam["type"])
	if kind == _beam_kind:
		return
	_beam_kind = kind
	var color: Color = Palette.SHARDS[kind]
	_beam_shaft.material_override = Toon.flat(Color(color, 0.32), true)
	_beam_core.material_override = Toon.flat(Color(color.lightened(0.5), 0.45), true)
	_beam_disc.material_override = Toon.flat(Color(color.darkened(0.1), 0.35))
	_beam_ring.material_override = Toon.flat(color.darkened(0.25))
	_beam_wave.material_override = Toon.flat(Color(color.lightened(0.3), 0.8), true)
	# Surface 0 is the crystal, surface 1 its outline: the same crystal as the shard that will land.
	_beam_ghost.set_surface_override_material(0, _shard_material(kind))
	var spark: StandardMaterial3D = Toon.flat(color.lightened(0.6), true)
	for bit: Node in _beam_sparks.get_children():
		(bit as MeshInstance3D).material_override = spark


func _make_beam() -> void:
	_beam_kind = &""
	_beam = Node3D.new()
	_beam.hide()
	_beam_shaft = Toon.instance(Toon.cylinder(0.36, 0.22, BEAM_HIGH), null)
	_beam_core = Toon.instance(Toon.cylinder(0.08, 0.05, BEAM_HIGH, 8), null)
	_beam_disc = Toon.instance(Toon.cylinder(0.46, 0.46, 0.01, 24), null, Vector3.UP * 0.02)
	_beam_ring = Toon.instance(Toon.ring(0.36, 0.46, 8), null, Vector3.UP * 0.03)
	_beam_wave = Toon.instance(Toon.ring(0.38, 0.44), null, Vector3.UP * 0.04)
	_beam_ghost = Toon.instance(PropKit.load_kit(ScenicMap.KIT)[&"shard"], null, Vector3.UP * BEAM_GHOST)
	_beam_sparks = Node3D.new()
	for i: int in BEAM_SPARKS:
		var bit: MeshInstance3D = Toon.instance(_ball, null, Vector3.FORWARD.rotated(Vector3.UP, TAU * i * 0.382) * 0.2)
		bit.scale = Vector3.ONE * 0.22
		_beam_sparks.add_child(bit)
	for part: Node3D in [_beam_shaft, _beam_core, _beam_disc, _beam_ring, _beam_wave, _beam_ghost, _beam_sparks]:
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beam.add_child(part)
	for bit: Node in _beam_sparks.get_children():
		(bit as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The beam comes down from the sky, then breathes: sparks fall along it, a wave goes out from where the shard lands,
## the ghost of the shard turns in it.
func _move_beam() -> void:
	var grow: float = 1.0 - pow(1.0 - clampf((_time - _beam_since) / BEAM_GROW, 0.0, 1.0), 3.0)
	var breath: float = sin(_time * 3.0)
	for shaft: MeshInstance3D in [_beam_shaft, _beam_core]:
		# The top stays in the sky while it grows down.
		shaft.scale = Vector3(1.0 + 0.1 * breath, maxf(grow, 0.001), 1.0 + 0.1 * breath)
		shaft.position.y = BEAM_HIGH - BEAM_HIGH * 0.5 * grow
	(_beam_shaft.material_override as StandardMaterial3D).albedo_color.a = 0.26 + 0.1 * breath
	_beam_ring.rotation.y = _time * 0.8
	_beam_disc.scale = Vector3.ONE * grow * (1.0 + 0.06 * breath)
	var wave: float = fmod(_time, 1.3) / 1.3
	_beam_wave.scale = Vector3.ONE * (0.7 + 1.3 * wave) * grow
	(_beam_wave.material_override as StandardMaterial3D).albedo_color.a = 0.8 * (1.0 - wave)
	var bits: Array[Node] = _beam_sparks.get_children()
	for i: int in bits.size():
		var bit: Node3D = bits[i]
		var y: float = BEAM_HIGH - fmod(_time * 2.2 + i * BEAM_HIGH / bits.size(), BEAM_HIGH)
		bit.visible = y > BEAM_HIGH * (1.0 - grow)
		bit.position = Vector3.FORWARD.rotated(Vector3.UP, i * 2.4 + _time * 1.5) * 0.22 + Vector3.UP * y
	_beam_ghost.scale = Vector3.ONE * SHARD_SIZE * 0.8 * grow
	_beam_ghost.position.y = BEAM_GHOST + 0.12 * sin(_time * 2.0)
	_beam_ghost.rotation.y = _time * 1.2


## The glow of a shard: a disc and a ring on the floor, a soft column, three sparks. Children in this order.
func _shard_glow(color: Color, greater: bool) -> Node3D:
	var glow: Node3D = Node3D.new()
	var reach: float = 1.25 if greater else 1.0
	var parts: Array[MeshInstance3D] = [
		Toon.instance(Toon.cylinder(0.42 * reach, 0.42 * reach, 0.01, 24), Toon.flat(Color(color.darkened(0.15), 0.35)), Vector3.UP * 0.02),
		Toon.instance(Toon.ring(0.32 * reach, 0.42 * reach, 6 if greater else 1), Toon.flat(color.darkened(0.25)), Vector3.UP * 0.03),
		Toon.instance(Toon.cylinder(0.28 * reach, 0.1, 1.5, 12), Toon.flat(Color(color, 0.16), true), Vector3.UP * 0.75)]
	for part: MeshInstance3D in parts:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.add_child(part)
	var orbit: Node3D = Node3D.new()
	orbit.position = Vector3.UP * 0.8
	for i: int in 3:
		var spark: MeshInstance3D = Toon.instance(_ball, Toon.flat(color.lightened(0.5), true),
			Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0) * 0.42 * reach)
		spark.scale = Vector3.ONE * 0.28
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orbit.add_child(spark)
	glow.add_child(orbit)
	return glow


## The shard hits the floor: light, a ring and bits of its color.
func show_shard_landed(tile: Vector2i, type: StringName, duration: float) -> void:
	if duration <= 0.0:
		return
	var color: Color = Palette.SHARDS.get(type, Palette.SIGIL)
	var at: Vector3 = _spot(Vector2(tile))
	fx.pillar(at, color, 0.45, duration * 1.6)
	fx.flash(at + Vector3.UP * 0.6, color, 1.0, duration)
	fx.ring(at, color, 1.1, duration * 1.4)
	fx.burst(at + Vector3.UP * 0.5, color, SpellFx.Bit.SHARD, 1.0, 12, duration * 1.6)
	fx.light_up(at, color, 1.4, duration * 1.8)


func _shard_material(type: StringName) -> ShaderMaterial:
	if not _shard_materials.has(type):
		_shard_materials[type] = Toon.material(Palette.SHARDS[type], 0.45, false)
	return _shard_materials[type]


func _reveal() -> void:
	var points: Array[Vector3] = []
	for player: int in 2:
		if shown.units[player].is_placed():
			points.append(_heroes[player].position + Vector3.UP * 0.3)
	_map.reveal(points, camera.position)
	props.reveal(points, camera.position)


func _process(delta: float) -> void:
	_time += delta
	for tile: Vector2i in _shards:
		_shards[tile].rotation.y = _time * 1.5
		_shards[tile].position.y = 0.75 + sin(_time * 2.0 + tile.x) * 0.07
		var glow: Node3D = _shard_glows[tile]
		glow.get_child(1).scale = Vector3.ONE * (1.0 + sin(_time * 3.0 + tile.y) * 0.08)
		glow.get_child(3).rotation.y = -_time * 2.2
	if _beam != null and _beam.visible:
		_move_beam()
	_hold_chain()
	_turn_runes(delta)
	_shake_camera(delta)
	_leave_footsteps()
	_bend_grass()
	_bend_picture(delta)
	if camera.is_moving() and shown != null:
		_reveal()
		queue_redraw()


## Sigil stacks turn around their hero; a new one closes in from afar.
func _turn_runes(delta: float) -> void:
	if shown == null:
		return
	var speed: float = ORBIT.z * (0.4 if GameSettings.reduce_motion else 1.0)
	for player: int in _heroes.size():
		var unit: UnitState = shown.units[player]
		var count: int = unit.sigil_stacks if unit.hp > 0 and unit_alpha[player] >= 1.0 else 0
		if count > _rune_count[player]:
			_rune_age[player] = 0.0
		_rune_count[player] = count
		_rune_age[player] = minf(1.0, _rune_age[player] + delta / RUNE_IN.y)
		var hero: HeroModel = _heroes[player]
		for i: int in _runes[player].size():
			var rune: MeshInstance3D = _runes[player][i]
			rune.visible = i < count
			if not rune.visible:
				continue
			var reach: float = ORBIT.y
			if i == count - 1:
				reach = lerpf(RUNE_IN.x, ORBIT.y, ease(_rune_age[player], 0.4))
			var angle: float = _time * TAU * speed + TAU * i / 3.0 - hero.rotation.y
			rune.position = Vector3(sin(angle) * reach, ORBIT.x + sin(_time * 2.0 + i) * 0.06, cos(angle) * reach)


## The chain follows the bolt, then the unit it pulls.
func _hold_chain() -> void:
	if _chain == null:
		return
	_chain.visible = _chain_from >= 0
	if not _chain.visible:
		return
	var from: Vector3 = _heroes[_chain_from].position + Vector3.UP * CHEST
	var to: Vector3 = _bolt.position if _bolt.visible else _heroes[1 - _chain_from].position + Vector3.UP * CHEST
	var length: float = from.distance_to(to)
	if length > 0.05:
		_chain.position = (from + to) * 0.5
		_chain.basis = Basis(Quaternion(Vector3.UP, (to - from) / length)) * Basis.from_scale(Vector3(1.0, length, 1.0))


func _gui_input(event: InputEvent) -> void:
	super._gui_input(event)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_camera(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_camera(-1)


func _draw() -> void:
	if shown == null:
		return
	if _bare:
		_draw_title()
		return
	for tile: Vector2i in shown.board.shards:
		_shard_name(_pixel(_spot(Vector2(tile)) + Vector3.UP * SHARD_LETTER), shown.board.shards[tile]["type"])
	var beam: Dictionary = shown.board.beam
	if not beam.is_empty():
		_shard_name(_pixel(_spot(Vector2(beam["pos"])) + Vector3.UP * (BEAM_GHOST + 0.75)), beam["type"])
	for strike: Dictionary in shown.board.strikes:
		_text(_pixel(_spot(Vector2(shown.board.middle_of(strike))) + Vector3.UP * 0.3), "-%d" % strike["amount"], 17, Palette.DANGER.lightened(0.3))
	for tile: Vector2i in shown.board.walls:
		_draw_wall_state(tile, _pixel(_spot(Vector2(tile)) + Vector3.UP * (TileObjects.WALL_HEIGHT + 0.25)))
	for tile: Vector2i in shown.board.props:
		_draw_pillar_state(tile, _pixel(_spot(Vector2(tile)) + Vector3.UP * (TileProps.PILLAR_HEIGHT + 0.2)))
	_draw_turns_left()
	_draw_title()
	for player: int in 2:
		if shown.units[player].is_placed() and unit_alpha[player] > 0.0:
			_draw_health(player, Rect2(_above(unit_tiles[player]) - BAR * 0.5, BAR))
			_draw_name(player, _above(unit_tiles[player]) - Vector2(0, 15))
	for tile: Vector2i in highlights.labels:
		var empty: bool = shown.unit_at(tile) == null
		var height: float = 0.35 + TileProps.HEIGHTS.get(shown.board.props.get(tile, {}).get("kind", ""), 0.0)
		var anchor: Vector2 = _pixel(_spot(Vector2(tile)) + Vector3.UP * height) if empty else _above(Vector2(tile)) - Vector2(0, 34)
		_text(anchor, highlights.labels[tile], 17, Palette.TEXT)


## The name of a shard over it, in its color.
func _shard_name(at: Vector2, type: String) -> void:
	_text(at, tr("SHARD_%s" % type), 15, Palette.SHARDS.get(StringName(type), Palette.TEXT).lightened(0.4))


func _above(tile: Vector2) -> Vector2:
	var at: Vector2 = _pixel(_spot(tile) + Vector3.UP * HEAD)
	for player: int in 2:
		if unit_tiles[player] == tile:
			return at + _lift(player, at)
	return at


func _ice_on_heroes() -> bool:
	return true


func _float_from(tile: Vector2) -> Vector2:
	var at: Vector2 = _above(tile)
	for player: int in 2:
		if unit_tiles[player] != tile and shown.units[player].is_placed() and unit_alpha[player] > 0.0:
			var other: Vector2 = _above(unit_tiles[player])
			if absf(other.x - at.x) < PLATE.x and other.y < at.y and at.y - other.y <= PLATE.y + 1.0:
				at.y = other.y
	return at


## Of two heroes close on screen, the one behind (higher) has its plate raised above the other one.
func _lift(player: int, at: Vector2) -> Vector2:
	var other: UnitState = shown.units[1 - player]
	if not other.is_placed() or unit_alpha[1 - player] <= 0.0 or not shown.units[player].is_placed():
		return Vector2.ZERO
	var near: Vector2 = _pixel(_spot(unit_tiles[1 - player]) + Vector3.UP * HEAD)
	var gap: Vector2 = (at - near).abs()
	if gap.x >= PLATE.x or gap.y >= PLATE.y or at.y > near.y or (at.y == near.y and player == 1):
		return Vector2.ZERO
	return Vector2(0.0, -(PLATE.y - gap.y))


func _spot(tile: Vector2) -> Vector3:
	return WorldMap.place(tile, shown.board.map.size)


func _pixel(at: Vector3) -> Vector2:
	return camera.unproject_position(at) / _resolution()


## Pixels of the 3D picture per pixel of this control.
func _resolution() -> Vector2:
	return Vector2(_viewport.size) / size
