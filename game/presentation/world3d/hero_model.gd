class_name HeroModel
extends Node3D
## Placeholder hero made of simple shapes, animated by code. Replaced in M2-05. Faces -Z.

const SKIN: Color = Color("e8b48c")
const TURN_SPEED: float = 14.0
const STRIDE: float = 6.0
const SIZE: float = 1.25
const BUBBLE: Shader = preload("res://assets/shaders/bubble.gdshader")
const TEAM: Array[Color] = [Color("3fd0ff"), Color("ff6b5a")]
const BLEND: float = 12.0

## Glow of the spells.
var accent: Color
var _body: Node3D = Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _parts: Array[MeshInstance3D] = []
var _bubble: MeshInstance3D
var _ring: MeshInstance3D
var _facing: float
var _last: Vector3
var _time: float
var _step: float
var _walk: float
var _pushed: bool = false
var _fade: float = 1.0
## -1 = winding up, 1 = striking.
var _strike: float
var _recoil: float
var _action: Tween
var _hit: Tween


static func create(class_id: StringName, player: int, is_ghost: bool = false) -> HeroModel:
	var hero: HeroModel = HeroModel.new()
	hero.add_child(hero._body)
	hero._body.scale = Vector3.ONE * SIZE
	match class_id:
		&"pyra":
			hero._build_pyra()
		_:
			hero._build_kael()
	hero._ring = Toon.instance(Toon.ring(0.38, 0.47, 1 if player == 0 else 7), Toon.flat(TEAM[player]), Vector3.UP * 0.03)
	hero._ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero.add_child(hero._ring)
	hero._bubble = Toon.instance(Toon.sphere(1.0, 32), _bubble_material(), Vector3.UP * 0.9)
	hero._bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero._bubble.hide()
	hero.add_child(hero._bubble)
	hero._facing = -PI / 2.0 if player == 0 else PI / 2.0
	hero.rotation.y = hero._facing
	hero._time = player * 1.3
	if is_ghost:
		hero.set_fade(0.45)
	return hero


static func _bubble_material() -> ShaderMaterial:
	var result: ShaderMaterial = ShaderMaterial.new()
	result.shader = BUBBLE
	return result


func face(to: Vector3) -> void:
	var gap: Vector3 = to - position
	if Vector2(gap.x, gap.z).length() > 0.01:
		_facing = atan2(-gap.x, -gap.z)


## Keeps its facing and slides instead of walking until the next move.
func set_pushed(value: bool) -> void:
	_pushed = value


func set_shield(value: bool) -> void:
	_bubble.visible = value


## Below 1 the hero dissolves and falls back.
func set_fade(value: float) -> void:
	if is_equal_approx(value, _fade):
		return
	_fade = value
	visible = value > 0.0
	for part: MeshInstance3D in _parts:
		part.set_instance_shader_parameter("fade", value)


func set_falling(weight: float) -> void:
	_body.rotation.x = weight * 1.3


func cast(duration: float) -> void:
	_action = _restart(_action)
	_action.tween_property(self, "_strike", -1.0, duration * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_action.tween_property(self, "_strike", 1.0, duration * 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_action.tween_property(self, "_strike", 0.0, duration * 0.8)


func hit(duration: float) -> void:
	_hit = _restart(_hit)
	_hit.tween_method(_flash, 1.0, 0.0, duration)


func _restart(tween: Tween) -> Tween:
	if tween != null:
		tween.kill()
	return create_tween()


func _flash(weight: float) -> void:
	_recoil = weight
	for part: MeshInstance3D in _parts:
		part.set_instance_shader_parameter("flash", weight * weight)


func _process(delta: float) -> void:
	_time += delta
	var moved: float = position.distance_to(_last)
	_last = position
	# A jump of more than a tile is a new round, not a walk.
	var walking: bool = moved > 0.0005 and moved < 1.0 and not _pushed
	_walk = lerpf(_walk, 1.0 if walking else 0.0, minf(1.0, delta * BLEND))
	_step += moved * STRIDE if walking else 0.0
	rotation.y = lerp_angle(rotation.y, _facing, minf(1.0, delta * TURN_SPEED))
	var swing: float = sin(_step) * _walk
	for side: int in 2:
		var way: float = 1.0 if side == 0 else -1.0
		_legs[side].rotation.x = swing * 0.8 * way
		_arms[side].rotation.x = -swing * 0.5 * way + sin(_time * 2.0) * 0.05
	# Right arm: raised while winding up, down in front when striking.
	_arms[0].rotation.x += maxf(0.0, -_strike) * 2.4 + maxf(0.0, _strike) * 1.2
	_body.position.y = absf(sin(_step)) * 0.06 * _walk
	_body.position.z = -maxf(0.0, _strike) * 0.22 - minf(0.0, _strike) * 0.08 + _recoil * 0.16
	_body.scale.y = SIZE * (1.0 + sin(_time * 2.0) * 0.012)


func _part(parent: Node3D, mesh: Mesh, color: Color, at: Vector3, glow: float = 0.0, turn: Vector3 = Vector3.ZERO) -> void:
	var node: MeshInstance3D = Toon.instance(mesh, Toon.material(color, glow), at)
	node.rotation = turn
	_parts.append(node)
	parent.add_child(node)


## Two joints, right then left. Parts hang below them.
func _joints(list: Array[Node3D], height: float, gap: float) -> void:
	for side: float in [1.0, -1.0]:
		var joint: Node3D = Node3D.new()
		joint.position = Vector3(gap * side, height, 0.0)
		_body.add_child(joint)
		list.append(joint)


## Thin, pointed, flames for hair, long staff.
func _build_pyra() -> void:
	var ember: Color = Color("e8572a")
	var deep: Color = Color("7a1f12")
	accent = Color("ffd27a")
	_joints(_legs, 0.42, 0.1)
	_joints(_arms, 0.98, 0.25)
	for leg: Node3D in _legs:
		_part(leg, Toon.cylinder(0.08, 0.09, 0.42, 8), Color("3b2420"), Vector3(0, -0.21, 0))
	_part(_body, Toon.cylinder(0.3, 0.15, 0.5, 12), deep, Vector3(0, 0.47, 0))
	_part(_body, Toon.cylinder(0.15, 0.21, 0.36, 12), ember, Vector3(0, 0.85, 0))
	_part(_body, Toon.cylinder(0.17, 0.17, 0.06, 12), accent, Vector3(0, 0.69, 0))
	_part(_body, Toon.sphere(0.2), SKIN, Vector3(0, 1.2, 0))
	for flame: Vector3 in [Vector3(0, 1.45, 0.05), Vector3(0.12, 1.36, 0.08), Vector3(-0.12, 1.36, 0.08), Vector3(0, 1.3, 0.18)]:
		_part(_body, Toon.cylinder(0.12, 0.0, 0.34, 8), ember.lightened(0.1), flame, 0.5, Vector3(0.45, 0, -flame.x * 2.0))
	for arm: Node3D in _arms:
		_part(arm, Toon.cylinder(0.08, 0.06, 0.36, 8), ember, Vector3(0, -0.17, 0))
		_part(arm, Toon.sphere(0.085, 10), SKIN, Vector3(0, -0.38, 0))
	_part(_arms[0], Toon.cylinder(0.03, 0.03, 1.25, 6), Color("5a3a22"), Vector3(0.03, -0.25, -0.1))
	_part(_arms[0], Toon.sphere(0.12, 12), accent, Vector3(0.03, 0.45, -0.1), 1.6)


## Wide and square: steel, gold shoulders, big shield, hammer.
func _build_kael() -> void:
	var gold: Color = Color("d9a441")
	var steel: Color = Color("5d6b78")
	accent = Color("fff1c9")
	_joints(_legs, 0.4, 0.15)
	_joints(_arms, 0.98, 0.38)
	for leg: Node3D in _legs:
		_part(leg, Toon.box(Vector3(0.19, 0.4, 0.22)), steel.darkened(0.3), Vector3(0, -0.2, 0))
	_part(_body, Toon.box(Vector3(0.48, 0.2, 0.32)), gold.darkened(0.25), Vector3(0, 0.46, 0))
	_part(_body, Toon.box(Vector3(0.6, 0.48, 0.4)), steel, Vector3(0, 0.78, 0))
	_part(_body, Toon.box(Vector3(0.2, 0.36, 0.06)), gold, Vector3(0, 0.8, -0.21))
	_part(_body, Toon.cylinder(0.17, 0.19, 0.3, 10), steel.lightened(0.1), Vector3(0, 1.19, 0))
	_part(_body, Toon.box(Vector3(0.26, 0.06, 0.05)), Color("16181d"), Vector3(0, 1.2, -0.17))
	_part(_body, Toon.box(Vector3(0.06, 0.16, 0.36)), gold, Vector3(0, 1.39, 0.02))
	for arm: Node3D in _arms:
		_part(arm, Toon.sphere(0.18, 12), gold, Vector3(0, 0.03, 0))
		_part(arm, Toon.cylinder(0.11, 0.09, 0.38, 8), steel, Vector3(0, -0.22, 0))
	_part(_arms[0], Toon.cylinder(0.035, 0.035, 0.8, 6), Color("5a3a22"), Vector3(0, -0.4, -0.22), 0.0, Vector3(-PI / 2.0, 0, 0))
	_part(_arms[0], Toon.box(Vector3(0.24, 0.36, 0.24)), steel.lightened(0.25), Vector3(0, -0.4, -0.62))
	_part(_arms[1], Toon.box(Vector3(0.5, 0.68, 0.08)), gold, Vector3(-0.06, -0.22, -0.2))
	_part(_arms[1], Toon.box(Vector3(0.34, 0.5, 0.1)), steel, Vector3(-0.06, -0.22, -0.21))
