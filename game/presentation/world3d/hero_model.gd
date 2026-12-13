class_name HeroModel
extends Node3D
## A hero on the board: plays the clips, turns, flashes, dissolves. Faces -Z.

enum Move { WALK, DASH, PUSH }

const BUBBLE: Shader = preload("res://assets/shaders/bubble.gdshader")
const TEAM: Array[Color] = [Color("3fd0ff"), Color("ff6b5a")]
const TURN_SPEED: float = 14.0
const JUMP_HEIGHT: float = 1.5
const BLEND: float = 0.12
## Every attack clip hits at this time (IMPACT in build_heroes.py).
const IMPACT: float = 0.4
## The same for the clips of the ultimates (ULTIMATE in build_heroes.py).
const ULTIMATE: float = 0.9
## Tiles covered by one loop of the clip.
const STRIDE: Dictionary[StringName, float] = {&"walk": 2.0, &"dash": 3.0}
## A short stop between two tiles isn't the end of the walk.
const PAUSE: float = 0.08
## Tiles a hero is thrown back by the hardest blow, before coming back.
const RECOIL: float = 0.34
const ACCENT: Dictionary[StringName, Color] = {&"pyra": Color("ffd27a"), &"kael": Color("fff1c9"),
	&"warden": Color("dff6ff"), &"shade": Color("ff3d6e"), &"nyra": Color("5fe6d6"), &"morgrave": Color("ff4a55")}
const SELF_CLIP: StringName = &"cast_self"
## Clip per class, then per ability when it isn't the usual one.
const ATTACKS: Dictionary[StringName, StringName] = {
	&"pyra": &"cast_ranged", &"kael": &"melee_light", &"warden": &"cast_ranged", &"shade": &"melee_light", &"nyra": &"cast_ranged", &"morgrave": &"cleave"}
const ABILITIES: Dictionary[StringName, StringName] = {
	&"shield_bash": &"shield_bash", &"earthbreaker": &"ult_kael", &"inferno": &"ult_pyra",
	&"chain_hook": &"cast_ranged", &"comet": &"cast_self",
	&"frozen_wall": &"cast_self", &"blizzard": &"ult_warden", &"assassinate": &"ult_shade",
	&"shadow_step": &"cast_self", &"shadow_swap": &"cast_self",
	&"blast_jump": &"cast_self", &"nova": &"cast_self", &"trap": &"cast_self", &"shadow_burst": &"cast_self", &"shockwave": &"shield_bash",
	&"recall": &"cast_self", &"lightning_rod": &"cast_self", &"arc": &"cast_self", &"vault": &"cast_self", &"skylance": &"ult_nyra",
	&"red_waltz": &"waltz", &"sentence": &"cast_self", &"blood_tithe": &"cast_self", &"tyrants_fall": &"ult_morgrave",
}

const CHEERS: Dictionary[StringName, StringName] = {&"shade": &"victory_shade"}

var class_id: StringName
var clips: AnimationPlayer
var _parts: Array[MeshInstance3D] = []
var _bubble: MeshInstance3D
var _ring: MeshInstance3D
var _facing: float
var _last: Vector3
var _still: float = PAUSE
var _move: Move = Move.WALK
var _fade: float = 1.0
var _alive: bool = true
var _flash: Tween
var _body: Node3D
var _recoil: Tween


static func create(hero_class: StringName, player: int, is_ghost: bool = false) -> HeroModel:
	var hero: HeroModel = HeroModel.new()
	hero.class_id = hero_class
	var body: Node3D = CharacterAssembler.build(hero_class)
	hero.add_child(body)
	hero._body = body
	hero.clips = CharacterAssembler.animations_of(body)
	hero._parts = CharacterAssembler.meshes_of(body)
	hero._ring = Toon.instance(Toon.ring(0.38, 0.47, 1 if player == 0 else 7), Toon.flat(TEAM[player]), Vector3.UP * 0.03)
	hero._ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero.add_child(hero._ring)
	var glass: ShaderMaterial = ShaderMaterial.new()
	glass.shader = BUBBLE
	hero._bubble = Toon.instance(Toon.sphere(1.0, 32), glass, Vector3.UP * 0.9)
	hero._bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero._bubble.hide()
	hero.add_child(hero._bubble)
	hero._facing = -PI / 2.0 if player == 0 else PI / 2.0
	hero.rotation.y = hero._facing
	hero.clips.play(&"idle_ready")
	# The two heroes don't breathe together.
	hero.clips.seek(player * 0.7, true)
	if is_ghost:
		hero.set_fade(0.45)
		hero.clips.pause()
	return hero


## Dark see-through copy without the ring: what Shade leaves behind.
func make_shadow(color: Color) -> void:
	_ring.hide()
	var dark: ShaderMaterial = Toon.material(color, 0.5, false)
	for part: MeshInstance3D in _parts:
		# Surface 0 is the body, surface 1 its outline.
		part.set_surface_override_material(0, dark)
		Toon.fade(part, _fade)


## Without it, the spear is planted somewhere on the board.
func set_armed(value: bool) -> void:
	for part: MeshInstance3D in _parts:
		if part.name == &"acc_spear":
			part.visible = value


func accent() -> Color:
	return ACCENT.get(class_id, Color.WHITE)


func face(to: Vector3) -> void:
	var gap: Vector3 = to - position
	if Vector2(gap.x, gap.z).length() > 0.01:
		_facing = atan2(-gap.x, -gap.z)


func set_move(kind: Move) -> void:
	_move = kind


func set_shield(value: bool) -> void:
	_bubble.visible = value


## Below 1 the hero dissolves.
func set_fade(value: float) -> void:
	if is_equal_approx(value, _fade):
		return
	_fade = value
	for part: MeshInstance3D in _parts:
		Toon.fade(part, value)


static func clip_for(hero: StringName, ability_id: StringName, on_self: bool) -> StringName:
	return ABILITIES.get(ability_id, SELF_CLIP if on_self else ATTACKS.get(hero, &"cast_ranged"))


## `duration` is the time before the effect.
func cast(ability_id: StringName, on_self: bool, duration: float) -> void:
	var clip: StringName = clip_for(class_id, ability_id, on_self)
	clips.play(clip, BLEND, (ULTIMATE if clip.begins_with("ult_") else IMPACT) / duration)


## Raises the weapon, stays like that a few seconds.
func cheer() -> void:
	clips.play(CHEERS.get(class_id, &"victory"), BLEND)


## `away` is the direction of the blow on the ground, zero if from nowhere. `power` goes from 0 to about 1.5.
func hit(duration: float, away: Vector3 = Vector3.ZERO, power: float = 0.0) -> void:
	if _alive:
		clips.play(&"hit_light", 0.05, clips.get_animation(&"hit_light").length / duration)
	if _flash != null:
		_flash.kill()
	_set_flash(1.0)
	_flash = create_tween()
	_flash.tween_method(_set_flash, 1.0, 0.0, duration * (0.6 + power * 0.5))
	if _recoil != null:
		_recoil.kill()
	_body.position = Vector3.ZERO
	if away != Vector3.ZERO and _alive:
		var back: Vector3 = basis.inverse() * away.normalized() * RECOIL * clampf(power + 0.25, 0.0, 1.0)
		_recoil = create_tween()
		_recoil.tween_property(_body, "position", back, duration * 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_recoil.tween_property(_body, "position", Vector3.ZERO, duration * 0.75).set_trans(Tween.TRANS_SINE)


## Up, then down, whatever the way along the ground.
func jump(duration: float) -> void:
	if _recoil != null:
		_recoil.kill()
	_recoil = create_tween()
	_recoil.tween_property(_body, "position:y", JUMP_HEIGHT, duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_recoil.tween_property(_body, "position:y", 0.0, duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func die(duration: float) -> void:
	_alive = false
	_bubble.hide()
	clips.play(&"death", BLEND, clips.get_animation(&"death").length / duration)


## Back on its feet for a new round.
func revive() -> void:
	if not _alive:
		_alive = true
		clips.play(&"idle_ready")


func _set_flash(weight: float) -> void:
	for part: MeshInstance3D in _parts:
		part.set_instance_shader_parameter("flash", weight * weight)


func _process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _facing, minf(1.0, delta * TURN_SPEED))
	var moved: float = position.distance_to(_last)
	_last = position
	if not _alive or _fade < 1.0:
		return
	# More than a tile at once is a new round, not a walk.
	if moved > 0.0005 and moved < 1.0 and _move != Move.PUSH:
		_still = 0.0
		var clip: StringName = &"walk" if _move == Move.WALK else &"dash"
		clips.play(clip, BLEND, moved / delta * clips.get_animation(clip).length / STRIDE[clip])
		return
	_still += delta
	var current: StringName = clips.current_animation
	if current == &"" or (STRIDE.has(current) and _still >= PAUSE):
		clips.play(&"idle_ready", BLEND)
