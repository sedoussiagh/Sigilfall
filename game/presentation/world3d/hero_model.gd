class_name HeroModel
extends Node3D
## A hero on the board: plays the clips, turns, flashes, dissolves. Faces -Z.

enum Move { WALK, DASH, PUSH }

const BUBBLE: Shader = preload("res://assets/shaders/bubble.gdshader")
const TEAM: Array[Color] = [Color("3fd0ff"), Color("ff6b5a")]
const TURN_SPEED: float = 14.0
const BLEND: float = 0.12
## Every attack clip hits at this time (IMPACT in build_heroes.py).
const IMPACT: float = 0.4
## Tiles covered by one loop of the clip.
const STRIDE: Dictionary[StringName, float] = {&"walk": 2.0, &"dash": 3.0}
## A short stop between two tiles isn't the end of the walk.
const PAUSE: float = 0.08
const ACCENT: Dictionary[StringName, Color] = {&"pyra": Color("ffd27a"), &"kael": Color("fff1c9"),
	&"warden": Color("dff6ff"), &"shade": Color("ff3d6e")}
const SELF_CLIP: StringName = &"cast_self"
## Clip per class, then per ability when it isn't the usual one.
const ATTACKS: Dictionary[StringName, StringName] = {
	&"pyra": &"cast_ranged", &"kael": &"melee_light", &"warden": &"cast_ranged", &"shade": &"melee_light"}
const ABILITIES: Dictionary[StringName, StringName] = {
	&"shield_bash": &"shield_bash", &"earthbreaker": &"melee_heavy", &"inferno": &"melee_heavy",
	&"chain_hook": &"cast_ranged", &"comet": &"cast_self",
	&"frozen_wall": &"cast_self", &"blizzard": &"melee_heavy", &"assassinate": &"melee_heavy",
	&"shadow_step": &"cast_self", &"shadow_swap": &"cast_self",
}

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


static func create(hero_class: StringName, player: int, is_ghost: bool = false) -> HeroModel:
	var hero: HeroModel = HeroModel.new()
	hero.class_id = hero_class
	var body: Node3D = CharacterAssembler.build(hero_class)
	hero.add_child(body)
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
		part.set_instance_shader_parameter("fade", value)


static func clip_for(hero: StringName, ability_id: StringName, on_self: bool) -> StringName:
	return ABILITIES.get(ability_id, SELF_CLIP if on_self else ATTACKS.get(hero, &"cast_ranged"))


## `duration` is the time before the effect.
func cast(ability_id: StringName, on_self: bool, duration: float) -> void:
	clips.play(clip_for(class_id, ability_id, on_self), BLEND, IMPACT / duration)


func hit(duration: float) -> void:
	if _alive:
		clips.play(&"hit_light", 0.05, clips.get_animation(&"hit_light").length / duration)
	if _flash != null:
		_flash.kill()
	_flash = create_tween()
	_flash.tween_method(_set_flash, 1.0, 0.0, duration * 0.6)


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
