class_name HeroModel
extends Node3D
## A hero on the board: plays the clips, turns, flashes, dissolves. Faces -Z.

enum Move { WALK, DASH, PUSH }

const BUBBLE: Shader = preload("res://assets/shaders/bubble.gdshader")
const TEAM: Array[Color] = [Color("3fd0ff"), Color("ff6b5a")]
## How much of the team's color is in the rim of the hero (toon.gdshaderinc).
const TEAM_RIM: float = 0.8
## Half the width of the dark patch under the feet.
const CONTACT: float = 0.55
const TURN_SPEED: float = 14.0
const JUMP_HEIGHT: float = 1.5
## The leap of an ultimate (Tyrant's Fall), in parts of its time: crouched until LEAP_OFF, highest at LEAP_TOP,
## hangs there until LEAP_DIVE, then falls faster and faster to the ground at the end.
const LEAP_HEIGHT: float = 3.0
const LEAP_OFF: float = 0.3
const LEAP_TOP: float = 0.6
const LEAP_DIVE: float = 0.74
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
	&"warden": Color("dff6ff"), &"shade": Color("ff3d6e"), &"nyra": Color("5fe6d6"), &"morgrave": Color("ff4a55"),
	&"aela": Color("c8f07a"), &"ren": Color("ffb3c8")}
const SELF_CLIP: StringName = &"cast_self"
## Clip per class, then per ability when it isn't the usual one.
const ATTACKS: Dictionary[StringName, StringName] = {
	&"pyra": &"cast_ranged", &"kael": &"melee_light", &"warden": &"cast_ranged", &"shade": &"melee_light", &"nyra": &"cast_ranged", &"morgrave": &"cleave",
	&"aela": &"bow_shot", &"ren": &"iai"}
const ABILITIES: Dictionary[StringName, StringName] = {
	&"shield_bash": &"shield_bash", &"earthbreaker": &"ult_kael", &"inferno": &"ult_pyra",
	&"chain_hook": &"cast_ranged", &"comet": &"cast_self",
	&"frozen_wall": &"cast_self", &"blizzard": &"ult_warden", &"assassinate": &"ult_shade",
	&"shadow_step": &"cast_self", &"shadow_swap": &"cast_self",
	&"blast_jump": &"cast_self", &"nova": &"cast_self", &"trap": &"cast_self", &"shadow_burst": &"cast_self", &"shockwave": &"shield_bash",
	&"recall": &"cast_self", &"lightning_rod": &"cast_self", &"arc": &"cast_self", &"vault": &"cast_self", &"skylance": &"ult_nyra",
	&"red_waltz": &"waltz", &"sentence": &"cast_self", &"blood_tithe": &"cast_self", &"tyrants_fall": &"ult_morgrave",
	&"hawk_eye": &"cast_self", &"leap": &"cast_self", &"hawk_arrow": &"ult_aela", &"wolf_trap": &"cast_self", &"arrow_rain": &"bow_sky",
	&"sheath_guard": &"cast_self", &"crossing": &"iai", &"last_breath": &"ult_ren", &"whirlwind": &"cyclone",
	&"gale_step": &"cast_self", &"focus": &"cast_self", &"blade_dance": &"flurry",
	&"fire_wall": &"cast_self", &"ground_slam": &"cast_self", &"maul": &"shield_bash", &"frost_step": &"cast_self",
	&"quickstep": &"cast_self", &"surf": &"cast_self", &"chains": &"cast_ranged", &"bloodletting": &"cleave",
}

const CHEERS: Dictionary[StringName, StringName] = {&"shade": &"victory_shade"}
## Shield of each hero: [color, light color, style of bubble.gdshader, bits when it breaks (SpellFx.Bit)].
const SHIELDS: Dictionary[StringName, Array] = {
	&"kael": [SpellFx.GOLD, SpellFx.YOLK, 1, SpellFx.Bit.SHARD], &"pyra": [SpellFx.EMBER, SpellFx.YOLK, 2, SpellFx.Bit.FLAME],
	&"warden": [SpellFx.ICE, SpellFx.FROST, 3, SpellFx.Bit.SHARD], &"nyra": [SpellFx.SEA, SpellFx.FOAM, 4, SpellFx.Bit.PUFF],
	&"shade": [SpellFx.VIOLET, SpellFx.VIOLET, 5, SpellFx.Bit.PUFF], &"morgrave": [SpellFx.BLOOD, Color("ff9aa8"), 6, SpellFx.Bit.SPARK],
	&"aela": [Color("9ed35a"), Color("e6ffc0"), 4, SpellFx.Bit.PUFF], &"ren": [Color("ffb3c8"), Color("fff0f5"), 5, SpellFx.Bit.PUFF]}
## Aura of each hero: color, kind of bits, number, height, how it moves (up or down), radius.
const AURAS: Dictionary[StringName, Array] = {
	&"pyra": [SpellFx.YOLK, SpellFx.Bit.EMBER, 12, 1.7, 0.5, 0.3],
	&"warden": [SpellFx.ICE, SpellFx.Bit.FLAKE, 12, 0.4, 0.08, 0.5],
	&"shade": [SpellFx.VIOLET, SpellFx.Bit.EMBER, 10, 0.3, 0.22, 0.45],
	&"morgrave": [SpellFx.BLOOD, SpellFx.Bit.EMBER, 9, 0.4, 0.35, 0.45],
	&"kael": [SpellFx.GOLD, SpellFx.Bit.EMBER, 7, 0.8, 0.15, 0.45],
	&"nyra": [SpellFx.FOAM, SpellFx.Bit.EMBER, 9, 0.5, 0.25, 0.45],
	&"aela": [SpellFx.FEATHER, SpellFx.Bit.FEATHER, 4, 0.6, 0.2, 0.45],
	&"ren": [SpellFx.PETAL, SpellFx.Bit.PETAL, 7, 1.2, -0.25, 0.5],
}
## Size of the bits of an aura against those of a spell.
const AURA_SIZE: float = 1.9
const SHIELD_IN: float = 0.35
const SHIELD_OUT: float = 0.25

var class_id: StringName
var clips: AnimationPlayer
const FROST_MAX: int = 3
const FROST: Color = Color("4fb4f0")

var _parts: Array[MeshInstance3D] = []
var _bubble: MeshInstance3D
var _shield_tween: Tween
var _shielded: bool = false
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
var _sway: Tween
var _body_scale: Vector3 = Vector3.ONE
## The body is turned to face -Z: a lean goes on top of that turn, never replaces it.
var _body_rotation: Vector3 = Vector3.ZERO
## Dashed ring that turns under the hero whose turn it is.
var _turn_ring: MeshInstance3D
## Dark patch on the floor under the feet: the hero stands on the board.
var _contact: MeshInstance3D
var _active: bool = false
## What always floats around the hero: embers, frost, smoke...
var _aura: CPUParticles3D
var _squash: Tween
## The hand spells leave from: the right one, the one of the bow for Aëla.
var _hand: BoneAttachment3D
## One ice crystal at the feet per point of chill (3 = rooted): seen on the board, not only in the HUD.
var _frost: Array[MeshInstance3D] = []
var _chill: int = 0


static func create(hero_class: StringName, player: int, is_ghost: bool = false) -> HeroModel:
	var hero: HeroModel = HeroModel.new()
	hero.class_id = hero_class
	var body: Node3D = CharacterAssembler.build(hero_class)
	hero.add_child(body)
	hero._body = body
	hero._body_scale = body.scale
	hero._body_rotation = body.rotation
	var skeletons: Array[Node] = body.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		hero._hand = BoneAttachment3D.new()
		hero._hand.name = "Hand"
		skeletons[0].add_child(hero._hand)
		hero._hand.bone_name = "socket_hand_l" if hero_class == &"aela" else "socket_hand_r"
	hero.clips = CharacterAssembler.animations_of(body)
	hero._parts = CharacterAssembler.meshes_of(body)
	for part: MeshInstance3D in hero._parts:
		part.set_instance_shader_parameter("rim_tint", Color(TEAM[player], TEAM_RIM))
	hero._ring = Toon.instance(Toon.ring(0.38, 0.47, 1 if player == 0 else 7), Toon.flat(TEAM[player]), Vector3.UP * 0.03)
	hero._ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero.add_child(hero._ring)
	hero._turn_ring = Toon.instance(Toon.ring(0.52, 0.58, 10), Toon.flat(TEAM[player].lightened(0.25), true), Vector3.UP * 0.035)
	hero._turn_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero._turn_ring.hide()
	hero.add_child(hero._turn_ring)
	hero._contact = Toon.contact(CONTACT)
	hero.add_child(hero._contact)
	if not is_ghost and AURAS.has(hero_class) and GameSettings.quality != GameSettings.Quality.LOW:
		hero._aura = _make_aura(AURAS[hero_class])
		hero.add_child(hero._aura)
	var glass: ShaderMaterial = ShaderMaterial.new()
	glass.shader = BUBBLE
	var look: Array = SHIELDS.get(hero_class, [])
	if not look.is_empty():
		glass.set_shader_parameter(&"color", look[0])
		glass.set_shader_parameter(&"light", look[1])
		glass.set_shader_parameter(&"style", look[2])
	for i: int in FROST_MAX:
		var turn: float = TAU * i / FROST_MAX + 0.5
		var shard: MeshInstance3D = Toon.instance(Toon.cylinder(0.15, 0.0, 0.8, 5), Toon.material(FROST, 0.8), Vector3(cos(turn), 0.0, sin(turn)) * 0.5 + Vector3.UP * 0.28)
		# Leaning out, like ice grown from the ground around the feet.
		shard.rotation = Vector3(sin(turn) * 0.45, 0.0, -cos(turn) * 0.45)
		shard.hide()
		hero._frost.append(shard)
		hero.add_child(shard)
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
	_contact.hide()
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
	face_way(to - position)


func face_way(gap: Vector3) -> void:
	if Vector2(gap.x, gap.z).length() > 0.01:
		_facing = atan2(-gap.x, -gap.z)


func set_move(kind: Move) -> void:
	_move = kind


func move_kind() -> Move:
	return _move


## Grows with a flash when it comes, bursts and fades when it goes. True if it has just gone.
func set_shield(value: bool) -> bool:
	if value == _shielded:
		return false
	_shielded = value
	if _shield_tween != null:
		_shield_tween.kill()
	var glass: ShaderMaterial = _bubble.material_override as ShaderMaterial
	_shield_tween = create_tween().set_parallel()
	if value:
		_bubble.show()
		_bubble.scale = Vector3.ONE * 0.3
		glass.set_shader_parameter(&"fade", 1.0)
		_shield_tween.tween_property(_bubble, "scale", Vector3.ONE, SHIELD_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_shield_tween.tween_method(func(x: float) -> void: glass.set_shader_parameter(&"flash", x), 1.0, 0.0, SHIELD_IN)
	else:
		_shield_tween.tween_property(_bubble, "scale", Vector3.ONE * 1.3, SHIELD_OUT).set_ease(Tween.EASE_OUT)
		_shield_tween.tween_method(func(x: float) -> void: glass.set_shader_parameter(&"fade", x), 1.0, 0.0, SHIELD_OUT)
		_shield_tween.chain().tween_callback(_bubble.hide)
	return not value


## [color, bits] of the burst when the shield breaks.
func shield_burst() -> Array:
	var look: Array = SHIELDS.get(class_id, [Color("8fd4ff"), Color.WHITE, 0, SpellFx.Bit.SHARD])
	return [look[0], look[3]]


## Shows as many ice crystals as points of chill; they grow in, and break away when it thaws.
func set_chill(level: int) -> void:
	level = clampi(level, 0, FROST_MAX)
	if level == _chill:
		return
	for i: int in FROST_MAX:
		var shard: MeshInstance3D = _frost[i]
		var shown_now: bool = i < level
		if shown_now == shard.visible:
			continue
		var grow: Tween = shard.create_tween()
		if shown_now:
			shard.show()
			shard.scale = Vector3.ONE * 0.2
			grow.tween_property(shard, "scale", Vector3.ONE * (1.25 if level == FROST_MAX else 1.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			grow.tween_property(shard, "scale", Vector3.ONE * 0.05, 0.25).set_ease(Tween.EASE_IN)
			grow.tween_callback(shard.hide)
	if level == FROST_MAX:
		for shard: MeshInstance3D in _frost:
			shard.create_tween().tween_property(shard, "scale", Vector3.ONE * 1.25, 0.3)
	_chill = level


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


static func _make_aura(look: Array) -> CPUParticles3D:
	var bits: CPUParticles3D = SpellFx._make_bits(look[0], look[1], 1.0, look[2], 2.4)
	bits.one_shot = false
	bits.explosiveness = 0.0
	bits.lifetime_randomness = 0.4
	# Full from the start, not filling up while the match begins.
	bits.preprocess = bits.lifetime
	# They go with the hero: it is filled before the hero is put on its tile.
	bits.local_coords = true
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	bits.emission_ring_axis = Vector3.UP
	bits.emission_ring_radius = look[5]
	bits.emission_ring_inner_radius = look[5] * 0.4
	bits.emission_ring_height = 0.3
	bits.position = Vector3.UP * look[3]
	bits.direction = Vector3.UP
	bits.spread = 30.0
	bits.initial_velocity_min = 0.02
	bits.initial_velocity_max = 0.12
	bits.gravity = Vector3.UP * look[4]
	bits.damping_min = 0.0
	bits.damping_max = 0.1
	# Bigger than the bits of a spell: they must read at the distance of the board.
	# Petals and feathers are bigger already.
	var size: float = AURA_SIZE * (0.45 if look[1] in [SpellFx.Bit.PETAL, SpellFx.Bit.FEATHER] else 1.0)
	bits.scale_amount_min *= size
	bits.scale_amount_max *= size
	return bits


## Its turn: a dashed ring turns under it.
func set_active(value: bool) -> void:
	_active = value
	_turn_ring.visible = value and _alive


## Where the spell leaves from: the right hand, or the chest.
func hand_position() -> Vector3:
	if _hand != null and _hand.is_inside_tree():
		return _hand.global_position
	return global_position + Vector3.UP * 1.0


## Light that grows in the hand while the spell is prepared, then bursts when it goes. Freed by itself.
func charge(color: Color, duration: float) -> void:
	if _hand == null or duration <= 0.0:
		return
	var glow: MeshInstance3D = SpellFx.mote(color)
	var heart: MeshInstance3D = SpellFx.mote(Color.WHITE.lerp(color, 0.3))
	for piece: MeshInstance3D in [glow, heart]:
		piece.top_level = true
		piece.scale = Vector3.ZERO
		add_child(piece)
	var tween: Tween = create_tween()
	tween.tween_method(func(weight: float) -> void:
		if not is_instance_valid(glow):
			return
		var at: Vector3 = hand_position()
		var swell: float = weight * weight * (1.0 + 0.12 * sin(weight * 40.0))
		glow.global_position = at
		heart.global_position = at
		glow.scale = Vector3.ONE * (0.15 + 0.55 * swell)
		heart.scale = Vector3.ONE * (0.05 + 0.22 * swell), 0.0, 1.0, duration * 0.95)
	tween.tween_method(func(life: float) -> void:
		glow.set_instance_shader_parameter("life", life)
		heart.set_instance_shader_parameter("life", life)
		glow.scale = Vector3.ONE * (0.7 + life * 0.9), 0.0, 1.0, duration * 0.25)
	tween.tween_callback(glow.queue_free)
	tween.tween_callback(heart.queue_free)


## Raises the weapon, stays like that a few seconds.
func cheer() -> void:
	clips.play(CHEERS.get(class_id, &"victory"), BLEND)


## `away` is the direction of the blow on the ground, zero if from nowhere. `power` goes from 0 to about 1.5.
## `tint`: the color of the spell that hits, white for the others.
func hit(duration: float, away: Vector3 = Vector3.ZERO, power: float = 0.0, tint: Color = Color.WHITE) -> void:
	if _alive:
		clips.play(&"hit_light", 0.05, clips.get_animation(&"hit_light").length / duration)
	if _flash != null:
		_flash.kill()
	var light: Color = Color.WHITE.lerp(tint, 0.8)
	for part: MeshInstance3D in _parts:
		part.set_instance_shader_parameter("flash_tint", light)
	_set_flash(1.0)
	_flash = create_tween()
	# Short: a blink of the blow, not a white shape.
	_flash.tween_method(_set_flash, 1.0, 0.0, duration * (0.35 + power * 0.3))
	if _recoil != null:
		_recoil.kill()
	_body.position = Vector3.ZERO
	if _alive and not GameSettings.reduce_motion:
		# Flattened by the blow, then back with a small bounce.
		var squash: float = clampf(0.06 + power * 0.1, 0.06, 0.2)
		if _squash != null:
			_squash.kill()
		_body.scale = _body_scale * Vector3(1.0 + squash * 0.7, 1.0 - squash, 1.0 + squash * 0.7)
		_squash = create_tween()
		_squash.tween_property(_body, "scale", _body_scale, duration * 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if away != Vector3.ZERO and _alive:
		var back: Vector3 = basis.inverse() * away.normalized() * RECOIL * clampf(power + 0.25, 0.0, 1.0)
		_recoil = create_tween()
		_recoil.tween_property(_body, "position", back, duration * 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_recoil.tween_property(_body, "position", Vector3.ZERO, duration * 0.75).set_trans(Tween.TRANS_SINE)


## Up, then down, whatever the way along the ground.
func jump(duration: float, height: float = JUMP_HEIGHT) -> void:
	if _recoil != null:
		_recoil.kill()
	_recoil = create_tween()
	_recoil.tween_property(_body, "position:y", height, duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_recoil.tween_property(_body, "position:y", 0.0, duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## High up, a moment in the air, then down like a stone. The way along the ground is the caller's.
func leap(duration: float) -> void:
	if _recoil != null:
		_recoil.kill()
	_recoil = create_tween()
	_recoil.tween_interval(duration * LEAP_OFF)
	_recoil.tween_property(_body, "position:y", LEAP_HEIGHT, duration * (LEAP_TOP - LEAP_OFF)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_recoil.tween_property(_body, "position:y", LEAP_HEIGHT * 1.05, duration * (LEAP_DIVE - LEAP_TOP)).set_trans(Tween.TRANS_SINE)
	_recoil.tween_property(_body, "position:y", 0.0, duration * (1.0 - LEAP_DIVE)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## On the edge of a chasm: leans over it, catches itself, stands again. `toward` is in the world.
func teeter(toward: Vector3, duration: float) -> void:
	_lean(toward, [[0.38, 0.2], [-0.14, 0.25], [0.16, 0.2], [0.0, 0.35]], duration)


## Thrown along `way` (in the world): the feet go first, the body lags behind, then it skids and stands again.
func shove(way: Vector3, duration: float) -> void:
	if not _alive or GameSettings.reduce_motion:
		return
	clips.play(&"hit_light", 0.05, clips.get_animation(&"hit_light").length / (duration * 1.4))
	_lean(-way, [[0.42, 0.15], [0.36, 0.6], [-0.16, 0.35], [0.06, 0.3], [0.0, 0.3]], duration)
	if _squash != null:
		_squash.kill()
	# Lands low on the skid, then up again.
	_squash = create_tween()
	_squash.tween_interval(duration * 0.75)
	_squash.tween_property(_body, "scale", _body_scale * Vector3(1.12, 0.84, 1.12), duration * 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash.tween_property(_body, "scale", _body_scale, duration * 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Tilts the body towards `toward` (in the world) by each [angle, share of the duration] in turn.
func _lean(toward: Vector3, steps: Array, duration: float) -> void:
	toward.y = 0.0
	if not _alive or toward == Vector3.ZERO:
		return
	if _sway != null:
		_sway.kill()
	# In the frame of the body, which is turned on the hero.
	var axis: Vector3 = Basis.from_euler(_body_rotation).inverse() * Vector3.UP.cross(basis.inverse() * toward.normalized())
	_sway = create_tween().set_trans(Tween.TRANS_SINE)
	for lean: Array in steps:
		_sway.tween_property(_body, "rotation", _body_rotation + axis * lean[0], duration * lean[1])


func die(duration: float) -> void:
	_alive = false
	_turn_ring.hide()
	_shielded = false
	_bubble.hide()
	clips.play(&"death", BLEND, clips.get_animation(&"death").length / duration)


## Back on its feet for a new round.
func revive() -> void:
	if not _alive:
		_alive = true
		clips.play(&"idle_ready")


## Light sent back by the floor and the sky, from WorldMap.bounce.
func set_bounce(light: Array[Vector3]) -> void:
	for part: MeshInstance3D in _parts:
		part.set_instance_shader_parameter("bounce_ground", light[0])
		part.set_instance_shader_parameter("bounce_sky", light[1])


func _set_flash(weight: float) -> void:
	for part: MeshInstance3D in _parts:
		part.set_instance_shader_parameter("flash", weight * weight)


func _process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _facing, minf(1.0, delta * TURN_SPEED))
	if _aura != null:
		_aura.emitting = _alive and _fade >= 1.0 and is_visible_in_tree()
	if _turn_ring.visible:
		_turn_ring.rotate_y(delta * (0.25 if GameSettings.reduce_motion else 0.9))
		var breath: float = 1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.004)
		_turn_ring.scale = Vector3(breath, 1.0, breath)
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
