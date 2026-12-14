class_name DummyBot
extends GreedyBot
## The tutorial's target: takes its start tile and ends every turn without acting.


func choose(state: MatchState) -> Command:
	var player: int = state.active_player
	if state.phase == MatchState.Phase.SPAWN_PICK:
		var spawns: Array[Vector2i] = engine.legal_spawns(state, player)
		return Command.pick_spawn(player, spawns[spawns.size() / 2])
	if state.phase == MatchState.Phase.BOON_PICK:
		return Command.pick_boon(player, state.offers[player][0])
	return Command.end_turn(player)
