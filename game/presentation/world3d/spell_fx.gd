class_name SpellFx
extends Node3D
## What each spell draws: while the hero prepares it, then when it hits (docs/05 section 7).
## Everything lives a short time and removes itself. The durations follow the speed of the animations.

const EMBER: Color = Color("ff8a2a")
const YOLK: Color = Color("ffd27a")
const GOLD: Color = Color("f0c255")
const STONE: Color = Color("a39a8a")
const DUST: Color = Color("cdbf9f")
const FROST: Color = Color("dff6ff")
const ICE: Color = Color("6fc6f2")
const VIOLET: Color = Color("8a5be0")
const DARK: Color = Color("3a2466")
const BLOOD: Color = Color("ff2f55")

enum Bit { SPARK, SHARD, PUFF }

## Height of the middle of a hero, where most hits land.
const CHEST: float = 1.0

## Per spell ("class_ability"): steps while it is prepared, then when it hits. First the kind of effect, then
## where: "self", "target" or "line" (from the hero to the last tile), then its color, size and number of bits.
const PREPARE: Dictionary[StringName, Array] = {
	&"pyra_comet": [["rune", "self", EMBER, 1.2]],
	&"pyra_inferno": [["rune", "self", EMBER, 1.7]],
	&"kael_earthbreaker": [["rune", "self", GOLD, 1.5]],
	&"warden_frozen_wall": [["rune", "self", ICE, 0.9]],
	&"warden_blizzard": [["rune", "self", ICE, 1.7]],
	&"shade_assassinate": [["rune", "self", BLOOD, 1.2], ["gloom", "target", DARK, 1.6]],
}
const HIT: Dictionary[StringName, Array] = {
	&"pyra_basic": [["flash", "target", EMBER, 0.6], ["sparks", "target", YOLK, 1.0, 16]],
	&"pyra_fireball": [["flash", "target", EMBER, 1.3], ["sparks", "target", YOLK, 1.5, 28], ["ring", "target", EMBER, 1.6]],
	&"pyra_comet": [["sparks", "self", EMBER, 1.6, 20], ["pillar", "self", YOLK, 0.5]],
	&"pyra_ember_shield": [["ring", "self", EMBER, 1.2], ["sparks", "self", YOLK, 0.9, 18]],
	&"pyra_flame_dash": [["flash", "self", EMBER, 0.8], ["sparks", "self", EMBER, 1.2, 20]],
	&"pyra_inferno": [["beam", "line", YOLK, 0.5], ["beam", "line", EMBER, 0.95], ["flash", "self", EMBER, 0.9], ["sparks", "line", YOLK, 1.4, 12]],
	&"kael_basic": [["flash", "target", YOLK, 0.5], ["shards", "target", GOLD, 0.9, 10]],
	&"kael_shield_bash": [["flash", "target", YOLK, 0.8], ["ring", "target", GOLD, 1.1], ["dust", "target", DUST, 1.0, 10]],
	&"kael_chain_hook": [["shards", "target", FROST, 0.9, 12], ["dust", "target", DUST, 0.8, 6]],
	&"kael_iron_skin": [["ring", "self", GOLD, 1.2], ["shards", "self", GOLD, 0.7, 16], ["flash", "self", GOLD, 1.0]],
	&"kael_bull_rush": [["dust", "self", DUST, 1.3, 14], ["cracks", "self", STONE, 0.8]],
	&"kael_earthbreaker": [["cracks", "self", STONE, 2.4], ["spikes", "self", STONE, 1.7], ["ring", "self", GOLD, 2.6], ["shards", "self", STONE, 1.6, 24], ["dust", "target", DUST, 1.2, 10]],
	&"warden_basic": [["flash", "target", ICE, 0.5], ["shards", "target", FROST, 0.9, 14]],
	&"warden_frozen_wall": [["dust", "target", FROST, 1.1, 12], ["shards", "target", ICE, 0.9, 10]],
	&"warden_shatter": [["flash", "target", FROST, 1.2], ["shards", "target", ICE, 1.9, 34], ["ring", "target", FROST, 1.7]],
	&"warden_frost_ward": [["ring", "self", ICE, 1.2], ["shards", "self", FROST, 0.7, 16]],
	&"warden_glide": [["dust", "self", FROST, 1.0, 12]],
	&"warden_blizzard": [["ring", "self", FROST, 3.5], ["shards", "self", FROST, 2.6, 40], ["spikes", "target", ICE, 0.8], ["flash", "target", FROST, 1.1]],
	&"shade_basic": [["sparks", "target", BLOOD, 0.8, 10]],
	&"shade_backstab": [["flash", "target", VIOLET, 0.8], ["sparks", "target", BLOOD, 1.1, 18]],
	&"shade_shadow_swap": [["dust", "self", DARK, 1.2, 14], ["dust", "target", DARK, 1.2, 14], ["beam", "line", VIOLET, 0.12]],
	&"shade_smoke_bomb": [["dust", "self", DARK, 2.0, 30], ["ring", "self", VIOLET, 1.9]],
	&"shade_shadow_step": [["dust", "self", DARK, 1.2, 16], ["dust", "target", DARK, 1.0, 10]],
	&"shade_assassinate": [["flash", "target", BLOOD, 1.3], ["sparks", "target", BLOOD, 1.8, 30], ["ring", "target", BLOOD, 1.9], ["pillar", "target", BLOOD, 0.35]],
}
## Size of what flies to the target, height of its curve, color of its trail. The others fly straight, small.
const BOLTS: Dictionary[StringName, Array] = {
	&"pyra_basic": [1.0, 0.15, EMBER], &"pyra_fireball": [2.1, 1.5, EMBER],
	&"kael_chain_hook": [1.0, 0.0, STONE], &"warden_basic": [1.0, 0.1, FROST]}

## Bits still flying. They slow down with the final blow.
var _bits: Array[CPUParticles3D] = []


## `path` goes from the hero to the last tile of the spell. `duration` is the time before the hit.
func prepare(key: StringName, path: Array[Vector3], target: Vector3, duration: float) -> void:
	_run(PREPARE.get(key, []), path, target, duration)


func hit(key: StringName, path: Array[Vector3], target: Vector3, duration: float) -> void:
	_run(HIT.get(key, []), path, target, duration)


func comet_lands(at: Vector3, radius: float, duration: float) -> void:
	flash(at, EMBER, 2.2, duration * 1.6)
	burst(at, YOLK, Bit.SPARK, 2.4, 40, duration * 3.0)
	burst(at, STONE, Bit.SHARD, 1.8, 22, duration * 3.0)
	cracks(at, STONE, radius + 0.4, duration * 5.0)
	ring(at, EMBER, radius + 1.2, duration * 1.6)


## Small burst where a hero gets hurt, whatever the cause.
func blood(at: Vector3, power: float, duration: float) -> void:
	burst(at + Vector3.UP * CHEST, BLOOD, Bit.SPARK, 0.6 + power * 0.7, 5 + roundi(power * 14.0), duration)


## Trail behind what flies. Follows `bolt` until it is removed.
func trail(bolt: Node3D, color: Color, size: float, duration: float) -> void:
	var bits: CPUParticles3D = _make_bits(color, Bit.SPARK, size * 0.5, 22, duration)
	bits.one_shot = false
	bits.explosiveness = 0.0
	bits.initial_velocity_min = 0.1
	bits.initial_velocity_max = 0.5
	bits.gravity = Vector3.ZERO
	bolt.add_child(bits)
	bits.emitting = true
	var tween: Tween = bits.create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(bits.queue_free)


func slow_down(factor: float) -> void:
	for bits: CPUParticles3D in _bits:
		if is_instance_valid(bits):
			bits.speed_scale = factor


func _run(steps: Array, path: Array[Vector3], target: Vector3, duration: float) -> void:
	if duration <= 0.0:
		return
	for step: Array in steps:
		var color: Color = step[2]
		var size: float = step[3]
		if step[1] == "line":
			if step[0] == "beam":
				beam(path[0], path.back(), color, size, duration)
			else:
				for at: Vector3 in path.slice(1):
					burst(at, color, Bit.SPARK, size, step[4], duration * 2.0)
			continue
		var at: Vector3 = path[0] if step[1] == "self" else target
		match step[0]:
			"flash": flash(at + Vector3.UP * CHEST, color, size, duration)
			"ring": ring(at, color, size, duration)
			"rune": rune(at, color, size, duration)
			"gloom": flash(at + Vector3.UP * CHEST, color, size, duration, false)
			"pillar": pillar(at, color, size, duration * 1.5)
			"cracks": cracks(at, color, size, duration * 4.0)
			"spikes": spikes(at, color, size, duration * 1.6)
			"sparks": burst(at + Vector3.UP * CHEST, color, Bit.SPARK, size, step[4], duration * 1.6)
			"shards": burst(at + Vector3.UP * CHEST * 0.8, color, Bit.SHARD, size, step[4], duration * 2.0)
			"dust": burst(at + Vector3.UP * 0.2, color, Bit.PUFF, size, step[4], duration * 2.0)


## Bits thrown all around, that fall or fade.
func burst(at: Vector3, color: Color, kind: Bit, size: float, count: int, duration: float) -> void:
	var bits: CPUParticles3D = _make_bits(color, kind, size, count, duration)
	bits.position = at
	bits.one_shot = true
	bits.explosiveness = 0.95
	add_child(bits)
	bits.emitting = true
	_bits.append(bits)
	bits.finished.connect(func() -> void:
		_bits.erase(bits)
		bits.queue_free())


func _make_bits(color: Color, kind: Bit, size: float, count: int, duration: float) -> CPUParticles3D:
	var bits: CPUParticles3D = CPUParticles3D.new()
	bits.amount = maxi(1, count)
	bits.lifetime = maxf(0.05, duration)
	bits.lifetime_randomness = 0.4
	bits.direction = Vector3.UP
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.angle_min = -180.0
	bits.angle_max = 180.0
	var speed: float = size * 1.8 / bits.lifetime
	bits.initial_velocity_min = speed * 0.4
	bits.initial_velocity_max = speed * 1.25
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.5, 0.85))
	shrink.add_point(Vector2(1.0, 0.0))
	bits.scale_amount_curve = shrink
	match kind:
		Bit.SPARK:
			bits.mesh = Toon.box(Vector3.ONE * 0.1)
			bits.material_override = Toon.flat(color, true)
			bits.spread = 85.0
			bits.gravity = Vector3.DOWN * speed * 1.2
		Bit.SHARD:
			bits.mesh = Toon.cylinder(0.07, 0.0, 0.3, 4)
			bits.material_override = Toon.material(color, 0.35, false)
			bits.spread = 75.0
			bits.gravity = Vector3.DOWN * speed * 2.4
		Bit.PUFF:
			bits.mesh = Toon.sphere(0.2, 8)
			bits.material_override = Toon.flat(Color(color, 0.6))
			bits.spread = 88.0
			bits.gravity = Vector3.UP * speed * 0.2
			bits.damping_min = speed
			bits.damping_max = speed * 1.5
	bits.scale_amount_min = 0.6
	bits.scale_amount_max = 1.3
	return bits


## Ball of light that swells and fades. Dark instead of bright when not `bright`.
func flash(at: Vector3, color: Color, radius: float, duration: float, bright: bool = true) -> void:
	var ball: MeshInstance3D = _piece(Toon.sphere(1.0, 20), Toon.flat(Color(color, 0.6 if bright else 0.5), bright), at)
	ball.scale = Vector3.ONE * radius * 0.35
	_swell(ball, Vector3.ONE * radius, duration * 0.6)


func ring(at: Vector3, color: Color, radius: float, duration: float) -> void:
	var wave: MeshInstance3D = _piece(Toon.ring(0.78, 1.0), Toon.flat(Color(color, 0.95)), at + Vector3.UP * 0.08)
	wave.scale = Vector3.ONE * 0.2
	_swell(wave, Vector3.ONE * radius, duration * 1.3)


## Column of light.
func pillar(at: Vector3, color: Color, width: float, duration: float) -> void:
	var column: MeshInstance3D = _piece(Toon.cylinder(1.0, 0.7, 6.0, 14), Toon.flat(Color(color, 0.7), true), at + Vector3.UP * 3.0)
	column.scale = Vector3(width, 1.0, width)
	_swell(column, Vector3(width * 0.1, 1.15, width * 0.1), duration)


func beam(from: Vector3, to: Vector3, color: Color, width: float, duration: float) -> void:
	var gap: Vector3 = to - from
	if gap.length() < 0.1:
		return
	var ray: MeshInstance3D = _piece(Toon.box(Vector3(1.0, 1.0, gap.length())), Toon.flat(Color(color, 0.75), true), (from + to) * 0.5 + Vector3.UP * 0.7)
	ray.rotation.y = atan2(gap.x, gap.z)
	ray.scale = Vector3(width, width, 1.0)
	_swell(ray, Vector3(width * 0.15, width * 0.15, 1.0), duration * 1.4)


## Circle that turns and tightens under the hero while the spell is prepared.
func rune(at: Vector3, color: Color, radius: float, duration: float) -> void:
	for layer: int in 2:
		var circle: MeshInstance3D = _piece(Toon.ring(0.84 - layer * 0.3, 0.95 - layer * 0.3, 5 + layer * 3), Toon.flat(Color(color, 0.0)), at + Vector3.UP * 0.07)
		circle.scale = Vector3.ONE * radius * 1.5
		var tween: Tween = circle.create_tween().set_parallel()
		tween.tween_property(circle.material_override, "albedo_color:a", 0.95, duration * 0.5)
		tween.tween_property(circle, "scale", Vector3.ONE * radius, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(circle, "rotation:y", PI * (1.0 if layer == 0 else -1.0), duration * 1.5)
		tween.chain().tween_property(circle.material_override, "albedo_color:a", 0.0, duration * 0.5)
		tween.chain().tween_callback(circle.queue_free)


## Broken ground that stays a moment.
func cracks(at: Vector3, color: Color, radius: float, duration: float) -> void:
	for i: int in 9:
		var length: float = radius * (0.6 + 0.4 * absf(sin(i * 2.3)))
		var angle: float = TAU * i / 9.0 + sin(i * 1.7) * 0.25
		var way: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		var crack: MeshInstance3D = _piece(Toon.box(Vector3(0.09, 0.02, length)), Toon.flat(Color(color.darkened(0.75), 0.9)), at + way * length * 0.5 + Vector3.UP * 0.025)
		crack.rotation.y = angle
		var tween: Tween = crack.create_tween()
		tween.tween_interval(duration * 0.5)
		tween.tween_property(crack.material_override, "albedo_color:a", 0.0, duration * 0.5)
		tween.tween_callback(crack.queue_free)


## Spikes that jump out of the ground in a circle, then go back.
func spikes(at: Vector3, color: Color, radius: float, duration: float) -> void:
	var look: ShaderMaterial = Toon.material(color, 0.15)
	for i: int in 8:
		var angle: float = TAU * i / 8.0 + 0.2
		var way: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		var height: float = 0.7 + 0.35 * absf(sin(i * 1.9))
		var spike: MeshInstance3D = _piece(Toon.cylinder(0.18, 0.0, height, 5), look, at + way * radius + Vector3.DOWN * height)
		spike.basis = Basis(way.cross(Vector3.UP).normalized(), -0.35)
		var tween: Tween = spike.create_tween()
		tween.tween_property(spike, "position:y", at.y + height * 0.42, duration * 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(duration * 0.5)
		tween.tween_property(spike, "position:y", at.y - height, duration * 0.3)
		tween.tween_callback(spike.queue_free)


func _piece(mesh: Mesh, look: Material, at: Vector3) -> MeshInstance3D:
	var piece: MeshInstance3D = Toon.instance(mesh, look, at)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


func _swell(piece: MeshInstance3D, to: Vector3, duration: float) -> void:
	var tween: Tween = piece.create_tween().set_parallel()
	tween.tween_property(piece, "scale", to, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(piece.material_override, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.chain().tween_callback(piece.queue_free)
