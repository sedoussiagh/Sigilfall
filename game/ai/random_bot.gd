class_name RandomBot
extends RefCounted
## Plays legal commands at random. Used to fuzz the engine, not as an opponent.

const END_TURN_ONE_IN: int = 6

var engine: GameEngine
var rng: SigilRng


func _init(game_engine: GameEngine, bot_seed: int) -> void:
	engine = game_engine
	rng = SigilRng.new(bot_seed)


func choose(state: MatchState) -> Command:
	var player: int = state.active_player
	if state.phase == MatchState.Phase.SPAWN_PICK:
		return Command.pick_spawn(player, _pick(engine.legal_spawns(state, player)))
	if state.phase == MatchState.Phase.BOON_PICK:
		var offer: Array = state.offers[player]
		return Command.pick_boon(player, offer[rng.roll(offer.size())])
	var options: Array[Command] = []
	for ability: AbilityDef in engine.class_of(state.active_unit()).abilities:
		for target: Vector2i in engine.legal_targets(state, player, ability.id):
			var second: Vector2i = UnitState.NO_POS
			if ability.targeting_type() == "tile_pair":
				second = _pick(Targeting.second_tiles(state, state.active_unit(), ability, target))
			options.append(Command.ability(player, ability.id, target, second))
	var moves: Dictionary[Vector2i, Array] = engine.legal_moves(state, player)
	if not moves.is_empty():
		var path: Array[Vector2i] = []
		path.assign(moves[_pick(moves.keys())])
		options.append(Command.move(player, path))
	if options.is_empty() or rng.roll(END_TURN_ONE_IN) == 0:
		return Command.end_turn(player)
	return options[rng.roll(options.size())]


func _pick(tiles: Array) -> Vector2i:
	return tiles[rng.roll(tiles.size())]
