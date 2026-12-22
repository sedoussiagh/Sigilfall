extends GutTest
## What makes a blow felt: effects of the spells, stop, shake, recoil, close-up. Nothing of it may stay.

## Remembers where the last spell was aimed.
class AimSpy extends BoardDisplay:
	var aimed: Vector2i = NO_TILE

	func begin_cast(_player: int, _ability_id: StringName, target: Vector2i, _duration: float) -> void:
		aimed = target


var screen: MatchScreen
var world: BoardWorld


func before_each() -> void:
	GameSettings.reduce_motion = false
	Strings.install()
	var options: MatchOptions = MatchOptions.new()
	options.use_timer = false
	options.save_replay = false
	options.class_ids = [&"shade", &"pyra"]
	options.map_id = &"graybox_01"
	screen = MatchScreen.new()
	screen.size = Vector2(1280, 720)
	add_child_autofree(screen)
	screen.start(options, Fixture.data(), 5)
	var state: MatchState = screen.controller.state
	state.phase = MatchState.Phase.TURN
	state.active_player = 0
	state.ap = 6
	state.units[0].pos = Vector2i(4, 2)
	state.units[1].pos = Vector2i(5, 2)
	screen.board.show_state(state)
	world = screen.board as BoardWorld
	# The whole board: the camera doesn't move by itself.
	world.zoom_camera(-1, false)
	screen.player.time_scale = 0.3


func after_each() -> void:
	GameSettings.reduce_motion = false


func _damage(amount: int, critical: bool, left: int, source: StringName = &"backstab") -> GameEvent:
	return GameEvent.new(&"DamageDealt", {"player": 1, "amount": amount, "absorbed": 0, "source": source,
		"critical": critical, "smoke": 0, "hp": left, "shield": 0})


func test_every_spell_draws_something_when_it_hits() -> void:
	for hero: ClassDef in Fixture.data().heroes.values():
		var id: StringName = hero.id
		for ability: AbilityDef in hero.abilities:
			assert_true(SpellFx.HIT.has("%s_%s" % [id, ability.id]), "%s %s" % [id, ability.id])


## Puts these heroes on the board, in the place of the usual ones.
func _play(first: StringName, second: StringName, mine: Vector2i, theirs: Vector2i) -> void:
	for i: int in 2:
		var hero: ClassDef = Fixture.data().heroes[[first, second][i]]
		world.shown.units[i].hero = [first, second][i]
		world.shown.units[i].class_id = hero.id
		world.shown.units[i].pos = [mine, theirs][i]


func test_a_line_strikes_the_enemy_not_the_tile_clicked() -> void:
	_play(&"aela", &"pyra", Vector2i(4, 2), Vector2i(7, 2))
	var click: Vector2i = Vector2i(5, 2)
	var path: Array[Vector3] = world._path_of(0, &"hawk_arrow", click)
	assert_eq(world._struck_by(0, &"hawk_arrow", click, path), world._spot(Vector2(7, 2)))
	world.shown.units[1].pos = Vector2i(7, 5)
	assert_eq(world._struck_by(0, &"hawk_arrow", click, path), path.back(), "nobody on the line: its end")
	assert_eq(world._struck_by(0, &"heavy_arrow", click, path), world._spot(Vector2(click)), "the others: the tile")


func test_a_crossing_cuts_the_enemy_after_the_dash() -> void:
	for id: StringName in [&"ren_crossing", &"ren_last_breath"]:
		for step: Array in SpellFx.HIT[id]:
			assert_ne(step[1], "target", "nothing on the landing tile")
		assert_true(SpellFx.HIT.has("%s_cuts" % id))
	_play(&"ren", &"pyra", Vector2i(6, 2), Vector2i(5, 2))
	world.show_cut(0, 1, &"wind_blade", 0.1)
	assert_eq(world.fx.get_child_count(), 0, "only the spells that cross")
	world.show_cut(0, 1, &"crossing", 0.1)
	assert_gt(world.fx.get_child_count(), 0)


func test_the_enemy_does_not_see_where_a_trap_is_laid() -> void:
	screen.player.time_scale = 0.05
	for hero: Array in [[&"aela:sentinel", &"wolf_trap"], [&"shade:illusionist", &"trap"]]:
		for viewer: int in [0, 1]:
			_play(hero[0], &"pyra", Vector2i(4, 2), Vector2i(8, 2))
			var board: AimSpy = AimSpy.new()
			autofree(board)
			board.shown = world.shown
			board.viewer = viewer
			screen.player.board = board
			await screen.player._show(GameEvent.new(&"AbilityCast", {"player": 0, "ability": hero[1], "target": Vector2i(4, 4), "ap": 4}))
			assert_eq(board.aimed, Vector2i(4, 4) if viewer == 0 else Vector2i(4, 2), "%s seen by %d" % [hero[1], viewer])
	screen.player.board = world


func test_nothing_flies_ahead_of_a_jump_a_trap_or_a_line() -> void:
	for hero: ClassDef in Fixture.data().heroes.values():
		for ability: AbilityDef in hero.abilities:
			if ["jump", "set_trap", "strike_crossed", "damage_line"].any(ability.has_op) and ability.kind != &"ultimate":
				assert_true(ability.id in BoardWorld.NO_BOLT, ability.id)


func test_the_wolf_trap_closes_its_jaws_and_the_other_trap_does_not() -> void:
	for hero: Array in [[&"aela:sentinel", 2], [&"shade:illusionist", 0]]:
		_play(hero[0], &"pyra", Vector2i(4, 2), Vector2i(7, 2))
		var before: Array[Node] = world.fx.get_children()
		world.begin_trap(Vector2i(7, 2), 0, 0.05)
		var jaws: Array[Node] = world.fx.get_children().filter(func(piece: Node) -> bool:
			return not piece in before and piece is MeshInstance3D and piece.mesh == SpellFx._jaw_mesh())
		assert_eq(jaws.size(), hero[1], String(hero[0]))


func test_effects_remove_themselves() -> void:
	var path: Array[Vector3] = [Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT * 2.0]
	for key: StringName in SpellFx.HIT:
		world.fx.prepare(key, path, path.back(), 0.05)
		world.fx.hit(key, path, path.back(), 0.05)
	world.fx.comet_lands(Vector3.ZERO, 1.0, 0.05)
	assert_gt(world.fx.get_child_count(), 50)
	await wait_until(func() -> bool: return world.fx.get_child_count() == 0, 5.0)
	assert_eq(world.fx.get_child_count(), 0)
	assert_eq(world.fx._bits.size(), 0)


func test_marks_on_the_ground_fade_in_a_few_turns() -> void:
	world.fx.stain(Vector3.ZERO, SpellFx.SOOT, 1.0, 0.05)
	var marks: int = world.fx.lasting.get_child_count()
	assert_gt(marks, 0)
	for turn: int in SpellFx.MARK_TURNS - 1:
		world.begin_turn(0)
	await wait_seconds(0.8)
	assert_eq(world.fx.lasting.get_child_count(), marks, "still there before the last turn")
	world.begin_turn(0)
	await wait_until(func() -> bool: return world.fx.lasting.get_child_count() < marks, 2.0)
	assert_eq(world.fx.lasting.get_child_count(), marks - 1)


func test_a_hard_blow_blurs_the_picture_then_it_clears() -> void:
	world.shake(1.0, 0.4)
	world._process(0.016)
	assert_gt(float(world._picture.get_shader_parameter("blur")), 0.5)
	for frame: int in 40:
		world._process(0.016)
	assert_eq(float(world._picture.get_shader_parameter("blur")), 0.0)


func test_air_trembles_over_fire_then_calms() -> void:
	var at: Vector3 = WorldMap.place(Vector2(world.shown.units[1].pos), world.shown.board.map.size)
	world.fx.heat(at, 1.0, 0.3)
	world.fx._process(0.05)
	world._process(0.016)
	var heat: PackedVector4Array = world._picture.get_shader_parameter("heat")
	assert_gt(heat[0].w, 0.0, "a hot place reaches the picture")
	assert_gt(heat[0].z, 0.0, "with a size on screen")
	world.fx._process(0.5)
	world._process(0.016)
	heat = world._picture.get_shader_parameter("heat")
	assert_eq(heat[0].w, 0.0, "gone when it is over")


func test_no_animation_means_no_effect() -> void:
	world.fx.hit(&"pyra_inferno", [Vector3.ZERO, Vector3.RIGHT] as Array[Vector3], Vector3.RIGHT, 0.0)
	world.shake(1.0, 0.0)
	assert_eq(world.fx.get_child_count(), 0)
	assert_eq(world._shake, 0.0)


func test_strong_and_critical_blows_shake_then_everything_is_back() -> void:
	screen.player._caster = 0
	await screen.player._show(_damage(20, false, 200))
	assert_eq(world._shake, 0.0, "too weak")
	assert_eq(world._viewport.process_mode, Node.PROCESS_MODE_INHERIT)
	watch_signals(screen.player)
	screen.player._blow(world.shown.units[1], _damage(60, false, 140).data)
	assert_eq(world._viewport.process_mode, Node.PROCESS_MODE_DISABLED, "everything stops")
	await wait_until(func() -> bool: return world._shake > 0.0, 2.0)
	var strong: float = world._shake
	await wait_until(func() -> bool: return world._shake == 0.0, 2.0)
	screen.player._blow(world.shown.units[1], _damage(60, true, 80).data)
	await wait_until(func() -> bool: return world._shake > 0.0, 2.0)
	assert_gt(world._shake, strong, "a critical hit shakes more")
	await wait_until(func() -> bool: return world._shake == 0.0, 2.0)
	assert_almost_eq(Vector2(world.camera.h_offset, world.camera.v_offset), Vector2.ZERO, Vector2(0.001, 0.001))
	await wait_seconds(0.3)
	assert_almost_eq(world._heroes[1]._body.position, Vector3.ZERO, Vector3.ONE * 0.01)
	assert_eq(world._viewport.process_mode, Node.PROCESS_MODE_INHERIT)


func test_the_hero_is_thrown_away_from_the_blow() -> void:
	world.show_hit(1, 0.4, Vector2i(4, 2), 1.0)
	var hero: HeroModel = world._heroes[1]
	var thrown: Callable = func() -> bool: return (hero.basis * hero._body.position).x > 0.1
	await wait_until(thrown, 0.4)
	assert_true(thrown.call())


func test_fire_does_not_stop_the_game() -> void:
	await screen.player._show(_damage(40, false, 100, &"fire"))
	assert_eq(world._shake, 0.0)
	assert_eq(world._heroes[1]._body.position, Vector3.ZERO)


func test_the_camera_comes_near_the_final_blow_then_goes_back() -> void:
	var before: Transform3D = world.camera.transform
	world.close_up(1, 0.1, 0.35)
	await wait_seconds(0.25)
	assert_lt(world.camera._scale, 0.6)
	world.refresh()
	assert_lt(world.camera._scale, 0.6, "the next events don't move it")
	world.end_close_up(0.1)
	await wait_seconds(0.25)
	assert_almost_eq(world.camera.position, before.origin, Vector3.ONE * 0.01)


func test_reduced_motion_keeps_the_camera_still() -> void:
	GameSettings.reduce_motion = true
	var before: Transform3D = world.camera.transform
	world.shake(1.0, 0.5)
	world.close_up(1, 0.1, 0.35)
	await wait_seconds(0.2)
	world.end_close_up(0.1)
	assert_eq(world._shake, 0.0)
	assert_eq(world.camera.transform, before)


func test_an_ultimate_darkens_the_world_then_everything_is_back() -> void:
	assert_true(world.is_ultimate(0, &"assassinate"))
	assert_false(world.is_ultimate(0, &"backstab"))
	var before: Transform3D = world.camera.transform
	var light: float = world._map._sun.light_energy
	world.begin_cast(0, &"assassinate", Vector2i(5, 2), 0.3)
	assert_eq(world._heroes[0].clips.current_animation, "ult_shade")
	await wait_seconds(0.2)
	assert_lt(world._map._sun.light_energy, light * 0.5)
	assert_lt(world.camera._scale, 0.5, "near the enemy")
	assert_gt(world._title_weight, 0.9)
	await wait_until(func() -> bool: return world._title_weight == 0.0 and not world.camera.is_moving(), 3.0)
	assert_almost_eq(world._map._sun.light_energy, light, 0.001)
	assert_eq(world._title_weight, 0.0)
	assert_almost_eq(world.camera.position, before.origin, Vector3.ONE * 0.01)


func test_every_ultimate_has_its_own_clip() -> void:
	for hero: ClassDef in Fixture.data().heroes.values():
		var id: StringName = hero.id
		for ability: AbilityDef in hero.abilities:
			var clip: StringName = HeroModel.clip_for(id, ability.id, false)
			assert_eq(clip == StringName("ult_%s" % id), ability.kind == &"ultimate", "%s %s" % [id, ability.id])
