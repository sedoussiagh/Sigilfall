class_name HeroLife
extends Node
## What moves by itself on a hero: hair and cloth that follow the body, and small gestures while waiting. Only looks: never a rule.

const IDLE: StringName = &"idle_ready"
const FIDGETS: Dictionary[StringName, Array] = {&"pyra": [&"fidget_pyra_1", &"fidget_pyra_2"]}
## First bone, last bone, stiffness, drag, weight.
const CHAINS: Dictionary[StringName, Array] = {&"pyra": [
	["hair_up", "hair_up", 3.0, 0.3, 0.0], ["hair_1", "hair_2", 1.0, 0.35, 0.3],
	["hair_l", "hair_l", 1.5, 0.4, 0.2], ["hair_r", "hair_r", 1.5, 0.4, 0.2],
	["cloth_fl_1", "cloth_fl_2", 1.0, 0.4, 0.5], ["cloth_fr_1", "cloth_fr_2", 1.0, 0.4, 0.5],
	["cloth_bl_1", "cloth_bl_2", 1.0, 0.4, 0.5], ["cloth_br_1", "cloth_br_2", 1.0, 0.4, 0.5]]}
## During this gesture a flame burns in the left hand, between these two moments.
const FLAME_CLIP: StringName = &"fidget_pyra_1"
const FLAME_TIME: Vector2 = Vector2(0.4, 2.05)
const ABOVE_HAND: float = 0.18
## Seconds between two gestures, at least and at most.
const WAIT: Vector2 = Vector2(7.0, 14.0)
const BLEND: float = 0.25

var _hero: StringName
var _clips: AnimationPlayer
var _flame: CPUParticles3D
var _next: float = WAIT.x


## Null for a hero without loose hair, cloth or gestures.
static func create(hero: StringName, character: Node3D) -> HeroLife:
	if not CHAINS.has(hero):
		return null
	var life: HeroLife = HeroLife.new()
	life.name = "Life"
	life._hero = hero
	life._clips = CharacterAssembler.animations_of(character)
	life._next = randf_range(WAIT.x, WAIT.y)
	var skeleton: Skeleton3D = character.find_children("*", "Skeleton3D", true, false)[0]
	skeleton.add_child(_cloth(CHAINS[hero]))
	var palm: BoneAttachment3D = BoneAttachment3D.new()
	palm.name = "Palm"
	skeleton.add_child(palm)
	palm.bone_name = "socket_hand_l"
	life._flame = SpellFx.burning_tail(SpellFx.YOLK)
	life._flame.emitting = false
	# Small enough for a hand, and it rises whatever way the hand turns.
	life._flame.scale_amount_min = 0.25
	life._flame.scale_amount_max = 0.42
	life._flame.emission_sphere_radius = 0.03
	life._flame.initial_velocity_min = 0.1
	life._flame.initial_velocity_max = 0.3
	life._flame.gravity = Vector3.UP * 0.6
	life._flame.local_coords = false
	life._flame.top_level = true
	palm.add_child(life._flame)
	return life


func _process(delta: float) -> void:
	var now: StringName = _clips.current_animation
	_flame.emitting = now == FLAME_CLIP and _clips.current_animation_position > FLAME_TIME.x and _clips.current_animation_position < FLAME_TIME.y
	if _flame.emitting:
		_flame.global_position = (_flame.get_parent() as Node3D).global_position + Vector3.UP * ABOVE_HAND
	if now != IDLE or not _clips.is_playing() or GameSettings.reduce_motion:
		return
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(WAIT.x, WAIT.y)
		_clips.play(FIDGETS[_hero].pick_random(), BLEND)


static func _cloth(chains: Array) -> SpringBoneSimulator3D:
	var cloth: SpringBoneSimulator3D = SpringBoneSimulator3D.new()
	cloth.name = "Cloth"
	cloth.setting_count = chains.size()
	for i: int in chains.size():
		var chain: Array = chains[i]
		cloth.set_root_bone_name(i, chain[0])
		cloth.set_end_bone_name(i, chain[1])
		cloth.set_extend_end_bone(i, true)
		cloth.set_end_bone_length(i, 0.25)
		cloth.set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
		cloth.set_stiffness(i, chain[2])
		cloth.set_drag(i, chain[3])
		cloth.set_gravity(i, chain[4])
	return cloth
