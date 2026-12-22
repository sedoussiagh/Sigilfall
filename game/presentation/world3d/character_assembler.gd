class_name CharacterAssembler
extends RefCounted
## Builds a character from parts on the shared skeleton. Every class uses the same body, the same
## bones and the same animations (docs/06 sections 4 and 5).

const PARTS: String = "res://assets/characters/heroes.glb"
const BODY: StringName = &"body_a"
## Heroes with a face of their own.
const BODIES: Dictionary[StringName, StringName] = {&"nyra": &"body_nyra", &"aela": &"body_nyra"}
## Their clothes hide everything: the body would only come through.
const COVERED: Array[StringName] = [&"kael", &"warden", &"shade", &"morgrave"]
## Clips of heroes who have none of their own yet, made from the clip of another (backlog M1-28).
const BORROWED: Dictionary[StringName, StringName] = {&"ult_aela": &"ult_nyra", &"ult_ren": &"ult_shade"}
const IDLE: StringName = &"idle_ready"
const LOOPS: Array[StringName] = [IDLE, &"walk", &"dash"]
## Classes that stand in their own way: this clip takes the place of IDLE.
const IDLES: Dictionary[StringName, StringName] = {&"kael": &"idle_kael", &"warden": &"idle_warden", &"shade": &"idle_shade",
	&"morgrave": &"idle_morgrave"}
## Per class: the clothes that bend with the body, and the rigid parts with their socket bone.
const OUTFITS: Dictionary[StringName, StringName] = {
	&"pyra": &"outfit_pyra", &"kael": &"outfit_kael", &"warden": &"outfit_warden", &"shade": &"outfit_shade", &"nyra": &"outfit_nyra",
	&"morgrave": &"outfit_morgrave", &"aela": &"outfit_nyra", &"ren": &"outfit_shade"}
const ACCESSORIES: Dictionary[StringName, Dictionary] = {
	&"pyra": {&"acc_staff": &"socket_hand_r"},
	&"kael": {&"acc_helmet": &"socket_head", &"acc_hammer": &"socket_hand_r", &"acc_shield": &"socket_hand_l"},
	&"warden": {&"acc_ice_hood": &"socket_head", &"acc_ice_staff": &"socket_hand_r"},
	&"shade": {&"acc_hood": &"socket_head", &"acc_dagger_r": &"socket_hand_r", &"acc_dagger_l": &"socket_hand_l"},
	&"nyra": {&"acc_spear": &"socket_hand_r"},
	&"morgrave": {&"acc_greathelm": &"socket_head", &"acc_greatsword": &"socket_hand_r"},
	# Parts of other heroes until they have their own (backlog).
	&"aela": {},
	&"ren": {&"acc_dagger_r": &"socket_hand_r"},
}


## The character faces -Z. It holds a Skeleton3D and an AnimationPlayer.
static func build(class_id: StringName) -> Node3D:
	var character: Node3D = (load(PARTS) as PackedScene).instantiate()
	character.rotation.y = PI
	var skeleton: Skeleton3D = character.find_children("*", "Skeleton3D", true, false)[0]
	var accessories: Dictionary = ACCESSORIES.get(class_id, {})
	for part: MeshInstance3D in character.find_children("*", "MeshInstance3D", true, false):
		var id: StringName = StringName(part.name)
		if accessories.has(id):
			PropKit.use_game_materials(part.mesh)
			_attach(part, skeleton, accessories[id])
		elif (id == BODIES.get(class_id, BODY) and class_id not in COVERED) or id == OUTFITS.get(class_id, &""):
			PropKit.use_game_materials(part.mesh)
		else:
			part.free()
	var player: AnimationPlayer = animations_of(character)
	var shared: AnimationLibrary = player.get_animation_library(&"")
	for clip: StringName in BORROWED:
		if not shared.has_animation(clip):
			shared.add_animation(clip, shared.get_animation(BORROWED[clip]))
	if IDLES.has(class_id):
		# A copy: the library of the file is shared by every hero.
		var library: AnimationLibrary = player.get_animation_library(&"").duplicate()
		library.remove_animation(IDLE)
		library.add_animation(IDLE, player.get_animation(IDLES[class_id]))
		player.remove_animation_library(&"")
		player.add_animation_library(&"", library)
	for clip: StringName in LOOPS:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var life: HeroLife = HeroLife.create(class_id, character)
	if life != null:
		character.add_child(life)
	return character


## The mesh of one part alone, with the materials of the game.
static func part(id: StringName) -> Mesh:
	var all: Node3D = (load(PARTS) as PackedScene).instantiate()
	var mesh: Mesh = null
	for found: MeshInstance3D in all.find_children(String(id), "MeshInstance3D", true, false):
		mesh = found.mesh
	all.free()
	PropKit.use_game_materials(mesh)
	return mesh


static func animations_of(character: Node3D) -> AnimationPlayer:
	return character.find_children("*", "AnimationPlayer", true, false)[0]


static func meshes_of(character: Node3D) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	meshes.assign(character.find_children("*", "MeshInstance3D", true, false))
	return meshes


static func _attach(part: MeshInstance3D, skeleton: Skeleton3D, socket: StringName) -> void:
	var holder: BoneAttachment3D = BoneAttachment3D.new()
	holder.name = "%s_holder" % part.name
	skeleton.add_child(holder)
	holder.bone_name = socket
	part.get_parent().remove_child(part)
	part.owner = null
	holder.add_child(part)
	# Accessories are modeled in the axes of the T-pose, not in those of the bone.
	part.transform = Transform3D(skeleton.get_bone_global_rest(skeleton.find_bone(socket)).basis.inverse(), Vector3.ZERO)
