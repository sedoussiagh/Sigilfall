class_name GreedyBot
extends RefCounted
## Looks for a good chain of commands for its own turn, without thinking about the enemy's answer.
## The Apprentice level of the computer (BotLevel), and a quick bot for the balance tools and the tests.

const WIDTH: int = 8
const DEPTH: int = 6
const MAX_MOVES: int = 14
## Tiles worth aiming at: at most this far from the enemy.
const AIM: int = 2
const KILL: int = 1000
## HP, shield and damage count per 10.
const HP: int = 10
const SHIELD: int = 6
const STACK: int = 25
const SAVED_AP: int = 3
const SLOW: int = 5
const CHILL: int = 5
const ROOT: int = 12
const SHADOW: int = 5
const SMOKE: int = 12
## A planted spear: worth having if the enemy is on its way back, a weakness otherwise.
const SPEAR_LINE: int = 12
const THIRST: int = 8
const SPEAR_AWAY: int = 8
## A hidden trap at most this far from the enemy.
const TRAP: int = 14
const TRAP_NEAR: int = 3
## A barrel next to where it stops is a gift for the enemy.
const BARREL: int = 6
## Landing tiles tried for a teleport.
const MAX_TELEPORTS: int = 6
## Bonuses it likes best first. The others follow in the order of the offer.
const BOONS: Array[StringName] = [
	&"biting_cold", &"brutal_impact", &"light_boots", &"lasting_shadow", &"lasting_embers", &"thick_ice", &"tough_skin",
	&"reserve", &"opening_guard", &"keen_eye", &"long_chain", &"dense_smoke", &"shielding_dash", &"shard_hunter"]
## Distance to the enemy each class likes.
const DISTANCE: Dictionary[StringName, int] = {&"pyra": 5, &"kael": 1, &"warden": 3, &"shade": 1, &"nyra": 2, &"morgrave": 1, &"aela": 4, &"ren": 1}

## An ultimate that kills with more damage than this to spare is wasted: with spare_ultimate, the bot keeps it.
const OVERKILL: int = 5

var engine: GameEngine
var rng: SigilRng
## The level (BotLevel): each score it compares is off by up to this percent, up or down...
var noise: int = 0
## ...and this percent of its turns, it plays its 2nd to 4th best plan instead of the best, unless the best kills.
var mistakes: int = 0
var spare_ultimate: bool = false
var _plan: Array[Command] = []


func _init(game_engine: GameEngine, bot_seed: int) -> void:
	engine = game_engine
	rng = SigilRng.new(bot_seed)


## After a lost round, tries another style of its hero. Off in the balance simulations, where a hero keeps its style.
var changes_style: bool = false


## A style other than the current one when the last round was lost (the loser plays second), else the same.
func _next_style(state: MatchState, player: int) -> StringName:
	if not changes_style or state.round_index <= 1 or state.first_player == player:
		return &""
	var others: Array[StringName] = engine.legal_styles(state, player).filter(
		func(key: StringName) -> bool: return key != state.units[player].hero)
	return others[rng.roll(others.size())] if not others.is_empty() else &""


func choose(state: MatchState) -> Command:
	var player: int = state.active_player
	if state.phase == MatchState.Phase.SPAWN_PICK:
		_plan.clear()
		var spawns: Array[Vector2i] = engine.legal_spawns(state, player)
		return Command.pick_spawn(player, spawns[rng.roll(spawns.size())], _next_style(state, player))
	if state.phase == MatchState.Phase.BOON_PICK:
		_plan.clear()
		return Command.pick_boon(player, _best_boon(state.offers[player]))
	# The damage drawn may have changed what is possible.
	if _plan.is_empty() or engine.validate(state, _plan[0]) != GameEngine.OK:
		var copy: MatchState = state.duplicate_state()
		copy.rng.luck = SigilRng.Luck.AVERAGE
		copy.board.forget_traps_against(player)
		_plan = _search(copy)
	return _plan.pop_front()


## The state after `cmd`, or null if this level won't play it: an ultimate that kills with too much to spare.
func _after(state: MatchState, cmd: Command, me: int) -> MatchState:
	var next: MatchState = state.duplicate_state()
	if not spare_ultimate or cmd.type != Command.ABILITY or engine.class_of(state.units[me]).ability(cmd.ability_id).kind != &"ultimate":
		engine.perform(next, cmd)
		return next
	var hp: int = state.enemy_of(me).hp
	var events: Array[GameEvent] = []
	engine.perform(next, cmd, events)
	var dealt: int = 0
	for event: GameEvent in events:
		if event.type == &"DamageDealt" and event.data["player"] != me:
			dealt += event.data["amount"] - event.data["absorbed"]
	return null if next.enemy_of(me).hp <= 0 and dealt - hp > OVERKILL else next


## `score` off by up to `noise` percent of what it gains or loses from `base`.
func _noisy(score: int, base: int) -> int:
	if noise == 0:
		return score
	return base + (score - base) * (100 + rng.between(-noise, noise)) / 100


## `best`, or with the chance of a mistake, one of the 2nd to 4th best of `others`. Never misses a kill.
func _maybe_wrong(best: Dictionary, others: Array[Dictionary]) -> Dictionary:
	if mistakes == 0 or best["score"] > KILL / 2 or not rng.chance(mistakes):
		return best
	var worse: Array[Dictionary] = []
	for node: Dictionary in others:
		if node["plan"] != best["plan"]:
			worse.append(node)
	if worse.is_empty():
		return best
	worse.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
	return worse[rng.roll(mini(3, worse.size()))]


static func _best_boon(offer: Array) -> StringName:
	for id: StringName in BOONS:
		if id in offer:
			return id
	return offer[0]


## The best chain found, ended by an end of turn.
func _search(state: MatchState) -> Array[Command]:
	var me: int = state.active_player
	var best: Dictionary = {"state": state, "plan": [] as Array[Command], "score": _score(state, me)}
	var base: int = best["score"]
	var edge: Array[Dictionary] = [best]
	var others: Array[Dictionary] = []
	for i: int in DEPTH:
		var found: Array[Dictionary] = []
		for node: Dictionary in edge:
			for cmd: Command in _options(node["state"], me, node["plan"]):
				var next: MatchState = _after(node["state"], cmd, me)
				if next == null:
					continue
				var plan: Array[Command] = node["plan"].duplicate()
				plan.append(cmd)
				found.append({"state": next, "plan": plan, "score": _noisy(_score(next, me), base) + rng.roll(3)})
		if found.is_empty():
			break
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
		if found[0]["score"] > best["score"]:
			best = found[0]
		if mistakes > 0:
			others.append_array(found.slice(0, 4))
		edge = found.slice(0, WIDTH)
	best = _maybe_wrong(best, others)
	var chain: Array[Command] = best["plan"]
	if best["state"].phase == MatchState.Phase.TURN and best["state"].round_index == state.round_index:
		chain.append(Command.end_turn(me))
	return chain


func _options(state: MatchState, me: int, plan: Array[Command]) -> Array[Command]:
	var options: Array[Command] = []
	if state.phase != MatchState.Phase.TURN or state.active_player != me:
		return options
	var enemy: Vector2i = state.enemy_of(me).pos
	for ability: AbilityDef in engine.class_of(state.units[me]).abilities:
		var targets: Array[Vector2i] = engine.legal_targets(state, me, ability.id)
		match ability.targeting_type():
			"tile":
				targets = targets.filter(func(tile: Vector2i) -> bool: return MapDef.distance(tile, enemy) <= AIM)
			"free_tile":
				_best_places_first(state, me, targets)
				targets = targets.slice(0, MAX_TELEPORTS)
			"tile_pair":
				for target: Vector2i in targets:
					if MapDef.distance(target, enemy) == 1:
						for second: Vector2i in Targeting.second_tiles(state, state.units[me], ability, target):
							options.append(Command.ability(me, ability.id, target, second))
				continue
		for target: Vector2i in targets:
			options.append(Command.ability(me, ability.id, target))
	if plan.is_empty() or plan.back().type != Command.MOVE:
		var moves: Dictionary[Vector2i, Array] = engine.legal_moves(state, me)
		var tiles: Array = moves.keys()
		_best_places_first(state, me, tiles)
		for tile: Vector2i in tiles.slice(0, MAX_MOVES):
			var path: Array[Vector2i] = []
			path.assign(moves[tile])
			options.append(Command.move(me, path))
	return options


func _best_places_first(state: MatchState, me: int, tiles: Array) -> void:
	var worth: Dictionary[Vector2i, int] = {}
	for tile: Vector2i in tiles:
		worth[tile] = _place(state, me, tile)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return worth[a] > worth[b])


func _score(state: MatchState, me: int) -> int:
	var unit: UnitState = state.units[me]
	var enemy: UnitState = state.enemy_of(me)
	if state.phase != MatchState.Phase.TURN:
		# The round has just ended: whoever scored plays first, or has won the match.
		var winner: int = state.winner if state.phase == MatchState.Phase.MATCH_END else state.first_player
		return KILL if winner == me else -KILL
	var score: int = (HP * (unit.hp - enemy.hp) + SHIELD * (unit.shield - enemy.shield)) / 10
	score += STACK * (unit.sigil_stacks - enemy.sigil_stacks) + SAVED_AP * mini(state.ap, engine.ap_saved_max(unit))
	score += SLOW * enemy.slow + (unit.next_basic_bonus + unit.power) / 5
	score += CHILL * (enemy.chill - unit.chill)
	if engine.move_next_turn(enemy) == 0:
		score += ROOT
	if unit.has_shadow():
		score += SHADOW
	if unit.is_spear_planted():
		var near_rod: bool = MapDef.distance(unit.spear, enemy.pos) <= 1 and engine.class_of(unit).abilities.any(
				func(ability: AbilityDef) -> bool: return ability.id == &"lightning_rod")
		score += SPEAR_LINE if near_rod or enemy.pos in Targeting.spear_path(unit) else -SPEAR_AWAY
	score += THIRST * (unit.thirst - enemy.thirst)
	if enemy.is_spear_planted() and unit.pos in Targeting.spear_path(enemy):
		score -= SPEAR_LINE
	if state.board.smoke.get(unit.pos, {}).get("owner", -1) == me:
		score += SMOKE
	if state.board.fire.has(enemy.pos):
		score += HP
	for trap: Dictionary in state.board.traps:
		if trap["owner"] == me and MapDef.distance(trap["pos"], enemy.pos) <= TRAP_NEAR:
			score += TRAP
	for strike: Dictionary in state.board.strikes:
		var hit: UnitState = enemy if strike["owner"] == me else unit
		if hit.pos in state.board.tiles_under(strike):
			score += HP * strike["amount"] / 30 * (1 if hit == enemy else -3)
	return score + _place(state, me, unit.pos)


## How good it is to end the turn here.
func _place(state: MatchState, me: int, tile: Vector2i) -> int:
	var gap: int = MapDef.distance(tile, state.enemy_of(me).pos)
	var score: int = -4 * absi(gap - DISTANCE.get(state.units[me].class_id, 3))
	if state.board.fire.has(tile):
		score -= HP * Combat.fire_damage_mean(engine.rules, state.units[me]) / 10
	if state.board.shards.has(tile):
		score += STACK
	for prop: Vector2i in state.board.props:
		if state.board.is_barrel(prop) and Vector2(prop).distance_to(tile) < 1.5:
			score -= BARREL
	for shard: Vector2i in state.board.shards:
		score -= MapDef.distance(tile, shard)
	if not state.board.beam.is_empty():
		score -= MapDef.distance(tile, state.board.beam["pos"])
	return score
