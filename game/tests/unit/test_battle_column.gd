extends GutTest
## The column of the match: both sizes, both sides, spells, portrait, and the card of the enemy.

const PATH: String = "user://test_column.cfg"

var screen: MatchScreen
var _path: String = GameSettings.path


func before_each() -> void:
	GameSettings.path = PATH
	GameSettings.column_right = false
	GameSettings.column_wide = false
	Strings.install()
	_open([&"pyra", &"kael"])


func after_each() -> void:
	DirAccess.remove_absolute(PATH)
	GameSettings.path = _path
	GameSettings.column_right = false
	GameSettings.column_wide = false


func _open(classes: Array[StringName]) -> void:
	var options: MatchOptions = MatchOptions.new()
	options.use_timer = false
	options.save_replay = false
	options.local_player = 0
	options.class_ids = classes
	screen = MatchScreen.new()
	screen.size = Vector2(1280, 720)
	add_child_autofree(screen)
	screen.start(options, Fixture.data(), 5)
	screen.player.time_scale = 0.0
	var state: MatchState = screen.controller.state
	state.phase = MatchState.Phase.TURN
	state.active_player = 0
	state.ap = 6
	state.move_left = 4
	state.units[0].pos = Vector2i(7, 3)
	state.units[1].pos = Vector2i(9, 3)
	screen.board.show_state(state)
	screen._refresh()


func test_every_spell_has_its_icon() -> void:
	for hero: ClassDef in Fixture.data().heroes.values():
		var id: StringName = hero.id
		for ability: AbilityDef in hero.abilities:
			assert_true(ResourceLoader.exists(SpellButton.FOLDER % [id, ability.id]), "%s %s" % [id, ability.id])


func test_everything_fits_in_both_sizes_and_the_board_never_goes_under() -> void:
	var column: BattleColumn = screen.hud.column
	for i: int in 4:
		var inside: Rect2 = Rect2(Vector2.ZERO, column.size)
		var parts: Array[Control] = [column.portrait, column.end_button]
		parts.append_array(column.buttons.values())
		parts.append_array(column.tools.values())
		for part: Control in parts:
			assert_true(inside.encloses(part.get_rect()), "%d %s" % [i, part.get_rect()])
			for other: Control in parts:
				assert_true(part == other or not part.get_rect().intersects(other.get_rect()), "%d %s %s" % [i, part.get_rect(), other.get_rect()])
		for view: MatchOptions.View in [MatchOptions.View.WORLD, MatchOptions.View.ISOMETRIC, MatchOptions.View.TOP]:
			screen.set_view(view)
			if screen.board is BoardWorld:
				(screen.board as BoardWorld).zoom_camera(-1, false)
			for tile: Vector2i in screen.board.shown.board.map.all_tiles():
				var pixel: Vector2 = screen.board.position + screen.board.center_of(tile)
				if column.get_rect().has_point(pixel) or not Rect2(Vector2.ZERO, screen.size).has_point(pixel):
					fail_test("layout %d, view %d: tile %s is hidden" % [i, view, tile])
					return
		if i == 1:
			column.toggle_side()
		else:
			column.toggle_wide()


func test_size_and_side_are_kept() -> void:
	screen._press_key(KEY_C)
	screen._press_key(KEY_X)
	assert_eq(screen.hud.column.size.x, BattleColumn.WIDE)
	assert_gt(screen.hud.column.position.x, 900.0)
	GameSettings.column_right = false
	GameSettings.column_wide = false
	GameSettings.read()
	assert_true(GameSettings.column_right and GameSettings.column_wide)


func test_changing_the_column_keeps_the_aimed_spell() -> void:
	screen.select(&"fireball")
	screen.hud.column.toggle_wide()
	assert_eq(screen.selected, &"fireball")
	assert_true(screen.hud.ability_buttons[&"fireball"].button_pressed)


func test_points_of_the_spell_blink_only_if_it_can_be_cast() -> void:
	var column: BattleColumn = screen.hud.column
	column.ability_hovered.emit(&"fireball")
	assert_eq(column.cost, 3)
	assert_true(screen.hud.detail.visible)
	column.ability_hovered.emit(&"inferno")
	assert_eq(column.cost, 0, "not ready yet")
	column.ability_hovered.emit(&"")
	assert_eq(column.cost, 0)
	assert_false(screen.hud.detail.visible)
	screen.select(&"basic")
	assert_eq(column.cost, 2)


func test_the_aimed_spell_shows_a_line_under_the_board_but_no_card() -> void:
	screen.select(&"fireball")
	assert_false(screen.hud.detail.visible, "chosen with a key, the mouse elsewhere: the card is only for the hover")
	assert_true(screen.hud._aim.visible)
	assert_string_contains(screen.hud._aim.text, screen.hud.ability_buttons[&"fireball"].key_text)
	screen.select(&"fireball")
	assert_false(screen.hud.detail.visible)
	assert_false(screen.hud._aim.visible)


func test_numbers_of_a_spell_text_get_their_color() -> void:
	var text: String = SpellCard.colored("Shield 25 to 45, then 26 to 34 damage and push 2.")
	assert_string_contains(text, "#%s]25 to 45" % Palette.SHIELD.to_html(false))
	assert_string_contains(text, "#%s]26 to 34" % Palette.DANGER.to_html(false))
	assert_string_contains(text, "#%s]2[" % Palette.TEXT.to_html(false))


func test_keys_and_numbers_choose_the_spells() -> void:
	assert_eq(screen.hud.ability_for_key(KEY_Q), &"basic")
	assert_eq(screen.hud.ability_for_key(KEY_R), &"inferno")
	assert_eq(screen.hud.ability_for_key(KEY_2), &"fireball")
	assert_eq(screen.hud.ability_for_key(KEY_7), &"")
	assert_eq(screen.hud.ability_for_key(KEY_P), &"")


func test_the_enemy_card_shows_only_under_the_mouse() -> void:
	var card: EnemyCard = screen.hud.enemy_card
	assert_false(card.visible)
	screen.board._set_hovered(Vector2i(9, 3))
	assert_true(card.visible)
	var kael: ClassDef = Fixture.data().classes[&"kael"]
	assert_eq([card._ap, card._mp, card._now], [6, kael.move, false], "what it will have")
	screen.board._set_hovered(Vector2i(7, 3))
	assert_false(card.visible, "not for my own hero")
	screen.board._set_hovered(BoardDisplay.NO_TILE)
	assert_false(card.visible)


func test_the_portrait_reacts_to_its_hero_only() -> void:
	var figure: HeroFigure = screen.hud.column.portrait.figure
	screen.hud.column.react(GameEvent.new(&"DamageDealt", {"player": 1}))
	assert_eq(figure._clips.current_animation, "idle_ready")
	screen.hud.column.react(GameEvent.new(&"DamageDealt", {"player": 0}))
	assert_eq(figure._clips.current_animation, "hit_light")
	screen.hud.column.react(GameEvent.new(&"UnitEliminated", {"player": 0}))
	assert_eq(figure._clips.current_animation, "death")
	screen._refresh()
	assert_eq(figure._clips.current_animation, "idle_ready", "on its feet for the next round")


func test_the_top_bar_says_who_plays_and_fits_beside_the_column() -> void:
	var top: TopBar = screen.hud.top
	for i: int in 2:
		for part: Rect2 in [top._plate_area(0), top._plate_area(1), top._ribbon_area(0), top._ribbon_area(1)]:
			assert_true(Rect2(Vector2.ZERO, top.size).encloses(part), str(part))
		assert_false(top.get_rect().intersects(screen.hud.column.get_rect()))
		screen.hud.column.toggle_wide()
	var clock: TurnClock = TurnClock.new(Fixture.data())
	screen.hud.show_clock(clock, 0)
	assert_eq(top._seconds, 45.0)
	assert_string_contains(top._status, "60")
	clock.advance(0, 50.0)
	screen.hud.show_clock(clock, 0)
	assert_eq(top._seconds, 55.0, "then the reserve runs")
