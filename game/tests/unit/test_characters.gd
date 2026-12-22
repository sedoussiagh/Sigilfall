extends GutTest
## Every class stands on the same skeleton and has the same clips.

const CLASSES: Array[StringName] = [&"pyra", &"kael", &"warden", &"shade", &"nyra", &"morgrave", &"aela", &"ren"]
const MAX_TRIANGLES: int = 30000


func test_classes_share_the_rig_and_the_animations() -> void:
	var bones: Array = []
	var clips: Array = []
	for id: StringName in CLASSES:
		var character: Node3D = autofree(CharacterAssembler.build(id))
		var skeleton: Skeleton3D = character.find_children("*", "Skeleton3D", true, false)[0]
		var names: Array = range(skeleton.get_bone_count()).map(func(i: int) -> String: return skeleton.get_bone_name(i))
		bones.append(names)
		clips.append(CharacterAssembler.animations_of(character).get_animation_list())
	for i: int in CLASSES.size():
		assert_eq(bones[i], bones[0], CLASSES[i])
		assert_eq(clips[i], clips[0], CLASSES[i])
	var profile: SkeletonProfileHumanoid = SkeletonProfileHumanoid.new()
	for i: int in profile.bone_size:
		if profile.is_required(i):
			assert_true(String(profile.get_bone_name(i)) in bones[0], profile.get_bone_name(i))


func test_each_class_has_its_parts_within_the_budget() -> void:
	for id: StringName in CLASSES:
		var character: Node3D = autofree(CharacterAssembler.build(id))
		var names: Array = []
		var triangles: int = 0
		for part: MeshInstance3D in CharacterAssembler.meshes_of(character):
			names.append(StringName(part.name))
			triangles += part.mesh.get_faces().size() / 3
		var body: int = 0 if id in CharacterAssembler.COVERED else 1
		assert_eq(names.size(), body + 1 + CharacterAssembler.ACCESSORIES[id].size(), id)
		assert_true(CharacterAssembler.OUTFITS[id] in names)
		assert_lt(triangles, MAX_TRIANGLES, id)


func test_loose_hair_and_cloth_have_their_bones_and_gestures_their_clips() -> void:
	assert_eq(HeroLife.CHAINS.size(), CharacterAssembler.OUTFITS.size())
	for id: StringName in HeroLife.CHAINS:
		var character: Node3D = CharacterAssembler.build(id)
		add_child_autofree(character)
		var skeleton: Skeleton3D = character.find_children("*", "Skeleton3D", true, false)[0]
		for chain: Array in HeroLife.CHAINS[id]:
			for bone: String in [chain[0], chain[1]]:
				assert_gt(skeleton.find_bone(bone), -1, bone)
		for clip: StringName in HeroLife.FIDGETS[id]:
			assert_true(CharacterAssembler.animations_of(character).has_animation(clip), clip)


func test_every_ability_has_a_clip() -> void:
	for id: StringName in CLASSES:
		var hero: HeroModel = HeroModel.create(id, 0)
		add_child_autofree(hero)
		var abilities: Array[AbilityDef] = []
		for style: ClassDef in Fixture.data().styles_of(id):
			abilities.append_array(style.abilities)
		for ability: AbilityDef in abilities:
			for on_self: bool in [true, false]:
				hero.cast(ability.id, on_self, 0.4)
				assert_true(hero.clips.is_playing(), ability.id)
				assert_ne(hero.clips.current_animation, "idle_ready", ability.id)


func test_a_hero_falls_then_gets_up_for_the_next_round() -> void:
	var hero: HeroModel = HeroModel.create(&"kael", 1)
	add_child_autofree(hero)
	hero.die(0.8)
	hero.hit(0.2)
	assert_eq(hero.clips.current_animation, "death")
	hero.revive()
	assert_eq(hero.clips.current_animation, "idle_ready")


func test_attacks_hit_at_the_same_time() -> void:
	var hero: HeroModel = HeroModel.create(&"pyra", 0)
	add_child_autofree(hero)
	for clip: StringName in [&"cast_ranged", &"cast_self", &"melee_light", &"shield_bash"]:
		assert_gt(hero.clips.get_animation(clip).length, HeroModel.IMPACT, clip)
	for id: StringName in HeroModel.ATTACKS:
		assert_gt(hero.clips.get_animation("ult_%s" % id).length, HeroModel.ULTIMATE, id)


## The materials of a mesh share numbered places: "fade" of the outline once made the models white.
func test_the_shaders_agree_on_the_place_of_their_instance_values() -> void:
	var places: RegEx = RegEx.create_from_string("instance uniform \\w+ (fade|flash) .*instance_index\\((\\d)\\)")
	var found: int = 0
	for path: String in ["toon.gdshaderinc", "outline.gdshader", "shell_fade.gdshader"]:
		for place: RegExMatch in places.search_all(load("res://assets/shaders/" + path).code):
			assert_eq(place.get_string(2), "0" if place.get_string(1) == "fade" else "1", path)
			found += 1
	assert_eq(found, 4)
