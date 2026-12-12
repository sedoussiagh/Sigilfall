class_name GreedyBot
extends RefCounted
## Looks for a good chain of commands for its own turn, without thinking about the enemy's answer.
## Used to measure the balance; the real opponent is docs/08.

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
const DISTANCE: Dictionary[StringName, int] = {&"pyra": 5, &"kael": 1, &"warden": 3, &"shade": 1}

var engine: GameEngine
var rng: SigilRng
var _plan: Array[Command] = []


func _init(game_engine: GameEngine, bot_seed: int) -> void:
	engine = game_engine
	rng = SigilRng.new(bot_seed)


func choose(state: MatchState) -> Command:
	var player: int = state.active_player
	if state.phase == MatchState.Phase.SPAWN_PICK:
		_plan.clear()
		var spawns: Array[Vector2i] = engine.legal_spawns(state, player)
		return Command.pick_spawn(player, spawns[rng.roll(spawns.size())])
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


static func _best_boon(offer: Array) -> StringName:
	for id: StringName in BOONS:
		if id in offer:
			return id
	return offer[0]


## The best chain found, ended by an end of turn.
func _search(state: MatchState) -> Array[Command]:
	var me: int = state.active_player
	var best: Dictionary = {"state": state, "plan": [] as Array[Command], "score": _score(state, me)}
	var edge: Array[Dictionary] = [best]
	for i: int in DEPTH:
		var found: Array[Dictionary] = []
		for node: Dictionary in edge:
			for cmd: Command in _options(node["state"], me, node["plan"]):
				var next: MatchState = node["state"].duplicate_state()
				engine.perform(next, cmd)
				var plan: Array[Command] = node["plan"].duplicate()
				plan.append(cmd)
				found.append({"state": next, "plan": plan, "score": _score(next, me) + rng.roll(3)})
		if found.is_empty():
			break
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
		if found[0]["score"] > best["score"]:
			best = found[0]
		edge = found.slice(0, WIDTH)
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
	if state.board.smoke.get(unit.pos, {}).get("owner", -1) == me:
		score += SMOKE
	if state.board.fire.has(enemy.pos):
		score += HP
	for trap: Dictionary in state.board.traps:
		if trap["owner"] == me and MapDef.distance(trap["pos"], enemy.pos) <= TRAP_NEAR:
			score += TRAP
	for strike: Dictionary in state.board.strikes:
		var hit: UnitState = enemy if strike["owner"] == me else unit
		if hit.pos in state.board.strike_tiles(strike["pos"], strike["radius"]):
			score += HP * strike["amount"] / 30 * (1 if hit == enemy else -3)
	return score + _place(state, me, unit.pos)


## How good it is to end the turn here.
func _place(state: MatchState, me: int, tile: Vector2i) -> int:
	var gap: int = MapDef.distance(tile, state.enemy_of(me).pos)
	var score: int = -4 * absi(gap - DISTANCE.get(state.units[me].class_id, 3))
	if state.board.fire.has(tile):
		score -= HP * Combat.fire_damage(engine.rules, state.units[me]) / 10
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
