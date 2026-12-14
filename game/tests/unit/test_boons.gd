extends GutTest
## Bonuses chosen between two rounds. Docs/15 section 14.

var engine: GameEngine
var state: MatchState


func before_each() -> void:
	engine = Fixture.engine()


## A duel where player 0 already has this bonus.
func _with(boon: StringName, classes: Array[StringName], a: Vector2i, b: Vector2i, map: MapDef = null) -> void:
	state = Fixture.duel(classes, a, b, map)
	state.boons[0] = [boon]
	state.units[0] = UnitState.create(0, Fixture.data().classes[classes[0]], engine.boons.total(state, 0))
	state.units[0].pos = a
	state.move_left = state.units[0].move


## Player 0 has just won a round.
func _won_round() -> void:
	state = Fixture.duel([&"pyra", &"kael"], Vector2i(2, 6), Vector2i(5, 6), Fixture.data().maps[&"graybox_01"])
	state.units[1].hp = 10
	engine.apply(state, Command.ability(0, &"basic", Vector2i(5, 6)))


func _cast(id: StringName, at: Vector2i, second: Vector2i = UnitState.NO_POS) -> Array[GameEvent]:
	var cmd: Command = Command.ability(0, id, at, second)
	assert_eq(engine.validate(state, cmd), GameEngine.OK)
	return engine.apply(state, cmd)


func _end_turns(count: int) -> void:
	for i: int in count:
		engine.apply(state, Command.end_turn(state.active_player))


func test_the_loser_chooses_first_then_the_round_starts() -> void:
	_won_round()
	assert_eq(state.phase, MatchState.Phase.BOON_PICK)
	assert_eq(state.active_player, 1)
	assert_eq(state.offers[0].size(), 3)
	assert_eq(state.offers[1].size(), 3)
	var first: StringName = state.offers[1][2]
	var second: StringName = state.offers[0][1]
	assert_eq(engine.validate(state, Command.pick_boon(0, second)), "not_your_turn")
	assert_eq(engine.validate(state, Command.pick_boon(1, &"nothing")), "bad_boon")
	assert_eq(engine.validate(state, Command.end_turn(1)), "wrong_phase")
	engine.apply(state, Command.pick_boon(1, first))
	assert_eq(state.active_player, 0)
	assert_eq(state.phase, MatchState.Phase.BOON_PICK)
	var events: Array[GameEvent] = engine.apply(state, Command.pick_boon(0, second))
	assert_eq(events[0].type, &"BoonPicked")
	assert_eq(events[1].type, &"RoundStarted")
	assert_eq(state.phase, MatchState.Phase.SPAWN_PICK)
	assert_eq(state.boons, [[second], [first]] as Array[Array])
	assert_eq(state.offers, [[], []] as Array[Array])
	assert_eq(state.active_player, 1)


func test_offers_fit_the_hero_and_never_repeat() -> void:
	state = Fixture.duel([&"pyra", &"kael"], Vector2i(1, 4), Vector2i(7, 4))
	state.boons[0] = [&"light_boots", &"lasting_embers"]
	var seen: Dictionary[StringName, bool] = {}
	for i: int in 200:
		var offer: Array[StringName] = engine.boons.draw(state, 0)
		assert_eq(offer.size(), 3)
		assert_true(offer[0] != offer[1] and offer[1] != offer[2] and offer[0] != offer[2])
		for id: StringName in offer:
			seen[id] = true
	assert_eq(seen.size(), 8, "7 for all and 1 for Pyra are left")
	assert_false(seen.has(&"light_boots") or seen.has(&"lasting_embers") or seen.has(&"long_chain"))


func test_saved_and_copied_states_keep_the_bonuses() -> void:
	_won_round()
	engine.apply(state, Command.pick_boon(1, state.offers[1][0]))
	var errors: Array[String] = []
	var text: String = JSON.stringify(state.to_dict())
	var read: MatchState = MatchState.from_dict(JsonReader.parse(text, "", errors), state.board.map)
	assert_eq(read.state_hash(), state.state_hash())
	var copy: MatchState = state.duplicate_state()
	engine.apply(copy, Command.pick_boon(0, copy.offers[0][0]))
	assert_eq(state.boons[0].size(), 0)
	assert_eq(MatchState.from_dict(copy.to_dict(), copy.board.map).state_hash(), copy.state_hash())


func test_light_boots_and_tough_skin() -> void:
	_with(&"light_boots", [&"kael", &"pyra"], Vector2i(0, 0), Vector2i(8, 8))
	assert_eq(engine.move_next_turn(state.units[0]), 4)
	_with(&"tough_skin", [&"kael", &"pyra"], Vector2i(0, 0), Vector2i(8, 8))
	assert_eq([state.units[0].hp, state.units[0].max_hp], [330, 330])


func test_reserve() -> void:
	_with(&"reserve", [&"kael", &"pyra"], Vector2i(0, 0), Vector2i(8, 8))
	_end_turns(2)
	assert_eq(state.ap, 9)


func test_opening_guard_covers_two_enemy_turns_for_both() -> void:
	for guarded: int in 2:
		_won_round()
		state.offers = [[&"keen_eye"], [&"keen_eye"]]
		state.offers[guarded] = [&"opening_guard"]
		for player: int in [1, 0]:
			engine.apply(state, Command.pick_boon(player, state.offers[player][0]))
		for i: int in 2:
			engine.apply(state, Command.pick_spawn(state.active_player, engine.legal_spawns(state, state.active_player)[0]))
		var covered: int = 0
		for i: int in 6:
			if state.active_player != guarded:
				covered += int(state.units[guarded].shield == 40)
			_end_turns(1)
		assert_eq(covered, 2, "player %d" % guarded)


func test_keen_eye() -> void:
	var counts: Array[int] = []
	for boon: StringName in [&"reserve", &"keen_eye"]:
		var critical: int = 0
		for i: int in 600:
			_with(boon, [&"pyra", &"kael"], Vector2i(0, 4), Vector2i(4, 4))
			state.rng = SigilRng.new(i * 7919 + 1)
			for event: GameEvent in _cast(&"basic", Vector2i(4, 4)):
				critical += int(event.type == &"DamageDealt" and event.data["critical"])
		counts.append(critical)
	assert_between(counts[0], 60, 120)
	assert_between(counts[1], 120, 180)


func test_shard_hunter() -> void:
	_with(&"shard_hunter", [&"kael", &"pyra"], Vector2i(0, 0), Vector2i(8, 8))
	state.units[0].hp = 100
	state.board.shards[Vector2i(1, 0)] = {"type": "haste", "greater": false}
	engine.apply(state, Command.move(0, [Vector2i(1, 0)]))
	assert_eq(state.units[0].hp, 130)


func test_ember_feet() -> void:
	_with(&"ember_feet", [&"kael", &"pyra"], Vector2i(0, 0), Vector2i(8, 8))
	state.board.fire[Vector2i(1, 0)] = {"owner": 1, "timer": 2}
	engine.apply(state, Command.move(0, [Vector2i(1, 0)]))
	assert_eq(state.units[0].hp, 290)


func test_last_breath_once_per_round() -> void:
	_with(&"last_breath", [&"kael", &"pyra"], Vector2i(0, 0), Vector2i(8, 8))
	state.ap = 0
	state.units[0].hp = 91
	assert_eq(engine.ap_next_turn(state.units[0]), 6)
	state.units[0].hp = 90
	assert_eq(engine.ap_next_turn(state.units[0]), 8)
	_end_turns(2)
	assert_eq(state.ap, 8)
	state.ap = 0
	_end_turns(2)
	assert_eq(state.ap, 6)


func test_lasting_embers() -> void:
	_with(&"lasting_embers", [&"pyra", &"kael"], Vector2i(0, 4), Vector2i(8, 8))
	_cast(&"fireball", Vector2i(4, 4))
	assert_eq(state.board.fire[Vector2i(4, 4)]["timer"], 3)


func test_shielding_dash_keeps_a_better_shield() -> void:
	_with(&"shielding_dash", [&"pyra", &"kael"], Vector2i(0, 4), Vector2i(8, 8))
	_cast(&"flame_dash", Vector2i(2, 4))
	assert_eq(state.units[0].shield, 20)
	_with(&"shielding_dash", [&"pyra", &"kael"], Vector2i(0, 4), Vector2i(8, 8))
	_cast(&"ember_shield", Vector2i(0, 4))
	_cast(&"flame_dash", Vector2i(2, 4))
	assert_eq(state.units[0].shield, 35)


func test_brutal_impact_only_against_obstacles() -> void:
	_with(&"brutal_impact", [&"kael", &"pyra"], Vector2i(7, 4), Vector2i(8, 4))
	_cast(&"shield_bash", Vector2i(8, 4))
	assert_eq(state.units[1].hp, 300 - 30 - 2 * (15 + 5))
	_with(&"brutal_impact", [&"kael", &"pyra"], Vector2i(3, 4), Vector2i(4, 4))
	_cast(&"shield_bash", Vector2i(4, 4))
	assert_eq(state.units[1].hp, 270)


func test_long_chain_only_changes_the_chain() -> void:
	_with(&"long_chain", [&"kael", &"pyra"], Vector2i(0, 4), Vector2i(5, 4))
	assert_eq(engine.legal_targets(state, 0, &"basic").size(), 0)
	_cast(&"chain_hook", Vector2i(5, 4))
	assert_eq(state.units[1].pos, Vector2i(1, 4))


func test_thick_ice_and_biting_cold() -> void:
	_with(&"thick_ice", [&"warden", &"pyra"], Vector2i(0, 4), Vector2i(4, 4))
	_cast(&"frozen_wall", Vector2i(2, 4), Vector2i(2, 5))
	assert_eq(state.board.walls[Vector2i(2, 5)]["hp"], 50)
	_with(&"biting_cold", [&"warden", &"pyra"], Vector2i(0, 4), Vector2i(4, 4))
	_cast(&"basic", Vector2i(4, 4))
	assert_eq(state.units[1].chill, 2)


func test_lasting_shadow_and_dense_smoke() -> void:
	_with(&"lasting_shadow", [&"shade", &"pyra"], Vector2i(0, 4), Vector2i(8, 8))
	_cast(&"shadow_step", Vector2i(2, 4))
	assert_eq(state.units[0].shadow_timer, 4)
	_with(&"dense_smoke", [&"shade", &"pyra"], Vector2i(0, 4), Vector2i(8, 8))
	_cast(&"smoke_bomb", Vector2i(0, 4))
	assert_eq(state.board.smoke[Vector2i(0, 4)]["reduction"], 30)


func test_every_bonus_has_a_text_and_a_picture() -> void:
	Strings.install()
	for id: StringName in Fixture.data().boons:
		for locale: String in ["en", "fr"]:
			TranslationServer.set_locale(locale)
			assert_ne(EventText.boon(id), "BOON_%s" % id)
			assert_ne(EventText.boon_detail(id), "BOON_DETAIL_%s" % id)
		assert_true(ResourceLoader.exists(BoonPanel.icon_path(id)), String(id))
