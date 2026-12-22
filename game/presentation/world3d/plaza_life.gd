class_name PlazaLife
extends Node3D
## What moves in the Sanctuary (doc 19 §6): fire on the braziers, motes over the Sigil, sparkles round the crystal, the
## spray of the fountain, fireflies by the pond, leaves from the trees, butterflies, birds around the island, clouds
## under it. Low quality keeps the fire only; high has more of everything. Nothing moves with "Less motion".
## Places come from the marks of the scene (mark_<kind>_<n> in build_plaza.py).

## More of each at medium and high quality.
const MANY: Array[float] = [0.0, 1.0, 1.6]
## The bits of the spells are made for a hero up close: the whole island is seen from farther.
const BIGGER: float = 1.9
const BIRDS: int = 5
const BUTTERFLIES: int = 2
const CLOUDS: int = 7
const CLOUD_LEVEL: float = -5.6
## Clouds come back on the other side past this far.
const CLOUD_REACH: float = 60.0
const CLOUD_SPEED: float = 0.35
const BIRD_COLOR: Color = Color("2c3338")
const WING_COLORS: Array[Color] = [Color("f2d06b"), Color("e88aa0"), Color("9fb4f0"), Color("f4f0e6")]

var _birds: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []
var _clouds: Array[Node3D] = []
var _clock: float = 0.0


func setup(marks: Dictionary[String, Array]) -> void:
	if GameSettings.reduce_motion:
		return
	var many: float = MANY[GameSettings.quality]
	for at: Vector3 in marks.get("fire", []):
		_fire(at)
	if many <= 0.0:
		return
	for at: Vector3 in marks.get("sigil", []):
		var motes: CPUParticles3D = _bits(Color("c9a6ff"), SpellFx.Bit.EMBER, 0.6, roundi(24 * many), 3.2, at)
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		motes.emission_ring_axis = Vector3.UP
		motes.emission_ring_radius = 2.35
		motes.emission_ring_inner_radius = 2.0
		motes.emission_ring_height = 0.05
		motes.gravity = Vector3.UP * 0.3
	for at: Vector3 in marks.get("crystal", []):
		var sparkles: CPUParticles3D = _bits(Color("efe6ff"), SpellFx.Bit.EMBER, 0.5, roundi(10 * many), 1.6, at)
		sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sparkles.emission_sphere_radius = 1.1
		sparkles.gravity = Vector3.ZERO
	for at: Vector3 in marks.get("spray", []):
		_spray(at, many)
	for at: Vector3 in marks.get("pond", []):
		var flies: CPUParticles3D = _bits(Color("e6f07a"), SpellFx.Bit.EMBER, 0.4, roundi(10 * many), 4.5, at)
		flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		flies.emission_box_extents = Vector3(2.2, 0.4, 2.2)
		flies.gravity = Vector3.ZERO
	for at: Vector3 in marks.get("tree", []):
		_leaves(at, many)
	for at: Vector3 in marks.get("meadow", []):
		for i: int in roundi(BUTTERFLIES * many):
			_butterfly(at, WING_COLORS[(_butterflies.size()) % WING_COLORS.size()])
	for i: int in roundi(BIRDS * many):
		_bird(i)
	for i: int in CLOUDS:
		_cloud(i)


## Continuous bits from the shared particles of the spells.
func _bits(color: Color, kind: SpellFx.Bit, size: float, count: int, life: float, at: Vector3) -> CPUParticles3D:
	var bits: CPUParticles3D = SpellFx._make_bits(color, kind, size, count, life)
	bits.one_shot = false
	bits.explosiveness = 0.0
	bits.preprocess = life
	bits.scale_amount_min *= BIGGER
	bits.scale_amount_max *= BIGGER
	bits.position = at
	add_child(bits)
	bits.emitting = true
	return bits


func _fire(at: Vector3) -> void:
	var flame: CPUParticles3D = _bits(Color("ffa040"), SpellFx.Bit.FLAME, 0.35, 12, 0.7, at)
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = 0.16
	if MANY[GameSettings.quality] > 0.0:
		var embers: CPUParticles3D = _bits(Color("ffcf6b"), SpellFx.Bit.EMBER, 0.4, 6, 1.8, at + Vector3.UP * 0.3)
		embers.gravity = Vector3.UP * 0.7


## Drops thrown up from the top of the fountain, falling back in arcs.
func _spray(at: Vector3, many: float) -> void:
	var drops: CPUParticles3D = _bits(Color("d6f2f6"), SpellFx.Bit.EMBER, 0.3, roundi(26 * many), 1.0, at)
	drops.direction = Vector3.UP
	drops.spread = 24.0
	drops.initial_velocity_min = 1.4
	drops.initial_velocity_max = 2.0
	drops.gravity = Vector3.DOWN * 4.5
	drops.tangential_accel_min = 0.0
	drops.tangential_accel_max = 0.0
	drops.damping_min = 0.0
	drops.damping_max = 0.0


## A few leaves that turn as they fall from a tree.
func _leaves(at: Vector3, many: float) -> void:
	var leaves: CPUParticles3D = CPUParticles3D.new()
	leaves.amount = maxi(1, roundi(2 * many))
	leaves.lifetime = 5.0
	leaves.preprocess = 5.0
	leaves.mesh = QuadMesh.new()
	(leaves.mesh as QuadMesh).size = Vector2(0.11, 0.07)
	leaves.material_override = Toon.flat(Color("6f9a45"))
	leaves.position = at
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	leaves.emission_sphere_radius = 1.1
	leaves.direction = Vector3(1, 0, 0)
	leaves.spread = 180.0
	leaves.initial_velocity_min = 0.1
	leaves.initial_velocity_max = 0.3
	leaves.gravity = Vector3.DOWN * 0.35
	leaves.angular_velocity_min = -180.0
	leaves.angular_velocity_max = 180.0
	leaves.angle_min = -180.0
	leaves.angle_max = 180.0
	leaves.particle_flag_rotate_y = true
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)


func _wings(color: Color, span: Vector2) -> Array[Node3D]:
	var wings: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var hinge: Node3D = Node3D.new()
		var mesh: QuadMesh = QuadMesh.new()
		mesh.size = span
		mesh.orientation = PlaneMesh.FACE_Y
		var wing: MeshInstance3D = Toon.instance(mesh, Toon.flat(color), Vector3(side * span.x * 0.5, 0.0, 0.0))
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.add_child(wing)
		hinge.set_meta("side", side)
		wings.append(hinge)
	return wings


func _butterfly(home: Vector3, color: Color) -> void:
	var body: Node3D = Node3D.new()
	var wings: Array[Node3D] = _wings(color, Vector2(0.13, 0.11))
	for wing: Node3D in wings:
		body.add_child(wing)
	add_child(body)
	_butterflies.append({"body": body, "wings": wings, "home": home, "seed": randf() * 50.0, "speed": randf_range(0.5, 0.8)})


func _bird(index: int) -> void:
	var body: Node3D = Node3D.new()
	var wings: Array[Node3D] = _wings(BIRD_COLOR, Vector2(0.55, 0.18))
	for wing: Node3D in wings:
		body.add_child(wing)
	add_child(body)
	_birds.append({"body": body, "wings": wings, "radius": randf_range(24.0, 34.0), "height": randf_range(6.0, 11.0),
			"turn": TAU * index / BIRDS, "speed": randf_range(0.1, 0.16) * (1.0 if index % 2 == 0 else -1.0), "seed": randf() * 10.0})


## Flat white puffs under the island, drifting slowly over the sea.
func _cloud(index: int) -> void:
	var cloud: Node3D = Node3D.new()
	var look: ShaderMaterial = Toon.material(Color("e9f0f2"), 0.25, false)
	for i: int in 4:
		var puff: SphereMesh = SphereMesh.new()
		var size: float = randf_range(2.2, 3.6)
		puff.radius = size
		puff.height = size * 1.1
		puff.radial_segments = 12
		puff.rings = 6
		var part: MeshInstance3D = Toon.instance(puff, look, Vector3((i - 1.5) * size * 0.9, randf_range(-0.3, 0.4), randf_range(-1.0, 1.0)))
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.add_child(part)
	var angle: float = TAU * index / CLOUDS + randf_range(-0.3, 0.3)
	cloud.position = Vector3(cos(angle), 0.0, sin(angle)) * randf_range(26.0, 48.0) + Vector3.UP * (CLOUD_LEVEL - randf() * 1.5)
	add_child(cloud)
	_clouds.append(cloud)


func _process(delta: float) -> void:
	_clock += delta
	for bird: Dictionary in _birds:
		bird["turn"] += delta * bird["speed"]
		var turn: float = bird["turn"]
		var body: Node3D = bird["body"]
		body.position = Vector3(cos(turn) * bird["radius"], bird["height"] + sin(_clock * 0.5 + bird["seed"]) * 0.6, sin(turn) * bird["radius"])
		var ahead: Vector3 = Vector3(-sin(turn), 0.0, cos(turn)) * signf(bird["speed"])
		body.look_at(body.position + ahead, Vector3.UP)
		# Flaps, then glides a while.
		var flap: float = sin(_clock * 7.0 + bird["seed"]) * (0.7 if sin(_clock * 0.6 + bird["seed"]) > -0.2 else 0.1)
		for wing: Node3D in bird["wings"]:
			wing.rotation.z = flap * wing.get_meta("side")
	for fly: Dictionary in _butterflies:
		var t: float = _clock * fly["speed"] + fly["seed"]
		var body: Node3D = fly["body"]
		var home: Vector3 = fly["home"]
		var before: Vector3 = body.position
		body.position = home + Vector3(sin(t * 1.3) * 1.8 + sin(t * 3.1) * 0.3, 0.25 * sin(t * 2.3) + 0.15, cos(t * 0.9) * 1.6)
		if body.position.distance_to(before) > 0.0001:
			body.look_at(body.position + (body.position - before), Vector3.UP)
		for wing: Node3D in fly["wings"]:
			wing.rotation.z = sin(_clock * 16.0 + fly["seed"]) * 1.1 * wing.get_meta("side")
	for cloud: Node3D in _clouds:
		cloud.position.x += delta * CLOUD_SPEED
		if cloud.position.x > CLOUD_REACH:
			cloud.position.x = -CLOUD_REACH
