class_name PlazaScenery
extends ScenicMap
## The plaza without tiles: one painted ground, ruins, tall grass and ponds set freely on it, like a map of an
## open world. The tiles of the map are still there, unseen: walls block the way, ponds can't be walked on.

const GROUND: Shader = preload("res://assets/shaders/plaza_ground.gdshader")
const GROUND_BAKE: Shader = preload("res://assets/shaders/plaza_ground_bake.gdshader")
## Pixels of the baked ground per world unit: the joints of the flagstones stay sharp.
const GROUND_PIXELS: int = 64
## A tile of grass gets this many tufts, spread over it and a little beyond.
const TUFTS: int = 5
## A pond is a disc on each of its tiles, wide enough to melt into one shape.
const POND_RADIUS: float = 0.78
const POND_COLORS: Array[Color] = [Color("1d5560"), Color("4a9594")]


func _build_floor() -> void:
	var ground: MeshInstance3D = Toon.instance(Toon.square(0.5), _ground_material())
	ground.scale = Vector3(map.size.x + 0.9, 1.0, map.size.y + 0.9)
	add_child(ground)
	_bake(ground.material_override, Vector2(ground.scale.x, ground.scale.z))
	var obstacles: Array = _colors["obstacles"]
	var tufts: Dictionary[StringName, Array] = {&"grass_01": [], &"grass_02": []}
	var water: ShaderMaterial = _water(POND_COLORS)
	for tile: Vector2i in map.all_tiles():
		var at: Vector3 = place(tile, map.size)
		match map.at(tile):
			MapDef.WALL:
				# Off the grid: turned any way, a little off center, not all the same size.
				var obstacle: MeshInstance3D = Toon.instance(_kit[obstacles[_random.randi() % obstacles.size()]], null,
					at + Vector3(_random.randf_range(-0.12, 0.12), 0.0, _random.randf_range(-0.12, 0.12)))
				obstacle.rotation.y = _random.randf() * TAU
				obstacle.scale = Vector3.ONE * _random.randf_range(0.85, 1.1)
				_add_obstacle(tile, obstacle)
			MapDef.GRASS:
				for i: int in TUFTS:
					var spot: Vector3 = at + Vector3(_random.randf_range(-0.6, 0.6), 0.0, _random.randf_range(-0.6, 0.6))
					var turn: Basis = Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.55, 0.85))
					tufts[&"grass_01" if _random.randf() < 0.5 else &"grass_02"].append(Transform3D(turn, spot))
			MapDef.CHASM:
				var pond: MeshInstance3D = Toon.instance(Toon.cylinder(POND_RADIUS, POND_RADIUS, 0.02, 20), water, at + Vector3.UP * 0.01)
				pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(pond)
	var grass: ShaderMaterial = Toon.material(Color.WHITE, 0.0, false)
	grass.set_shader_parameter("sway", 0.08)
	_grass = grass
	for piece: StringName in tufts:
		_add_many(_kit[piece], grass, _typed(tufts[piece]), [], true)


## Paints the ground once into a picture, then draws the picture: the ground never changes, and painting it
## again for each pixel of each frame cost 3 ms of the graphics chip. Until then, or without a screen, it is painted live.
func _bake(ground: ShaderMaterial, extent: Vector2) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var canvas: SubViewport = SubViewport.new()
	canvas.size = Vector2i(extent * GROUND_PIXELS)
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	var paint: ColorRect = ColorRect.new()
	paint.size = Vector2(canvas.size)
	paint.material = ShaderMaterial.new()
	(paint.material as ShaderMaterial).shader = GROUND_BAKE
	(paint.material as ShaderMaterial).set_shader_parameter("extent", extent)
	canvas.add_child(paint)
	add_child(canvas)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(canvas):
		return
	var picture: Image = canvas.get_texture().get_image()
	canvas.queue_free()
	if picture == null or picture.is_empty():
		return
	picture.generate_mipmaps()
	ground.set_shader_parameter("baked", ImageTexture.create_from_image(picture))
	ground.set_shader_parameter("use_baked", true)


func _ground_material() -> ShaderMaterial:
	var ground: ShaderMaterial = ShaderMaterial.new()
	ground.shader = GROUND
	return ground


## No row of steps around: the ground ends in a soft bank of earth.
func _build_border() -> void:
	var bank: MeshInstance3D = Toon.instance(Toon.box(Vector3(map.size.x + 0.9, 1.0, map.size.y + 0.9)),
		Toon.material(Color("5b4a36"), 0.0, false), Vector3.DOWN * 0.505)
	add_child(bank)
