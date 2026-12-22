class_name GameEngine
extends RefCounted
## The rules. Command in, state changed, events out. See docs/07 section 4 and docs/15.

const OK: String = ""

var data: GameData
var rules: RulesDef
var shards: ShardSystem
var boons: BoonSystem


func _init(game_data: GameData) -> void:
	data = game_data
	rules = game_data.rules
	shards = ShardSystem.new(game_data)
	boons = BoonSystem.new(game_data)


## `class_ids`: a key of GameData.heroes for each player.
func new_match(map: MapDef, class_ids: Array[StringName], match_seed: int) -> MatchState:
	var state: MatchState = MatchState.new()
	state.match_seed = match_seed
	state.rng = SigilRng.new(match_seed)
	state.board = BoardState.create(map)
	for player: int in 2:
		state.units.append(UnitState.create(player, data.heroes[class_ids[player]]))
	state.first_player = state.rng.roll(2)
	state.active_player = 1 - state.first_player
	_place_units(state)
	return state


func class_of(unit: UnitState) -> ClassDef:
	return data.heroes[unit.hero]


## tile -> path, without the current tile.
func legal_moves(state: MatchState, player: int) -> Dictionary[Vector2i, Array]:
	if state.phase != MatchState.Phase.TURN or state.active_player != player:
		return {}
	var start: Vector2i = state.units[player].pos
	var moves: Dictionary[Vector2i, Array] = Pathfinding.reachable(state, start, state.move_left, state.enemy_of(player).pos, rules.tackle_cost)
	moves.erase(start)
	return moves


func legal_spawns(state: MatchState, player: int) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if can_pick_spawn(state, player):
		tiles.assign(state.board.map.spawns[player])
	return tiles


## Keys of the styles this player can choose with their spawn, the first style first. Empty when they can't choose now.
func legal_styles(state: MatchState, player: int) -> Array[StringName]:
	var keys: Array[StringName] = []
	if can_pick_spawn(state, player):
		for def: ClassDef in data.styles_of(state.units[player].class_id):
			keys.append(def.key)
	return keys


## Both players choose at the same time: each one once, in any order.
func can_pick_spawn(state: MatchState, player: int) -> bool:
	return state.phase == MatchState.Phase.SPAWN_PICK and state.picks[player] == UnitState.NO_POS


## Why this tile can't be aimed at with the ability now, for the player: OK if it can.
func why_not_target(state: MatchState, player: int, ability_id: StringName, tile: Vector2i) -> String:
	var reason: String = why_unusable(state, player, ability_id)
	if reason != OK:
		return reason
	var unit: UnitState = state.units[player]
	return Targeting.why_not(state, unit, class_of(unit).ability(ability_id), tile)


## Empty if the ability can't be used now.
func legal_targets(state: MatchState, player: int, ability_id: StringName) -> Array[Vector2i]:
	if why_unusable(state, player, ability_id) != OK:
		return []
	var unit: UnitState = state.units[player]
	return Targeting.legal_targets(state, unit, class_of(unit).ability(ability_id))


## OK, or the reason the ability can't be used now, whatever the target.
func why_unusable(state: MatchState, player: int, ability_id: StringName) -> String:
	if state.phase != MatchState.Phase.TURN:
		return "wrong_phase"
	if state.active_player != player:
		return "not_your_turn"
	var unit: UnitState = state.units[player]
	var ability: AbilityDef = class_of(unit).ability(ability_id)
	if ability == null:
		return "unknown_ability"
	if unit.cooldowns[ability_id] > 0:
		return "on_cooldown"
	if ability.per_turn > 0 and unit.uses[ability_id] >= ability.per_turn:
		return "used_up"
	if ability.cost > state.ap:
		return "not_enough_ap"
	if ability.life > 0 and unit.hp <= ability.life:
		return "not_enough_hp"
	if ability.needs_spear and unit.is_spear_planted():
		return "no_spear"
	if ability.not_after != &"" and unit.uses[ability.not_after] > 0:
		return "just_thrown"
	if unit.root > 0 and ["dash_to_target", "slide", "jump"].any(ability.has_op):
		return "rooted"
	return OK


## OK, or the reason the command is refused. Never changes the state.
func validate(state: MatchState, cmd: Command) -> String:
	if cmd.player != state.active_player and not (cmd.type == Command.PICK_SPAWN and can_pick_spawn(state, cmd.player)):
		return "not_your_turn"
	var expected: MatchState.Phase = MatchState.Phase.TURN
	if cmd.type == Command.PICK_SPAWN:
		expected = MatchState.Phase.SPAWN_PICK
	elif cmd.type == Command.PICK_BOON:
		expected = MatchState.Phase.BOON_PICK
	if state.phase != expected:
		return "wrong_phase"
	match cmd.type:
		Command.PICK_SPAWN:
			if cmd.style != &"" and not cmd.style in legal_styles(state, cmd.player):
				return "bad_style"
			return OK if cmd.target in legal_spawns(state, cmd.player) else "bad_target"
		Command.PICK_BOON:
			return OK if cmd.boon_id in state.offers[cmd.player] else "bad_boon"
		Command.MOVE:
			return _validate_path(state, cmd)
		Command.ABILITY:
			var reason: String = why_unusable(state, cmd.player, cmd.ability_id)
			if reason != OK:
				return reason
			if not cmd.target in legal_targets(state, cmd.player, cmd.ability_id):
				return "bad_target"
			return _validate_second(state, cmd)
		Command.END_TURN:
			return OK
	return "unknown_command"


## Changes the state and returns what happened. An illegal command changes nothing and returns no event.
func apply(state: MatchState, cmd: Command) -> Array[GameEvent]:
	var events: Array[GameEvent] = []
	if validate(state, cmd) == OK:
		perform(state, cmd, events)
	return events


## Without checking the command. For bots, which try thousands of commands that this engine has just listed as legal.
func perform(state: MatchState, cmd: Command, events: Array[GameEvent] = []) -> void:
	match cmd.type:
		Command.PICK_SPAWN: _pick_spawn(state, cmd, events)
		Command.PICK_BOON: _pick_boon(state, cmd, events)
		Command.MOVE: _move(state, cmd, events)
		Command.ABILITY: _use_ability(state, cmd, events)
		Command.END_TURN: _end_turn(state, events)


## What `cmd` would do with this luck, without doing it. Never shows the real draws,
## nor the traps of the enemy.
func preview(state: MatchState, cmd: Command, luck: SigilRng.Luck = SigilRng.Luck.AVERAGE) -> Array[GameEvent]:
	var copy: MatchState = state.duplicate_state()
	copy.rng.luck = luck
	copy.board.forget_traps_against(cmd.player)
	return apply(copy, cmd)


## Only a Frozen Wall has a second tile.
func _validate_second(state: MatchState, cmd: Command) -> String:
	var unit: UnitState = state.units[cmd.player]
	var ability: AbilityDef = class_of(unit).ability(cmd.ability_id)
	if ability.targeting_type() != "tile_pair":
		return OK if cmd.second == UnitState.NO_POS else "bad_target"
	return OK if cmd.second in Targeting.second_tiles(state, unit, ability, cmd.target) else "bad_target"


func _validate_path(state: MatchState, cmd: Command) -> String:
	if cmd.path.is_empty() or cmd.path.size() > state.move_left:
		return "bad_path_length"
	var previous: Vector2i = state.active_unit().pos
	var left: Array[Vector2i] = []
	var points: int = 0
	for tile: Vector2i in cmd.path:
		points += step_cost(state, cmd.player, previous)
		if points > state.move_left:
			return "bad_path_length"
		if MapDef.distance(previous, tile) != 1 or not state.board.is_walkable(tile) \
				or tile == state.enemy_of(cmd.player).pos or (tile in left and state.board.is_slab(tile)):
			return "bad_path"
		left.append(previous)
		previous = tile
	return OK


## Docs/15 section 13: both heroes stand on their middle spawn tile until both players have picked.
func _place_units(state: MatchState) -> void:
	for unit: UnitState in state.units:
		var tiles: Array = state.board.map.spawns[unit.player]
		# Small test maps have no spawn.
		if not tiles.is_empty():
			unit.pos = tiles[tiles.size() / 2]


func _pick_spawn(state: MatchState, cmd: Command, events: Array[GameEvent]) -> void:
	state.picks[cmd.player] = cmd.target
	state.style_picks[cmd.player] = cmd.style
	state.active_player = 1 - cmd.player
	if can_pick_spawn(state, state.active_player):
		return
	# Whoever chose first, the result is the same: in a match between two windows, both orders happen.
	for unit: UnitState in state.units:
		var style: StringName = state.style_picks[unit.player]
		if style != &"" and style != unit.hero:
			unit.set_style(data.heroes[style])
		state.style_picks[unit.player] = &""
		events.append(GameEvent.new(&"StyleShown", {"player": unit.player, "hero": unit.hero, "style": class_of(unit).style}))
	for unit: UnitState in state.units:
		unit.pos = state.picks[unit.player]
		state.picks[unit.player] = UnitState.NO_POS
		events.append(GameEvent.new(&"UnitSpawned", {"player": unit.player, "tile": unit.pos}))
	state.active_player = state.first_player
	state.phase = MatchState.Phase.TURN
	_start_turn(state, events)


func _move(state: MatchState, cmd: Command, events: Array[GameEvent]) -> void:
	var unit: UnitState = state.active_unit()
	var from: Vector2i = unit.pos
	var walked: Array[Vector2i] = []
	for tile: Vector2i in cmd.path:
		var left: Vector2i = unit.pos
		unit.pos = tile
		state.move_left -= step_cost(state, cmd.player, left)
		walked.append(tile)
		if tile != cmd.path.back() and not state.board.is_special(tile) and not state.board.is_slab(left) and tile != unit.spear:
			continue
		events.append(GameEvent.new(&"UnitMoved", {"player": cmd.player, "from": from, "path": walked, "dash": false}))
		from = tile
		walked = []
		Scenery.leave(state, left, events)
		var traps: int = state.board.traps.size()
		shards.enter(state, unit, events)
		if unit.hp <= 0:
			_end_round(state, events)
			return
		# The walk stops on a trap.
		if state.board.traps.size() < traps:
			return


func _use_ability(state: MatchState, cmd: Command, events: Array[GameEvent]) -> void:
	var unit: UnitState = state.active_unit()
	var ability: AbilityDef = class_of(unit).ability(cmd.ability_id)
	state.ap -= ability.cost
	unit.uses[ability.id] += 1
	unit.cooldowns[ability.id] = ability.cooldown
	events.append(GameEvent.new(&"AbilityCast", {
		"player": cmd.player, "ability": ability.id, "target": cmd.target, "from": unit.pos, "ap": state.ap}))
	if ability.life > 0:
		unit.hp -= ability.life
		events.append(GameEvent.new(&"LifePaid", {"player": cmd.player, "amount": ability.life, "hp": unit.hp}))
	AbilityResolver.new(state, shards, unit, ability, cmd, events).run()
	if state.has_dead_unit():
		_end_round(state, events)


## Docs/15 section 1, "Start of turn".
func _start_turn(state: MatchState, events: Array[GameEvent]) -> void:
	var unit: UnitState = state.active_unit()
	events.append(GameEvent.new(&"TurnStarted", {"player": unit.player, "round_turn": state.round_turn}))
	if unit.player != state.first_player:
		shards.step(state, events)
	# A shard under the unit, landed on it or left there by a push of the enemy: taken at once. Docs/15 section 10.
	shards.collect(state, unit, events)
	if state.round_turn >= rules.sigil_burn_from_round_turn:
		_burn(state, unit, events)
		if unit.hp <= 0:
			_end_round(state, events)
			return
	_land_strikes(state, unit, events)
	if state.has_dead_unit():
		_end_round(state, events)
		return
	for id: StringName in unit.cooldowns:
		unit.cooldowns[id] = maxi(0, unit.cooldowns[id] - 1)
		unit.uses[id] = 0
	if unit.shield_expires_in > 0:
		unit.shield_expires_in -= 1
		if unit.shield_expires_in == 0:
			unit.clear_shield()
			events.append(GameEvent.new(&"ShieldExpired", {"player": unit.player}))
	if unit.shadow_timer > 0:
		unit.shadow_timer -= 1
		if unit.shadow_timer == 0:
			unit.clear_shadow()
			events.append(GameEvent.new(&"ShadowFaded", {"player": unit.player}))
	for tile: Vector2i in state.board.tick(unit.player):
		events.append(GameEvent.new(&"TileEffectExpired", {"tile": tile}))
	if unit.chill >= rules.chill_to_root:
		unit.chill = 0
		unit.root = maxi(unit.root, 1)
		events.append(GameEvent.new(&"UnitFrozen", {"player": unit.player}))
	state.move_left = move_next_turn(unit)
	unit.haste = 0
	# Kept from the last turn, or the bonus of the loser at the start of a round: shown to both players.
	var saved: int = unit.saved_ap
	state.ap = ap_next_turn(unit)
	if last_breath(unit) > 0:
		unit.last_breath_used = true
		events.append(GameEvent.new(&"LastBreath", {"player": unit.player, "amount": unit.boost(&"last_breath_ap")}))
	unit.saved_ap = 0
	unit.energy = 0
	events.append(GameEvent.new(&"TurnReady", {"player": unit.player, "ap": state.ap, "move": state.move_left, "saved": saved}))


## Action points this unit will start its next turn with, if nothing changes.
func ap_next_turn(unit: UnitState) -> int:
	return rules.ap_per_turn + unit.saved_ap + unit.energy + last_breath(unit)


## Points the Last Breath bonus would give now: once per round, when the unit is badly hurt.
func last_breath(unit: UnitState) -> int:
	var ready: bool = not unit.last_breath_used and unit.hp * 100 <= unit.max_hp * unit.boost(&"last_breath_pct")
	return unit.boost(&"last_breath_ap") if ready else 0


## Points this unit can keep for its next turn.
func ap_saved_max(unit: UnitState) -> int:
	return rules.ap_saved_max + unit.boost(&"ap_saved")


## Steps this unit will start its next turn with, if nothing changes.
func move_next_turn(unit: UnitState) -> int:
	if unit.root > 0 or unit.chill >= rules.chill_to_root:
		return 0
	return maxi(0, unit.move + unit.haste - unit.slow)


## The comets and the swords of this unit land. The enemy is hit first. A sword spares its owner.
## A comet can leave fire on its tiles; a sword that misses can still give Thirst. Docs/15 section 9.
func _land_strikes(state: MatchState, unit: UnitState, events: Array[GameEvent]) -> void:
	for strike: Dictionary in state.board.strikes.duplicate():
		if strike["owner"] != unit.player:
			continue
		state.board.strikes.erase(strike)
		var is_sword: bool = strike.has("way")
		events.append(GameEvent.new(&"StrikeLanded", {
			"player": unit.player, "tile": strike["pos"], "radius": strike["radius"], "sword": is_sword}))
		var tiles: Array[Vector2i] = state.board.tiles_under(strike)
		var enemy: UnitState = state.enemy_of(unit.player)
		var hit: bool = false
		for target: UnitState in [enemy] if is_sword else [enemy, unit]:
			if target.pos in tiles and not state.has_dead_unit():
				hit = hit or target == enemy
				Combat.deal(state, unit, target, strike["amount"], &"sentence" if is_sword else &"strike", events, false)
				if is_sword:
					unit.has_fed = true
					Combat.feed(rules, unit, 1, events)
		if is_sword and not hit and strike.get("miss_thirst", 0) > 0 and not state.has_dead_unit():
			unit.has_fed = true
			Combat.feed(rules, unit, strike["miss_thirst"], events)
		for tile: Vector2i in tiles:
			if state.board.is_solid(tile) and not state.has_dead_unit():
				Scenery.strike(state, rules, unit.player, tile, strike["amount"], strike["pos"], events)
		if strike.get("ignite", false) and not state.has_dead_unit():
			Combat.ignite(state, rules, unit.player, tiles, events)


func _burn(state: MatchState, unit: UnitState, events: Array[GameEvent]) -> void:
	var amount: int = burn_amount(state.round_turn)
	unit.hp = maxi(0, unit.hp - amount)
	events.append(GameEvent.new(&"SigilBurned", {"player": unit.player, "amount": amount, "hp": unit.hp}))
	if unit.hp <= 0:
		events.append(GameEvent.new(&"UnitEliminated", {"player": unit.player}))


## HP lost at the start of a turn in this round-turn.
func burn_amount(round_turn: int) -> int:
	return rules.sigil_burn_step * maxi(0, round_turn - rules.sigil_burn_from_round_turn + 1)


## Docs/15 section 1, "End of turn".
func _end_turn(state: MatchState, events: Array[GameEvent]) -> void:
	var unit: UnitState = state.active_unit()
	# A shard that landed on this unit, and the fire it stays in.
	shards.enter(state, unit, events)
	if unit.hp <= 0:
		_end_round(state, events)
		return
	if not unit.has_fed:
		Combat.set_thirst(unit, maxi(0, unit.thirst - 1), events)
	unit.has_fed = false
	unit.slow = 0
	unit.root = 0
	unit.saved_ap = mini(state.ap, ap_saved_max(unit))
	events.append(GameEvent.new(&"TurnEnded", {"player": unit.player}))
	if unit.player != state.first_player:
		state.round_turn += 1
	state.active_player = 1 - unit.player
	_start_turn(state, events)


## Docs/15 sections 13 and 14.
func _end_round(state: MatchState, events: Array[GameEvent]) -> void:
	var loser: int = 0 if state.units[0].hp <= 0 else 1
	var round_winner: int = 1 - loser
	state.score[round_winner] += 1
	events.append(GameEvent.new(&"RoundEnded", {"winner": round_winner, "score": state.score.duplicate()}))
	if state.score[round_winner] >= rules.eliminations_to_win:
		state.phase = MatchState.Phase.MATCH_END
		state.winner = round_winner
		events.append(GameEvent.new(&"MatchEnded", {"winner": round_winner}))
		return
	state.first_player = round_winner
	state.active_player = loser
	state.phase = MatchState.Phase.BOON_PICK
	for player: int in [loser, round_winner]:
		state.offers[player] = boons.draw(state, player)


## The loser chooses first, then the winner, who has seen the choice. Then the next round starts.
func _pick_boon(state: MatchState, cmd: Command, events: Array[GameEvent]) -> void:
	state.boons[cmd.player].append(cmd.boon_id)
	events.append(GameEvent.new(&"BoonPicked", {"player": cmd.player, "boon": cmd.boon_id}))
	if cmd.player == state.first_player:
		_start_round(state, events)
	else:
		state.active_player = state.first_player


func _start_round(state: MatchState, events: Array[GameEvent]) -> void:
	for player: int in 2:
		state.units[player] = UnitState.create(player, class_of(state.units[player]), boons.total(state, player))
	state.board = BoardState.create(state.board.map)
	_place_units(state)
	state.offers = [[], []]
	var loser: int = 1 - state.first_player
	state.units[loser].saved_ap = rules.loser_bonus_ap
	state.active_player = loser
	state.round_index += 1
	state.round_turn = 1
	state.move_left = 0
	state.ap = 0
	state.phase = MatchState.Phase.SPAWN_PICK
	events.append(GameEvent.new(&"RoundStarted", {"round": state.round_index}))
	for unit: UnitState in state.units:
		if unit.boost(&"start_shield") > 0:
			Combat.give_shield(rules, unit, unit.boost(&"start_shield"), {}, events)
			# The first player's own first turn doesn't count: both are covered for as many enemy turns.
			unit.shield_expires_in += int(unit.player == state.first_player)


## Tiles this player can walk to: now during their turn, else on their next one. For display.
## Move points of one step on foot from this tile: more next to the enemy (tackle, docs/15 section 2).
func step_cost(state: MatchState, player: int, from: Vector2i) -> int:
	return Pathfinding.step_cost(from, state.enemy_of(player).pos, rules.tackle_cost)


func move_range(state: MatchState, player: int) -> Array[Vector2i]:
	var unit: UnitState = state.units[player]
	var steps: int = state.move_left if state.active_player == player else move_next_turn(unit)
	var tiles: Array[Vector2i] = Pathfinding.reachable(state, unit.pos, steps, state.enemy_of(player).pos, rules.tackle_cost).keys()
	tiles.erase(unit.pos)
	return tiles


## Tiles where this player could deal damage on their next turn, walking first. For display.
func threat_tiles(state: MatchState, player: int) -> Array[Vector2i]:
	var clone: MatchState = state.duplicate_state()
	var unit: UnitState = clone.units[player]
	var attacks: Array[AbilityDef] = class_of(unit).abilities.filter(
		func(ability: AbilityDef) -> bool: return _is_attack_ready_next_turn(unit, ability))
	var found: Dictionary[Vector2i, bool] = {}
	for start: Vector2i in Pathfinding.reachable(state, unit.pos, move_next_turn(unit), state.enemy_of(player).pos, rules.tackle_cost):
		unit.pos = start
		for ability: AbilityDef in attacks:
			for tile: Vector2i in Targeting.tiles_in_range(clone, unit, ability):
				found[tile] = true
				for near: Vector2i in _blast(clone, ability, tile):
					found[near] = true
	return found.keys()


## What a spell that hits around its target hits there.
func _blast(state: MatchState, ability: AbilityDef, at: Vector2i) -> Array[Vector2i]:
	for effect: Dictionary in ability.effects:
		if effect["op"] == "damage_around":
			return state.board.strike_tiles(at, effect["radius"])
	return []


func _is_attack_ready_next_turn(unit: UnitState, ability: AbilityDef) -> bool:
	return unit.cooldowns[ability.id] <= 1 and ability.cost <= ap_next_turn(unit) \
		and ["damage", "damage_line", "shatter_wall", "damage_around", "recall_spear"].any(ability.has_op)
