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


func collect(state: MatchState, unit: UnitState, events: Array[GameEvent]) -> void:
	if not state.board.shards.has(unit.pos):
		return
	var shard: Dictionary = state.board.shards[unit.pos]
	state.board.shards.erase(unit.pos)
	events.append(GameEvent.new(&"ShardCollected", {
		"player": unit.player, "tile": unit.pos, "type": StringName(shard["type"]), "greater": shard["greater"]}))
	var def: ShardDef = data.shard(StringName(shard["type"]))
	var amount: int = def.amount(shard["greater"])
	match def.effect["op"]:
		"apply_status": Combat.apply_status(unit, def.effect["status"], amount, events)
		"ult_charge": Combat.gain_charge(data.rules, unit, amount, events)
		"shield": Combat.give_shield(data.rules, unit, amount, 0, events)
		"heal": Combat.heal(unit, amount, events)
		_: push_error("Unknown shard op \"%s\"" % def.effect["op"])
	if unit.sigil_stacks < data.rules.max_sigil_stacks:
		unit.sigil_stacks += 1
		events.append(GameEvent.new(&"SigilStackGained", {"player": unit.player, "stacks": unit.sigil_stacks}))


func _create_beam(state: MatchState, events: Array[GameEvent]) -> void:
	var board: BoardState = state.board
	board.beam_count += 1
	if board.shards.size() >= data.rules.max_shards_on_board:
		return
	var tile: Vector2i = board.map.center
	if board.beam_count % 2 == 0 or not _is_empty(board, tile):
		var spots: Array[Vector2i] = board.map.shard_spots.filter(
			func(spot: Vector2i) -> bool: return _is_empty(board, spot))
		if spots.is_empty():
			return
		tile = spots[state.rng.roll(spots.size())]
	var type: StringName = _draw_type(state)
	board.beam = {"pos": tile, "type": type}
	events.append(GameEvent.new(&"ShardBeam", {"tile": tile, "type": type}))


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


static func _is_empty(board: BoardState, tile: Vector2i) -> bool:
	return not board.shards.has(tile) and not board.walls.has(tile)
