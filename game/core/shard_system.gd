class_name ShardSystem
extends RefCounted
## Beams, landings and pickups. Docs/15 section 10.

var data: GameData


func _init(game_data: GameData) -> void:
	data = game_data


## At the start of the second player's turn.
func step(state: MatchState, events: Array[GameEvent]) -> void:
	var board: BoardState = state.board
	if not board.beam.is_empty():
		var greater: bool = state.round_turn >= data.rules.greater_shard_from_round_turn
		var tile: Vector2i = board.beam["pos"]
		board.shards[tile] = {"type": String(board.beam["type"]), "greater": greater}
		events.append(GameEvent.new(&"ShardSpawned", {"tile": tile, "type": board.beam["type"], "greater": greater}))
		board.beam = {}
	if is_beam_turn(state.round_turn):
		_create_beam(state, events)


func is_beam_turn(round_turn: int) -> bool:
	var since_first: int = round_turn - (data.rules.first_shard_round_turn - 1)
	return since_first >= 0 and since_first % data.rules.shard_interval_round_turns == 0


## A unit has just entered its tile, or ends its turn there: it takes back its spear, then the shard, then the fire burns it,
## then the trap of the enemy springs.
func enter(state: MatchState, unit: UnitState, events: Array[GameEvent]) -> void:
	if unit.spear == unit.pos:
		unit.spear = UnitState.NO_POS
		events.append(GameEvent.new(&"SpearBack", {"player": unit.player, "from": unit.pos, "flies": false}))
	collect(state, unit, events)
	Combat.burn(state, data.rules, unit, events)
	Combat.spring(state, unit, events)


func collect(state: MatchState, unit: UnitState, events: Array[GameEvent]) -> void:
	collect_at(state, unit, unit.pos, events)


## Also a tile crossed by a dash: docs/15 section 9.
func collect_at(state: MatchState, unit: UnitState, tile: Vector2i, events: Array[GameEvent]) -> void:
	if not state.board.shards.has(tile):
		return
	var shard: Dictionary = state.board.shards[tile]
	state.board.shards.erase(tile)
	events.append(GameEvent.new(&"ShardCollected", {
		"player": unit.player, "tile": tile, "type": StringName(shard["type"]), "greater": shard["greater"]}))
	var def: ShardDef = data.shard(StringName(shard["type"]))
	var amount: int = def.amount(shard["greater"])
	match def.effect["op"]:
		"apply_status": Combat.apply_status(unit, def.effect["status"], amount, events)
		"shield": Combat.give_shield(data.rules, unit, amount, {}, events)
		"heal": Combat.heal(unit, amount, events)
		_: push_error("Unknown shard op \"%s\"" % def.effect["op"])
	if unit.boost(&"shard_heal") > 0 and unit.hp < unit.max_hp:
		Combat.heal(unit, unit.boost(&"shard_heal"), events)
	if unit.sigil_stacks < data.rules.max_sigil_stacks:
		unit.sigil_stacks += 1
		events.append(GameEvent.new(&"SigilStackGained", {"player": unit.player, "stacks": unit.sigil_stacks}))


func _create_beam(state: MatchState, events: Array[GameEvent]) -> void:
	var board: BoardState = state.board
	if board.shards.size() >= data.rules.max_shards_on_board:
		return
	var tiles: Array[Vector2i] = landing_tiles(state)
	if tiles.is_empty():
		return
	var tile: Vector2i = tiles[state.rng.roll(tiles.size())]
	var type: StringName = _draw_type(state)
	board.beam = {"pos": tile, "type": type}
	events.append(GameEvent.new(&"ShardBeam", {"tile": tile, "type": type}))


## Where the next beam may appear, by y, then x.
func landing_tiles(state: MatchState) -> Array[Vector2i]:
	return state.board.map.all_tiles().filter(func(tile: Vector2i) -> bool:
		return state.board.is_walkable(tile) and not state.board.is_slab(tile) and not state.board.shards.has(tile) and state.units.all(
			func(unit: UnitState) -> bool: return MapDef.distance(unit.pos, tile) >= data.rules.shard_distance_to_units))


func _draw_type(state: MatchState) -> StringName:
	if not state.board.first_type_given:
		state.board.first_type_given = true
		return data.first_shard_type
	var total: int = 0
	for def: ShardDef in data.shards:
		total += def.weight
	var left: int = state.rng.roll(total)
	for def: ShardDef in data.shards:
		if left < def.weight:
			return def.id
		left -= def.weight
	return data.first_shard_type
