extends GutTest
## The 3D view: every tile clickable from every angle, and the marks match the highlights.

const FREE: Rect2 = Rect2(256, 60, 768, 564)

var board: BoardWorld


func before_each() -> void:
	board = BoardWorld.new()
	board.size = Vector2(1280, 720)
	board.free_area = FREE
	add_child_autofree(board)
	var map: MapDef = Fixture.data().maps[&"graybox_01"]
	board.show_state(Fixture.duel([&"pyra", &"kael"], Vector2i(7, 6), Vector2i(9, 6), map))


func test_every_tile_can_be_clicked_from_the_four_angles() -> void:
	board.zoom_camera(-1, false)
	for angle: int in 4:
		var wrong: Array[Vector2i] = []
		for tile: Vector2i in board.shown.board.map.all_tiles():
			var pixel: Vector2 = board.center_of(tile)
			if board.tile_at(pixel) != tile or not FREE.has_point(pixel):
				wrong.append(tile)
		assert_eq(wrong, [] as Array[Vector2i], "angle %d" % angle)
		board.turn_camera(1, false)


func test_a_click_on_the_head_of_a_targeted_hero_aims_at_it() -> void:
	var marks: BoardHighlights = BoardHighlights.new()
	marks.targets = [Vector2i(9, 6)]
	board.set_highlights(marks)
	for angle: int in 4:
		var head: Vector2 = board._pixel(board._spot(Vector2(9, 6)) + Vector3.UP * 1.25)
		assert_eq(board.tile_at(head), Vector2i(9, 6), "angle %d" % angle)
		board.turn_camera(1, false)


func test_names_of_two_heroes_side_by_side_never_cover_each_other() -> void:
	var map: MapDef = Fixture.data().maps[&"graybox_01"]
	for other: Vector2i in [Vector2i(8, 6), Vector2i(7, 5), Vector2i(8, 5)]:
		board.show_state(Fixture.duel([&"pyra", &"kael"], Vector2i(7, 6), other, map))
		for angle: int in 4:
			var gap: Vector2 = (board._above(Vector2(7, 6)) - board._above(Vector2(other))).abs()
			assert_true(gap.x >= BoardWorld.PLATE.x - 0.5 or gap.y >= BoardWorld.PLATE.y - 0.5, "%s angle %d: %s" % [other, angle, gap])
			board.turn_camera(1, false)


func test_chill_shows_as_ice_crystals_one_per_point_all_when_rooted() -> void:
	var kael: UnitState = board.shown.units[1]
	var crystals: Callable = func() -> int: return board._heroes[1]._frost.filter(func(m: MeshInstance3D) -> bool: return m.visible).size()
	assert_eq(crystals.call(), 0)
	kael.chill = 2
	board.refresh()
	assert_eq(crystals.call(), 2)
	kael.chill = 0
	kael.root = 1
	board.refresh()
	assert_eq(crystals.call(), HeroModel.FROST_MAX, "rooted")


func test_zoom_stays_in_its_levels_and_follows_the_active_unit() -> void:
	for i: int in 5:
		board.zoom_camera(1, false)
	assert_eq(board.camera.zoom, WorldCamera.ZOOMS.size() - 1)
	assert_almost_eq(board.center_of(Vector2(7, 6)), FREE.get_center(), Vector2(2, 2))
	for i: int in 5:
		board.zoom_camera(-1, false)
	assert_eq(board.camera.zoom, 0)


func test_the_usual_framing_shows_the_heroes_and_every_tile_to_click() -> void:
	assert_eq(board.camera.zoom, WorldCamera.DUEL)
	board._animated = false
	var marks: BoardHighlights = BoardHighlights.new()
	marks.targets = [Vector2i(0, 0), Vector2i(12, 2)]
	marks.reachable = {Vector2i(7, 12): []}
	board.set_highlights(marks)
	for angle: int in 4:
		for tile: Vector2i in [Vector2i(7, 6), Vector2i(9, 6), Vector2i(0, 0), Vector2i(12, 2), Vector2i(7, 12)]:
			assert_true(FREE.has_point(board.center_of(tile)), "angle %d: %s" % [angle, tile])
		board.turn_camera(1, false)
	# Nothing far to show on the next turn: the camera comes nearer.
	var far: float = board.camera._scale
	board.set_highlights(BoardHighlights.new())
	assert_eq(board.camera._scale, far, "it doesn't move at each change")
	board.shown.active_player = 1 - board.shown.active_player
	board.refresh()
	assert_lt(board.camera._scale, far)


func test_clicking_the_body_of_a_hero_picks_its_tile() -> void:
	assert_eq(board.tile_at(board.center_of(Vector2(7, 6)) - Vector2(0, 14)), Vector2i(7, 6))


func test_outside_the_board_is_no_tile() -> void:
	assert_eq(board.tile_at(Vector2(2, 2)), BoardDisplay.NO_TILE)


func test_marks_follow_the_highlights() -> void:
	var marks: BoardHighlights = BoardHighlights.new()
	marks.targets = [Vector2i(1, 1), Vector2i(2, 2)]
	marks.ghost = Vector2i(10, 6)
	marks.ghost_player = 1
	board.set_highlights(marks)
	assert_eq(board.marks.count(&"targets"), 2)
	assert_true(board._ghosts[1].visible)
	board.set_highlights(BoardHighlights.new())
	assert_eq(board.marks.count(&"targets"), 0)
	assert_false(board._ghosts[1].visible)


func test_walls_smoke_and_shadow_are_shown() -> void:
	board.show_state(Fixture.duel([&"shade", &"warden"], Vector2i(7, 6), Vector2i(9, 6), Fixture.data().maps[&"frozen_pass"]))
	var shown: MatchState = board.shown
	shown.board.walls[Vector2i(3, 3)] = {"hp": 30, "owner": 1, "timer": 3}
	shown.board.smoke[Vector2i(7, 6)] = {"owner": 0, "timer": 2, "reduction": 20}
	shown.units[0].shadow = Vector2i(5, 3)
	shown.units[0].shadow_timer = 2
	board.refresh()
	assert_eq([board.objects.walls(), board.objects.smoke_tiles()], [1, 1])
	assert_true(board.objects.shadow_of(0).visible)
	shown.board.walls.clear()
	shown.board.smoke.clear()
	shown.units[0].clear_shadow()
	board.refresh()
	assert_eq([board.objects.walls(), board.objects.smoke_tiles()], [0, 0])
	assert_false(board.objects.shadow_of(0).visible)


func test_barrels_pillars_and_slabs_are_shown() -> void:
	var map: MapDef = Fixture.data().maps[&"graybox_01"]
	assert_eq([board.props.count(MapDef.BARREL), board.props.count(MapDef.PILLAR)], [2, 2])
	var tile: Vector2i = board.shown.board.props.keys().filter(board.shown.board.is_barrel)[0]
	board.shown.board.props.erase(tile)
	board.refresh()
	assert_eq(board.props.count(MapDef.BARREL), 1)
	board.show_state(Fixture.duel([&"pyra", &"kael"], Vector2i(7, 6), Vector2i(9, 6), map))
	assert_eq(board.props.count(MapDef.BARREL), 2, "back in the next round")
	board.show_state(Fixture.duel([&"pyra", &"kael"], Vector2i(7, 6), Vector2i(8, 6), Fixture.data().maps[&"frozen_pass"]))
	assert_eq([board.props.count(MapDef.BARREL), board.props.count(MapDef.SLAB)], [0, 4])


func test_fire_and_comets_are_shown() -> void:
	var world: BoardWorld = BoardWorld.new()
	world.size = Vector2(1280, 720)
	add_child_autofree(world)
	var state: MatchState = Fixture.duel([&"pyra", &"kael"], Vector2i(2, 4), Vector2i(5, 4), Fixture.data().maps[&"graybox_01"])
	var engine: GameEngine = Fixture.engine()
	engine.apply(state, Command.ability(0, &"fireball", Vector2i(5, 4)))
	engine.apply(state, Command.ability(0, &"comet", Vector2i(5, 4)))
	world.show_state(state)
	assert_eq(world.effects.burning(), state.board.fire.size())
	assert_gt(world.effects.burning(), 0)


func test_shards_glow_and_say_what_they_give() -> void:
	Strings.install()
	var world: BoardWorld = BoardWorld.new()
	world.size = Vector2(1280, 720)
	add_child_autofree(world)
	var state: MatchState = Fixture.duel([&"pyra", &"kael"], Vector2i(2, 4), Vector2i(5, 4), Fixture.data().maps[&"graybox_01"])
	state.board.shards[Vector2i(7, 7)] = {"type": "mend", "greater": true}
	world.show_state(state)
	assert_eq(world._shard_glows.keys(), [Vector2i(7, 7)])
	var text: String = BoardDisplay.shard_text(state.board.shards[Vector2i(7, 7)], Fixture.data().shards)
	assert_string_contains(text, tr("SHARD_mend"))
	assert_string_contains(text, "90", "the greater amount")
	assert_string_contains(text, tr("SHARD_TIP_TAKE"))
	state.board.shards.clear()
	world.show_state(state)
	assert_true(world._shard_glows.is_empty())


func test_the_statuses_say_what_they_do() -> void:
	Strings.install()
	var unit: UnitState = UnitState.new()
	assert_eq(BoardDisplay.status_text(unit), "", "nothing to say")
	unit.power = 30
	unit.slow = 2
	unit.chill = 2
	var text: String = BoardDisplay.status_text(unit)
	assert_eq(text.split("
").size(), 3, text)
	assert_string_contains(text, "30")
	unit.root = 1
	assert_string_contains(BoardDisplay.status_text(unit), tr("STATUS_TIP_root"))
