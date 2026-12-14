extends GutTest
## Damage drawn between two numbers, and critical hits. Docs/15 section 5.

const FAR: Vector2i = Vector2i(5, 4)

var engine: GameEngine
var state: MatchState


func before_each() -> void:
	engine = Fixture.engine()
	_restart(1)


func _restart(match_seed: int) -> void:
	state = Fixture.duel([&"pyra", &"kael"], Vector2i(2, 4), FAR)
	state.rng = SigilRng.new(match_seed)


func _hit(ability: StringName) -> GameEvent:
	for event: GameEvent in engine.apply(state, Command.ability(0, ability, FAR)):
		if event.type == &"DamageDealt":
			return event
	return null


func test_damage_stays_in_its_range_and_reaches_both_ends() -> void:
	var seen: Dictionary[int, bool] = {}
	var critical: int = 0
	for match_seed: int in range(1, 2001):
		_restart(match_seed * 7919)
		var event: GameEvent = _hit(&"basic")
		if event.data["critical"]:
			critical += 1
			assert_between(event.data["amount"], 30, 39)
		else:
			seen[event.data["amount"]] = true
	var amounts: Array = seen.keys()
	amounts.sort()
	assert_eq(amounts, range(20, 27))
	assert_between(critical, 240, 360, "about 15 percent of 2000")


func test_fixed_bonuses_are_not_multiplied() -> void:
	state.rng.luck = SigilRng.Luck.CRITICAL
	state.units[0].sigil_stacks = 2
	state.board.fire[FAR] = {"owner": 0, "timer": 2}
	assert_eq(_hit(&"basic").data["amount"], 39 + 20 + 20, "the fire bonus is drawn high too, never doubled")


func test_shield_spells_draw_their_shield_never_critical() -> void:
	var before: int = state.rng.state
	engine.apply(state, Command.ability(0, &"ember_shield", Vector2i(2, 4)))
	assert_ne(state.rng.state, before)
	assert_between(state.units[0].shield, 25, 45)
	state.units[0].clear_shield()
	state.units[0].cooldowns[&"ember_shield"] = 0
	state.ap = 6
	state.rng.luck = SigilRng.Luck.CRITICAL
	engine.apply(state, Command.ability(0, &"ember_shield", Vector2i(2, 4)))
	assert_eq(state.units[0].shield, 45, "the highest, not doubled")


func test_the_comet_is_drawn_when_cast() -> void:
	engine.apply(state, Command.ability(0, &"comet", FAR))
	var amount: int = state.board.strikes[0]["amount"]
	assert_between(amount, 52, 102)
	engine.apply(state, Command.end_turn(0))
	engine.apply(state, Command.end_turn(1))
	assert_eq(state.units[1].hp, 300 - amount)


func test_a_preview_does_not_reveal_the_draw() -> void:
	var before: int = state.state_hash()
	var cmd: Command = Command.ability(0, &"basic", FAR)
	var shown: Array[int] = []
	for luck: SigilRng.Luck in [SigilRng.Luck.LOW, SigilRng.Luck.AVERAGE, SigilRng.Luck.HIGH, SigilRng.Luck.CRITICAL]:
		for event: GameEvent in engine.preview(state, cmd, luck):
			if event.type == &"DamageDealt":
				shown.append(event.data["amount"])
	assert_eq(shown, [20, 23, 26, 39] as Array[int])
	assert_eq(state.state_hash(), before)


func test_the_bot_does_not_know_the_draw() -> void:
	var plans: Dictionary[String, bool] = {}
	for match_seed: int in range(1, 6):
		_restart(match_seed)
		plans[str(GreedyBot.new(engine, 3).choose(state).to_dict())] = true
		assert_eq(state.rng.luck, SigilRng.Luck.REAL)
	assert_eq(plans.size(), 1, "same choice whatever comes next")


func test_wrong_ranges_are_rejected() -> void:
	for amount: Variant in [30, [34, 26], [1], null]:
		var errors: Array[String] = []
		AbilityDef.from_dict({"id": "x", "kind": "spell", "cost": 2, "targeting": {"type": "self"},
			"effects": [{"op": "damage", "amount": amount}]}, "test", errors)
		assert_eq(errors.size(), 1, str(amount))
