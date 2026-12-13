extends SceneTree
## All heroes with both styles against each other, one line of JSON per match. Run with tools/balance/styles.sh.
## Arguments: output file, matches per pair, first seed, this worker, number of workers, mode, heroes, levels.
## Modes: "duel" (every pair of heroes), "ban" (each hero against the seven others without each of its spells),
## "bots" (careful against greedy, same hero), "mirror" (each hero against itself, to compare the levels). Heroes: only the pairs with one of these, separated by commas; "all".
## Levels (BotLevel, duel mode only): pairs separated by commas, like "master:master,apprentice:duelist"; "all" for
## the 3 levels against themselves and against each other. A pair of two levels is played both ways. Default: master:master.

const MAX_COMMANDS: int = 1500

var engine: GameEngine
var maps: Array = []


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	engine = GameEngine.new(GameData.load_all())
	maps = engine.data.maps.keys()
	var out: FileAccess = FileAccess.open(args[0], FileAccess.WRITE)
	var only: PackedStringArray = args[6].split(",") if args.size() > 6 and args[6] != "all" else PackedStringArray()
	var jobs: Array[Dictionary] = _jobs(args[5], int(args[1]), int(args[2]), only, _levels(args[7] if args.size() > 7 else ""))
	for i: int in range(int(args[3]), jobs.size(), int(args[4])):
		out.store_line(JSON.stringify(_play(jobs[i])))
		out.flush()
	quit()


## Pairs of BotLevel: [level of hero a, level of hero b].
func _levels(text: String) -> Array[Array]:
	var pairs: Array[Array] = []
	if text == "all":
		text = "apprentice:apprentice,duelist:duelist,master:master,apprentice:duelist,apprentice:master,duelist:master"
	for pair: String in (text if text != "" else "master:master").split(","):
		var two: PackedStringArray = pair.split(":")
		var a: int = BotLevel.from_name(two[0])
		var b: int = BotLevel.from_name(two[two.size() - 1])
		if a < 0 or b < 0:
			push_error("Unknown level in \"%s\": %s" % [pair, ", ".join(BotLevel.NAMES)])
			continue
		pairs.append([a, b])
		if a != b:
			pairs.append([b, a])
	return pairs


func _jobs(mode: String, matches: int, first_seed: int, only: PackedStringArray, levels: Array[Array]) -> Array[Dictionary]:
	var keys: Array = engine.data.heroes.keys()
	if mode != "duel" and mode != "mirror":
		levels = [[BotLevel.MASTER, BotLevel.MASTER]]
	var jobs: Array[Dictionary] = []
	for a: StringName in keys:
		for b: StringName in keys:
			if not only.is_empty() and not (String(a) in only or (mode == "duel" and String(b) in only)):
				continue
			var bans: Array[StringName] = [&""]
			if mode == "ban":
				bans.clear()
				for ability: AbilityDef in engine.data.heroes[a].abilities:
					if ability.id != &"basic":
						bans.append(ability.id)
			if (mode == "duel" and keys.find(a) >= keys.find(b)) or (mode == "ban" and a == b) or (mode in ["bots", "mirror"] and a != b):
				continue
			for ban: StringName in bans:
				for pair: Array in levels:
					for i: int in matches:
						jobs.append({"a": a, "b": b, "ban": ban, "seed": first_seed + i, "greedy": mode == "bots", "levels": pair})
	return jobs


func _play(job: Dictionary) -> Dictionary:
	# Each hero plays half of its matches on each side, on every map.
	var side: int = job["seed"] % 2
	var map: StringName = maps[(job["seed"] / 2) % maps.size()]
	var heroes: Array[StringName] = [job["a"], job["b"]]
	if side == 1:
		heroes.reverse()
	var state: MatchState = engine.new_match(engine.data.maps[map], heroes, job["seed"])
	var bots: Array[GreedyBot] = []
	for player: int in 2:
		var bot_seed: int = job["seed"] * 2 + player + 5000
		var level: int = job["levels"][0 if player == side else 1]
		var bot: GreedyBot = GreedyBot.new(engine, bot_seed) if job["greedy"] and player != side else BotLevel.make(level, engine, bot_seed)
		if job["ban"] != &"" and bot is CarefulBot:
			(bot as CarefulBot).banned[side] = job["ban"]
		bots.append(bot)
	var result: Dictionary = {"a": job["a"], "b": job["b"], "ban": job["ban"], "map": map, "rounds": [], "turns": [],
		"levels": [BotLevel.NAMES[job["levels"][0]], BotLevel.NAMES[job["levels"][1]]],
		"first": 0, "turns_of": [0, 0], "casts": [{}, {}], "dealt": [{}, {}], "absorbed": [0, 0]}
	for commands: int in MAX_COMMANDS:
		if state.phase == MatchState.Phase.MATCH_END:
			break
		var actor: int = state.active_player
		if state.phase == MatchState.Phase.SPAWN_PICK:
			actor = 0 if engine.can_pick_spawn(state, 0) else 1
			state.active_player = actor
		var first: int = state.first_player
		var turn: int = state.round_turn
		for event: GameEvent in engine.apply(state, bots[actor].choose(state)):
			_note(event, result, side, first, turn)
	result["winner"] = -1 if state.winner < 0 else (0 if state.winner == side else 1)
	return result


func _note(event: GameEvent, result: Dictionary, side: int, first: int, turn: int) -> void:
	var data: Dictionary = event.data
	var who: int = (0 if data["player"] == side else 1) if data.has("player") and data["player"] is int else -1
	match event.type:
		&"TurnStarted": result["turns_of"][who] += 1
		&"AbilityCast": _add(result["casts"][who], String(data["ability"]), 1)
		&"DamageDealt":
			_add(result["dealt"][1 - who], String(data["source"]), data["amount"])
			result["absorbed"][who] += data["absorbed"]
		&"RoundEnded":
			result["rounds"].append(0 if data["winner"] == side else 1)
			result["turns"].append(turn)
			result["first"] += int(data["winner"] == first)


func _add(table: Dictionary, key: String, amount: int) -> void:
	table[key] = table.get(key, 0) + amount
