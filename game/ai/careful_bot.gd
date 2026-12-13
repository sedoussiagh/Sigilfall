class_name CarefulBot
extends GreedyBot
## Compares its best turns by playing the enemy's answer to each: traps, shields, walls and comets are worth nothing to a
## bot that stops at its own turn. The Duelist and Master levels of the computer (BotLevel), and the balance tools.

## Turns compared: the best one for each set of spells cast.
const PLANS: int = 6
const REPLY_WIDTH: int = 3
const REPLY_DEPTH: int = 4
## A plan that looks this much worse than the best one before the answer isn't worth the time.
const FAR_BEHIND: int = 45

## Spells each player does without, to measure what they are worth: player -> ability id.
var banned: Dictionary[int, StringName] = {}


func _options(state: MatchState, me: int, plan: Array[Command]) -> Array[Command]:
	var options: Array[Command] = super._options(state, me, plan)
	if banned.has(me):
		options = options.filter(func(cmd: Command) -> bool: return cmd.type != Command.ABILITY or cmd.ability_id != banned[me])
	return options


func _search(state: MatchState) -> Array[Command]:
	var me: int = state.active_player
	var nodes: Array[Dictionary] = _explore(state, WIDTH, DEPTH)
	if nodes.size() == 1 or nodes[0]["score"] > KILL / 2:
		return _close_turn(nodes[0], state, me)
	var best: Dictionary = nodes[0]
	var best_score: int = -10 * KILL
	var base: int = _score(state, me)
	var others: Array[Dictionary] = []
	for node: Dictionary in nodes:
		if node["score"] < nodes[0]["score"] - FAR_BEHIND:
			break
		var entry: Dictionary = {"plan": node["plan"], "state": node["state"], "score": _noisy(_after_answer(node["state"], me), base)}
		others.append(entry)
		if entry["score"] > best_score:
			best_score = entry["score"]
			best = entry
	best = _maybe_wrong(best, others)
	return _close_turn(best, state, me)


## Best first: the best end of turn for each set of spells, at most PLANS of them.
func _explore(state: MatchState, width: int, depth: int) -> Array[Dictionary]:
	var me: int = state.active_player
	var start: Dictionary = {"state": state, "plan": [] as Array[Command], "score": _score(state, me), "spells": ""}
	var base: int = start["score"]
	var edge: Array[Dictionary] = [start]
	var per_set: Dictionary[String, Dictionary] = {"": start}
	for i: int in depth:
		var found: Array[Dictionary] = []
		for node: Dictionary in edge:
			for cmd: Command in _options(node["state"], me, node["plan"]):
				var next: MatchState = _after(node["state"], cmd, me)
				if next == null:
					continue
				var plan: Array[Command] = node["plan"].duplicate()
				plan.append(cmd)
				var spells: String = node["spells"] + ("%s " % cmd.ability_id if cmd.type == Command.ABILITY else "")
				found.append({"state": next, "plan": plan, "score": _noisy(_score(next, me), base) + rng.roll(3), "spells": spells})
		if found.is_empty():
			break
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
		for node: Dictionary in found:
			if not per_set.has(node["spells"]) or per_set[node["spells"]]["score"] < node["score"]:
				per_set[node["spells"]] = node
		# Two nodes at most for the same spells, so that the others are explored too.
		var kept: Dictionary[String, int] = {}
		edge = []
		for node: Dictionary in found:
			if kept.get(node["spells"], 0) < 2:
				kept[node["spells"]] = kept.get(node["spells"], 0) + 1
				edge.append(node)
				if edge.size() == width:
					break
	var nodes: Array[Dictionary] = per_set.values()
	nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
	return nodes.slice(0, PLANS)


## Score for `me` once the enemy has played the turn that looks best to them. They don't know the hidden traps.
func _after_answer(end: MatchState, me: int) -> int:
	var round_index: int = end.round_index
	if end.phase != MatchState.Phase.TURN or end.active_player != me:
		return _score(end, me)
	var state: MatchState = end.duplicate_state()
	engine.apply(state, Command.end_turn(me))
	if state.phase != MatchState.Phase.TURN or state.round_index != round_index:
		return _score(state, me)
	var seen: MatchState = state.duplicate_state()
	seen.board.forget_traps_against(1 - me)
	for cmd: Command in _explore(seen, REPLY_WIDTH, REPLY_DEPTH)[0]["plan"]:
		if state.phase != MatchState.Phase.TURN or state.round_index != round_index or engine.validate(state, cmd) != GameEngine.OK:
			break
		engine.apply(state, cmd)
	if state.phase == MatchState.Phase.TURN and state.round_index == round_index and state.active_player != me:
		engine.apply(state, Command.end_turn(1 - me))
	return _score(state, me)


func _close_turn(node: Dictionary, start: MatchState, me: int) -> Array[Command]:
	var chain: Array[Command] = node["plan"]
	if node["state"].phase == MatchState.Phase.TURN and node["state"].round_index == start.round_index:
		chain.append(Command.end_turn(me))
	return chain
