extends SceneTree
## Bot against bot, without a window. Run with tools/balance/run.sh.
## Arguments: matches per pair of classes, first seed, then two classes to play only that pair, then a map (graybox_01 if none).
## With "all" instead of the classes, every pair is played.

const MAX_COMMANDS: int = 2000

var _map: StringName = &"graybox_01"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var matches: int = int(args[0]) if args.size() > 0 else 10
	var first_seed: int = int(args[1]) if args.size() > 1 else 1
	var engine: GameEngine = GameEngine.new(GameData.load_all())
	if args.size() > 4:
		_map = StringName(args[4])
	if args.size() > 3 and args[2] != "all":
		_play_pair(engine, StringName(args[2]), StringName(args[3]), matches, first_seed)
		quit()
		return
	var ids: Array[StringName] = []
	for id: StringName in engine.data.classes:
		if AbilityResolver.supports(engine.data.classes[id]):
			ids.append(id)
	for a: int in ids.size():
		for b: int in range(a, ids.size()):
			_play_pair(engine, ids[a], ids[b], matches, first_seed)
	quit()


func _play_pair(engine: GameEngine, a: StringName, b: StringName, matches: int, first_seed: int) -> void:
	var wins: Array[int] = [0, 0]
	var rounds: Array[int] = [0, 0]
	var first_wins: int = 0
	var lengths: Array[int] = []
	var casts: Dictionary[String, int] = {}
	var damage: Dictionary[String, int] = {}
	var biggest: int = 0
	for i: int in matches:
		# Each class plays half of its matches on each side.
		var side: int = i % 2
		var classes: Array[StringName] = [a, b]
		if side == 1:
			classes.reverse()
		var state: MatchState = engine.new_match(engine.data.maps[_map], classes, first_seed + i)
		var bot: GreedyBot = GreedyBot.new(engine, first_seed + i + 5000)
		var commands: int = 0
		var turn_damage: int = 0
		while state.phase != MatchState.Phase.MATCH_END and commands < MAX_COMMANDS:
			var first: int = state.first_player
			var turn: int = state.round_turn
			var ids: Array[StringName] = [state.units[0].class_id, state.units[1].class_id]
			for event: GameEvent in engine.apply(state, bot.choose(state)):
				match event.type:
					&"TurnStarted":
						turn_damage = 0
					&"AbilityCast":
						_add(casts, "%s.%s" % [ids[event.data["player"]], event.data["ability"]], 1)
					&"DamageDealt":
						_add(damage, "%s by %s" % [ids[event.data["player"]], event.data["source"]], event.data["amount"])
						if event.data["player"] != state.active_player:
							turn_damage += event.data["amount"]
							biggest = maxi(biggest, turn_damage)
					&"RoundEnded":
						var winner: int = event.data["winner"]
						rounds[winner if side == 0 else 1 - winner] += 1
						lengths.append(turn)
						first_wins += int(winner == first)
			commands += 1
		if state.winner >= 0:
			wins[state.winner if side == 0 else 1 - state.winner] += 1
	lengths.sort()
	print("%s vs %s: matches %s, rounds %s, first player wins %d%% of rounds" % [
		a, b, wins, rounds, first_wins * 100 / maxi(1, lengths.size())])
	print("  turns per round: median %d, shortest %d, longest %d; biggest turn %d damage" % [
		lengths[lengths.size() / 2], lengths[0], lengths.back(), biggest])
	print("  casts: %s" % casts)
	print("  damage taken: %s" % damage)


func _add(table: Dictionary[String, int], key: String, amount: int) -> void:
	table[key] = table.get(key, 0) + amount
