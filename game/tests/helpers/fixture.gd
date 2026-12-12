class_name Fixture
extends RefCounted
## Small, ready-to-play states for the tests.

static var _data: GameData


static func data() -> GameData:
	if _data == null:
		_data = GameData.load_all()
	return _data


static func engine() -> GameEngine:
	return GameEngine.new(data())


## A map without the loader's checks. Rows use the characters of docs/03.
static func board_map(rows: Array[String]) -> MapDef:
	var map: MapDef = MapDef.new()
	map.id = &"fixture"
	map.rows = rows
	map.size = Vector2i(rows[0].length(), rows.size())
	map.center = map.size / 2
	return map


static func open_map() -> MapDef:
	var rows: Array[String] = []
	for y: int in 9:
		rows.append(".........")
	return board_map(rows)


## Player 0 is active, turn 1 has just started with full Move and action points.
static func duel(classes: Array[StringName], a: Vector2i, b: Vector2i, map: MapDef = null) -> MatchState:
	var state: MatchState = MatchState.new()
	state.rng = SigilRng.new(1)
	# Damage in the middle of its range and no critical hit, so the tests can check exact values.
	state.rng.luck = SigilRng.Luck.AVERAGE
	state.board = BoardState.create(map if map != null else open_map())
	state.units = [
		UnitState.create(0, data().classes[classes[0]]), UnitState.create(1, data().classes[classes[1]])]
	state.units[0].pos = a
	state.units[1].pos = b
	state.phase = MatchState.Phase.TURN
	state.move_left = state.units[0].move
	state.ap = data().rules.ap_per_turn
	return state


static func types(events: Array[GameEvent]) -> Array[StringName]:
	var list: Array[StringName] = []
	for event: GameEvent in events:
		list.append(event.type)
	return list


static func path(tiles: Array[Vector2i]) -> Array[Vector2i]:
	return tiles
