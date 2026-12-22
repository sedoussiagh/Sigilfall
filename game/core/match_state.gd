class_name MatchState
extends RefCounted

## BOON_PICK comes between two rounds. It is last because the numbers are saved in files.
enum Phase { SPAWN_PICK, TURN, MATCH_END, BOON_PICK }

const FNV_OFFSET: int = 0x811C9DC5
const FNV_PRIME: int = 0x01000193

var match_seed: int
var rng: SigilRng
var board: BoardState
var units: Array[UnitState] = []
var phase: Phase = Phase.SPAWN_PICK
var active_player: int
## Who plays first in this round.
var first_player: int
var round_index: int = 1
var round_turn: int = 1
var score: Array[int] = [0, 0]
## -1 until the match ends.
var winner: int = -1
## Ids of the bonuses each player has, kept until the end of the match.
var boons: Array[Array] = [[], []]
## Ids each player can choose from, during BOON_PICK.
var offers: Array[Array] = [[], []]

## Start tile each player has chosen, during SPAWN_PICK. NO_POS until then: the enemy must not see it yet.
var picks: Array[Vector2i] = [UnitState.NO_POS, UnitState.NO_POS]
## Styles chosen with the spawns, shown once both players are ready: empty = keep the style.
var style_picks: Array[StringName] = [&"", &""]

# Current turn
var move_left: int
## Action points left.
var ap: int


func active_unit() -> UnitState:
	return units[active_player]


func enemy_of(player: int) -> UnitState:
	return units[1 - player]


## The unit on this tile, or null.
func unit_at(tile: Vector2i) -> UnitState:
	for unit: UnitState in units:
		if unit.pos == tile:
			return unit
	return null


func is_free(tile: Vector2i) -> bool:
	return board.is_walkable(tile) and unit_at(tile) == null


func has_dead_unit() -> bool:
	return units[0].hp <= 0 or units[1].hp <= 0


func duplicate_state() -> MatchState:
	var copy: MatchState = MatchState.new()
	copy.match_seed = match_seed
	copy.rng = rng.duplicate_rng()
	copy.board = board.duplicate_state()
	for unit: UnitState in units:
		copy.units.append(unit.duplicate_state())
	copy.phase = phase
	copy.active_player = active_player
	copy.first_player = first_player
	copy.round_index = round_index
	copy.round_turn = round_turn
	copy.score = score.duplicate()
	copy.winner = winner
	copy.boons = boons.duplicate(true)
	copy.offers = offers.duplicate(true)
	copy.picks = picks.duplicate()
	copy.style_picks = style_picks.duplicate()
	copy.move_left = move_left
	copy.ap = ap
	return copy


func to_dict() -> Dictionary:
	return {
		"match_seed": match_seed, "rng": rng.state, "board": board.to_dict(),
		"units": [units[0].to_dict(), units[1].to_dict()], "phase": int(phase),
		"active_player": active_player, "first_player": first_player, "round_index": round_index,
		"round_turn": round_turn, "score": score, "winner": winner, "move_left": move_left, "ap": ap,
		"boons": boons.map(_to_strings), "offers": offers.map(_to_strings),
		"picks": picks.map(func(tile: Vector2i) -> Array: return [tile.x, tile.y]),
		"style_picks": _to_strings(style_picks),
	}


static func _to_strings(ids: Array) -> Array:
	return ids.map(func(id: StringName) -> String: return String(id))


## FNV-1a 32-bit of the sorted JSON.
func state_hash() -> int:
	var result: int = FNV_OFFSET
	for byte: int in JSON.stringify(to_dict(), "", true).to_utf8_buffer():
		result = ((result ^ byte) * FNV_PRIME) & SigilRng.MASK
	return result


## Reverse of to_dict(). Numbers must already be int (see JsonReader).
static func from_dict(source: Dictionary, layout: MapDef) -> MatchState:
	var state: MatchState = MatchState.new()
	for key: String in source:
		if key not in ["rng", "board", "units", "score", "boons", "offers", "picks", "style_picks"]:
			state.set(key, source[key])
	state.rng = SigilRng.new(source["rng"])
	state.board = BoardState.from_dict(source["board"], layout)
	for unit: Dictionary in source["units"]:
		state.units.append(UnitState.from_dict(unit))
	state.score.assign(source["score"])
	for player: int in 2:
		if source.has("picks"):
			state.picks[player] = Vector2i(source["picks"][player][0], source["picks"][player][1])
		if source.has("style_picks"):
			state.style_picks[player] = StringName(source["style_picks"][player])
		for key: String in ["boons", "offers"]:
			for id: String in source.get(key, [[], []])[player]:
				state.get(key)[player].append(StringName(id))
	return state
