class_name HeroLife
extends Node
## What moves by itself on a hero: hair and cloth that follow the body, and small gestures while waiting. Only looks: never a rule.

const IDLE: StringName = &"idle_ready"
const FIDGETS: Dictionary[StringName, Array] = {
	&"pyra": [&"fidget_pyra_1", &"fidget_pyra_2"], &"kael": [&"fidget_kael_1", &"fidget_kael_2"],
	&"warden": [&"fidget_warden_1", &"fidget_warden_2"], &"shade": [&"fidget_shade_1", &"fidget_shade_2"],
	&"nyra": [&"fidget_pyra_2"], &"morgrave": [&"fidget_morgrave_1"],
	&"aela": [&"fidget_aela_1"], &"ren": [&"fidget_ren_1"]}
## First bone, last bone, stiffness, drag, weight.
const CHAINS: Dictionary[StringName, Array] = {
&"pyra": [
	["hair_up", "hair_up", 3.0, 0.3, 0.0], ["hair_1", "hair_2", 1.0, 0.35, 0.3],
	["hair_l", "hair_l", 1.5, 0.4, 0.2], ["hair_r", "hair_r", 1.5, 0.4, 0.2],
	["cloth_fl_1", "cloth_fl_2", 1.0, 0.4, 0.5], ["cloth_fr_1", "cloth_fr_2", 1.0, 0.4, 0.5],
	["cloth_bl_1", "cloth_bl_2", 1.0, 0.4, 0.5], ["cloth_br_1", "cloth_br_2", 1.0, 0.4, 0.5]],
&"kael": [
	["cape_l1", "cape_l3", 0.9, 0.45, 0.4], ["cape_r1", "cape_r3", 0.9, 0.45, 0.4],
	["cloth_fl_1", "cloth_fl_2", 1.2, 0.4, 0.4], ["cloth_fr_1", "cloth_fr_2", 1.2, 0.4, 0.4]],
&"warden": [
	["cape_l1", "cape_l3", 1.1, 0.5, 0.5], ["cape_r1", "cape_r3", 1.1, 0.5, 0.5], ["beard_1", "beard_2", 1.6, 0.4, 0.2]],
&"shade": [
	["cape_l1", "cape_l3", 0.8, 0.4, 0.3], ["cape_r1", "cape_r3", 0.8, 0.4, 0.3],
	["scarf_l1", "scarf_l3", 0.7, 0.3, 0.12], ["scarf_r1", "scarf_r3", 0.6, 0.3, 0.12]],
&"nyra": [
	["hair_1", "hair_2", 1.0, 0.35, 0.3], ["hair_l", "hair_l", 1.5, 0.4, 0.2], ["hair_r", "hair_r", 1.5, 0.4, 0.2],
	["cloth_fl_1", "cloth_fl_2", 1.0, 0.4, 0.5], ["cloth_fr_1", "cloth_fr_2", 1.0, 0.4, 0.5],
	["cloth_bl_1", "cloth_bl_2", 1.0, 0.4, 0.5], ["cloth_br_1", "cloth_br_2", 1.0, 0.4, 0.5]],
&"morgrave": [
	["cape_l1", "cape_l3", 0.8, 0.4, 0.4], ["cape_r1", "cape_r3", 0.8, 0.4, 0.4], ["hair_1", "hair_2", 1.0, 0.35, 0.3],
	["cloth_fl_1", "cloth_fl_2", 1.1, 0.4, 0.4], ["cloth_fr_1", "cloth_fr_2", 1.1, 0.4, 0.4]],
&"aela": [
	["cape_l1", "cape_l3", 0.9, 0.4, 0.4], ["cape_r1", "cape_r3", 0.9, 0.4, 0.4], ["hair_l", "hair_l", 1.5, 0.4, 0.2], ["hair_r", "hair_r", 1.5, 0.4, 0.2],
	["cloth_fl_1", "cloth_fl_2", 1.0, 0.4, 0.5], ["cloth_fr_1", "cloth_fr_2", 1.0, 0.4, 0.5],
	["cloth_bl_1", "cloth_bl_2", 1.0, 0.4, 0.5], ["cloth_br_1", "cloth_br_2", 1.0, 0.4, 0.5]],
&"ren": [
	["hair_1", "hair_2", 1.0, 0.35, 0.3], ["hair_l", "hair_l", 1.5, 0.4, 0.2], ["hair_r", "hair_r", 1.5, 0.4, 0.2], ["cloth_fr_1", "cloth_fr_2", 1.0, 0.4, 0.5],
	["scarf_l1", "scarf_l3", 0.7, 0.3, 0.12], ["scarf_r1", "scarf_r3", 0.6, 0.3, 0.12]]}
## Gestures with something in the left hand: the clip, its first and last moment.
const IN_HAND: Dictionary[StringName, Array] = {&"pyra": [&"fidget_pyra_1", 0.4, 2.05], &"warden": [&"fidget_warden_1", 0.4, 2.2]}
const ABOVE_HAND: float = 0.18
## Seconds between two gestures, at least and at most.
const WAIT: Vector2 = Vector2(7.0, 14.0)
const BLEND: float = 0.25

var _hero: StringName
var _clips: AnimationPlayer
## Flame or snow, null for who holds nothing.
var _bits: CPUParticles3D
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
	if IN_HAND.has(hero):
		var palm: BoneAttachment3D = BoneAttachment3D.new()
		palm.name = "Palm"
		skeleton.add_child(palm)
		palm.bone_name = "socket_hand_l"
		life._bits = SpellFx.in_hand(hero == &"warden")
		palm.add_child(life._bits)
	return life


func _process(delta: float) -> void:
	var now: StringName = _clips.current_animation
	if _bits != null:
		var gesture: Array = IN_HAND[_hero]
		_bits.emitting = now == gesture[0] and _clips.current_animation_position > gesture[1] and _clips.current_animation_position < gesture[2]
		if _bits.emitting:
			_bits.global_position = (_bits.get_parent() as Node3D).global_position + Vector3.UP * ABOVE_HAND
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
