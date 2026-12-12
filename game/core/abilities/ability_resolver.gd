class_name AbilityResolver
extends RefCounted
## Runs the effects of an ability, in the order of the data. One function per op.

const SUPPORTED_OPS: Array[String] = [
	"damage", "damage_line", "shield", "heal", "push", "pull", "dash_to_target", "apply_status",
	"ignite", "mark_strike", "raise_wall", "shatter_wall", "slide", "teleport", "swap_shadow", "create_smoke",
	"jump", "damage_around", "set_trap", "clear_shadow", "self_status", "gain_move",
]
## Ops that act on the enemy: skipped once it is eliminated.
const ENEMY_OPS: Array[String] = ["damage", "damage_line", "push", "pull", "apply_status"]

var state: MatchState
var shards: ShardSystem
var rules: RulesDef
var caster: UnitState
var enemy: UnitState
var ability: AbilityDef
var target: Vector2i
## Second tile of a Frozen Wall.
var second: Vector2i
var events: Array[GameEvent]
## Drawn once per cast, for all its damage.
var critical: bool = false


func _init(match_state: MatchState, shard_system: ShardSystem, unit: UnitState, def: AbilityDef, cmd: Command,
		out_events: Array[GameEvent]) -> void:
	state = match_state
	shards = shard_system
	rules = shard_system.data.rules
	caster = unit
	enemy = match_state.enemy_of(unit.player)
	ability = def
	target = cmd.target
	second = cmd.second
	events = out_events


## True if every effect of the class is available in this version.
static func supports(def: ClassDef) -> bool:
	for ability_def: AbilityDef in def.abilities:
		for effect: Dictionary in ability_def.effects:
			if not effect["op"] in SUPPORTED_OPS:
				return false
	return true


func run() -> void:
	if ability.crit > 0:
		critical = state.rng.chance(ability.crit + caster.boost(&"crit"))
	var hits_object: bool = ability.targeting_type() in ["unit", "tile"] and target in state.board.breakables()
	for effect: Dictionary in ability.effects:
		if caster.hp <= 0:
			return
		if hits_object and effect["op"] in ENEMY_OPS:
			if effect["op"] == "damage":
				Scenery.strike(state, rules, caster.player, target, _with_bonuses(_draw(effect["amount"])), caster.pos, events)
			continue
		if enemy.hp <= 0 and effect["op"] in ENEMY_OPS:
			continue
		call("_op_%s" % effect["op"], effect)


func _op_damage(effect: Dictionary) -> void:
	if ability.targeting_type() == "tile" and enemy.pos != target:
		return
	var drawn: Array = effect["amount"]
	if effect.has("execute_amount") and enemy.hp * 100 <= enemy.max_hp * int(effect["execute_below_pct"]):
		drawn = effect["execute_amount"]
	var amount: int = _draw(drawn)
	if state.board.fire.has(enemy.pos):
		amount += effect.get("bonus_on_fire", 0)
	if effect.has("bonus_on_chill") and enemy.chill >= effect["chill_needed"]:
		amount += effect["bonus_on_chill"]
	if caster.has_shadow() and MapDef.distance(enemy.pos, caster.shadow) <= 1:
		amount += effect.get("bonus_near_shadow", 0)
	if ability.id == &"basic":
		amount += caster.next_basic_bonus
		caster.next_basic_bonus = 0
	_hit(amount)


func _op_damage_line(effect: Dictionary) -> void:
	var tiles: Array[Vector2i] = _line()
	if effect.get("destroy_walls", false):
		for tile: Vector2i in tiles:
			if state.board.walls.has(tile):
				_remove_wall(tile)
	var objects: Array[Vector2i] = tiles.filter(state.board.is_solid)
	if not enemy.pos in tiles and objects.is_empty():
		return
	var amount: int = _with_bonuses(_draw(effect["amount"]))
	if enemy.pos in tiles:
		Combat.deal(state, caster, enemy, amount, ability.id, events, true, critical)
	for tile: Vector2i in objects:
		if state.has_dead_unit():
			return
		Scenery.strike(state, rules, caster.player, tile, amount, caster.pos, events)


func _op_shield(effect: Dictionary) -> void:
	Combat.give_shield(rules, caster, effect["amount"], effect, events)


func _op_heal(effect: Dictionary) -> void:
	Combat.heal(caster, effect["amount"], events)


func _op_push(effect: Dictionary) -> void:
	if ability.has_op("damage_line") and not enemy.pos in _line():
		return
	Combat.push(state, shards, caster, enemy, effect["tiles"],
		effect["collision_damage"] + caster.boost(&"collision"), events)


func _op_pull(_effect: Dictionary) -> void:
	Combat.pull(state, shards, caster, enemy, events)


func _op_apply_status(effect: Dictionary) -> void:
	var amount: int = effect["amount"]
	if ability.id == &"basic" and effect["status"] == "chill":
		amount += caster.boost(&"basic_chill")
	Combat.apply_status(enemy, effect["status"], amount, events)


func _op_ignite(effect: Dictionary) -> void:
	var tiles: Array[Vector2i] = _line() if effect["shape"] == "line" else Targeting.cross_tiles(state, target)
	Combat.ignite(state, rules, caster.player, tiles, events)


## The comet lands at the start of the caster's next turn: GameEngine does it. Its damage is drawn now, for everyone to see.
func _op_mark_strike(effect: Dictionary) -> void:
	var amount: int = _draw(effect["amount"])
	state.board.strikes.append({
		"pos": target, "owner": caster.player, "amount": amount, "radius": effect["radius"]})
	events.append(GameEvent.new(&"StrikeMarked", {
		"player": caster.player, "tile": target, "amount": amount, "radius": effect["radius"], "critical": critical}))


func _op_dash_to_target(effect: Dictionary) -> void:
	var from: Vector2i = _dash_to(target)
	if effect.get("fire_trail", false):
		var trail: Array[Vector2i] = [from]
		trail.append_array(Targeting.line_tiles(
			state, from, (target - from).sign(), MapDef.distance(from, target) - 1))
		Combat.ignite(state, rules, caster.player, trail, events)
	# Flies over shards and fire: only the landing tile counts.
	shards.enter(state, caster, events)
	if caster.hp > 0 and effect.has("slow_if_adjacent") and MapDef.distance(caster.pos, enemy.pos) == 1:
		Combat.apply_status(enemy, "slow", effect["slow_if_adjacent"], events)
	_shield_after_dash()


func _shield_after_dash() -> void:
	if caster.hp > 0 and caster.boost(&"dash_shield") > 0:
		Combat.give_shield(rules, caster, caster.boost(&"dash_shield"), {}, events)


## Over everything. Only the landing tile counts.
func _op_jump(_effect: Dictionary) -> void:
	var from: Vector2i = caster.pos
	caster.pos = target
	events.append(GameEvent.new(&"UnitMoved", {"player": caster.player, "from": from, "path": [target], "dash": true, "jump": true}))
	Scenery.leave(state, from, events)
	shards.enter(state, caster, events)
	_shield_after_dash()


## One draw for everything around the target: the enemy first, then the objects.
func _op_damage_around(effect: Dictionary) -> void:
	var tiles: Array[Vector2i] = state.board.strike_tiles(target, effect["radius"])
	var objects: Array[Vector2i] = tiles.filter(func(tile: Vector2i) -> bool: return state.board.is_solid(tile) or state.board.walls.has(tile))
	if not enemy.pos in tiles and objects.is_empty():
		return
	var amount: int = _with_bonuses(_draw(effect["amount"]))
	if enemy.pos in tiles:
		Combat.deal(state, caster, enemy, amount, ability.id, events, true, critical)
	for tile: Vector2i in objects:
		if state.has_dead_unit():
			return
		Scenery.strike(state, rules, caster.player, tile, amount, target, events)


## Nothing in the events says where it is, except to its owner: see docs/15 section 8.
func _op_set_trap(effect: Dictionary) -> void:
	var mine: Array[Dictionary] = state.board.traps.filter(func(trap: Dictionary) -> bool: return trap["owner"] == caster.player)
	if mine.size() >= int(effect["max"]):
		state.board.traps.erase(mine[0])
	state.board.traps.append({
		"pos": target, "owner": caster.player, "damage": effect["damage"], "move_loss": effect["move_loss"]})
	events.append(GameEvent.new(&"TrapSet", {"player": caster.player, "tile": target}))


func _op_clear_shadow(_effect: Dictionary) -> void:
	caster.clear_shadow()
	events.append(GameEvent.new(&"ShadowFaded", {"player": caster.player}))


func _op_self_status(effect: Dictionary) -> void:
	Combat.apply_status(caster, effect["status"], effect["amount"], events)


## Nothing for a rooted unit: it can't walk this turn.
func _op_gain_move(effect: Dictionary) -> void:
	if caster.root == 0:
		state.move_left += int(effect["amount"])
		events.append(GameEvent.new(&"MoveChanged", {"player": caster.player, "amount": effect["amount"], "move": state.move_left}))


## Straight on, until something stops the unit.
func _op_slide(_effect: Dictionary) -> void:
	_dash_to(Targeting.slide_tiles(state, caster.pos, target - caster.pos).back())
	shards.enter(state, caster, events)


func _op_teleport(effect: Dictionary) -> void:
	var from: Vector2i = caster.pos
	caster.pos = target
	events.append(GameEvent.new(&"UnitTeleported", {"player": caster.player, "from": from, "to": target}))
	Scenery.leave(state, from, events)
	_place_shadow(from, effect["leave_shadow"] + caster.boost(&"shadow_turns"))
	shards.enter(state, caster, events)


## The shadow keeps its turns left.
func _op_swap_shadow(_effect: Dictionary) -> void:
	var from: Vector2i = caster.pos
	caster.pos = caster.shadow
	events.append(GameEvent.new(&"UnitTeleported", {"player": caster.player, "from": from, "to": caster.pos}))
	Scenery.leave(state, from, events)
	_place_shadow(from, caster.shadow_timer)
	shards.enter(state, caster, events)


func _op_create_smoke(effect: Dictionary) -> void:
	for tile: Vector2i in BoardState.sorted(state.board.smoke):
		if state.board.smoke[tile]["owner"] == caster.player:
			state.board.smoke.erase(tile)
	var tiles: Array[Vector2i] = state.board.strike_tiles(caster.pos, effect["radius"])
	for tile: Vector2i in tiles:
		state.board.smoke[tile] = {
			"owner": caster.player, "timer": effect["duration"], 
			"reduction": effect["owner_damage_reduction"] + caster.boost(&"smoke_reduction")}
	events.append(GameEvent.new(&"SmokeCreated", {"player": caster.player, "tiles": tiles, "timer": effect["duration"]}))


## Puts out the fire under it.
func _op_raise_wall(effect: Dictionary) -> void:
	var tiles: Array[Vector2i] = [target, second]
	var hp: int = effect["hp"] + caster.boost(&"wall_hp")
	for tile: Vector2i in tiles:
		state.board.fire.erase(tile)
		state.board.walls[tile] = {"hp": hp, "owner": caster.player, "timer": effect["duration"]}
	events.append(GameEvent.new(&"WallRaised", {
		"player": caster.player, "tiles": tiles, "hp": hp, "timer": effect["duration"]}))


func _op_shatter_wall(effect: Dictionary) -> void:
	state.board.walls.erase(target)
	events.append(GameEvent.new(&"WallShattered", {"player": caster.player, "tile": target}))
	if MapDef.distance(target, enemy.pos) != 1:
		return
	_hit(_draw(effect["amount"]))
	if enemy.hp > 0:
		Combat.apply_status(enemy, "chill", effect["chill"], events)


## Returns where the unit was.
func _dash_to(tile: Vector2i) -> Vector2i:
	var from: Vector2i = caster.pos
	caster.pos = tile
	events.append(GameEvent.new(&"UnitMoved", {"player": caster.player, "from": from, "path": [tile], "dash": true}))
	Scenery.leave(state, from, events)
	return from


## One at a time: a new one replaces it.
func _place_shadow(tile: Vector2i, timer: int) -> void:
	caster.shadow = tile
	caster.shadow_timer = timer
	events.append(GameEvent.new(&"ShadowPlaced", {"player": caster.player, "tile": tile, "timer": timer}))


func _remove_wall(tile: Vector2i) -> void:
	state.board.walls.erase(tile)
	events.append(GameEvent.new(&"WallMelted", {"tile": tile}))


func _line() -> Array[Vector2i]:
	return Targeting.line_tiles(state, caster.pos, target - caster.pos, ability.targeting["length"])


## A number between the two, higher for a critical hit. Fixed bonuses come after.
func _draw(limits: Array) -> int:
	var amount: int = state.rng.between(limits[0], limits[1])
	return amount * rules.critical_damage_pct / 100 if critical else amount


## Steps 3 and 4 of the damage order, then the hit.
func _hit(base: int) -> void:
	Combat.deal(state, caster, enemy, _with_bonuses(base), ability.id, events, true, critical)


func _with_bonuses(base: int) -> int:
	var amount: int = base + caster.sigil_stacks * rules.sigil_stack_damage + caster.power
	caster.power = 0
	return amount
