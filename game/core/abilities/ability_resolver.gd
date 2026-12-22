class_name AbilityResolver
extends RefCounted
## Runs the effects of an ability, in the order of the data. One function per op.

const SUPPORTED_OPS: Array[String] = [
	"damage", "damage_line", "shield", "heal", "push", "pull", "dash_to_target", "apply_status",
	"ignite", "mark_strike", "raise_wall", "shatter_wall", "slide", "teleport", "swap_shadow", "create_smoke",
	"jump", "damage_around", "set_trap", "clear_shadow", "self_status", "gain_move",
	"plant_spear", "recall_spear", "mark_line", "gain_thirst", "spend_thirst", "strike_crossed",
]
## Ops that act on the enemy: skipped once it is eliminated.
const ENEMY_OPS: Array[String] = ["damage", "damage_line", "push", "pull", "apply_status", "strike_crossed"]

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
## Place in `events` of the first event of this cast.
var _start: int
## Where the caster stood before a dash of this cast.
var _dash_from: Vector2i = UnitState.NO_POS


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
	_start = out_events.size()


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
	if ability.feeds and _has_hurt():
		caster.has_fed = true
		Combat.feed(rules, caster, 1, events)


## True once this ability itself has hurt the enemy, shield included.
func _has_hurt() -> bool:
	return events.slice(_start).any(func(event: GameEvent) -> bool:
		return event.type == &"DamageDealt" and event.data["player"] == enemy.player and event.data["source"] == ability.id)


func _op_damage(effect: Dictionary) -> void:
	if ability.targeting_type() == "tile" and enemy.pos != target:
		return
	var drawn: Array = _by_spear(effect)
	if effect.has("execute_amount") and enemy.hp * 100 <= enemy.max_hp * int(effect["execute_below_pct"]):
		drawn = effect["execute_amount"]
	var amount: int = _draw(drawn)
	if state.board.fire.has(enemy.pos) and effect.has("bonus_on_fire"):
		# Drawn after the damage, only in fire; a critical hit doesn't double it.
		var fire: Array = effect["bonus_on_fire"]
		amount += state.rng.between(fire[0], fire[1])
	if effect.has("bonus_on_chill") and enemy.chill >= effect["chill_needed"]:
		amount += effect["bonus_on_chill"]
	if caster.has_shadow() and MapDef.distance(enemy.pos, caster.shadow) <= 1:
		amount += effect.get("bonus_near_shadow", 0)
	if ability.id == &"basic":
		amount += caster.next_basic_bonus
		caster.next_basic_bonus = 0
	_hit(amount)
	# More blows: each drawn apart, without the bonuses of the first (docs/15 section 9).
	for i: int in range(1, int(effect.get("hits", 1))):
		if enemy.hp <= 0 or caster.hp <= 0:
			return
		Combat.deal(state, caster, enemy, _draw(effect["amount"]), ability.id, events, true, critical)


func _op_damage_line(effect: Dictionary) -> void:
	var tiles: Array[Vector2i] = _line()
	if effect.get("destroy_walls", false):
		for tile: Vector2i in tiles:
			if state.board.walls.has(tile):
				_remove_wall(tile)
	var objects: Array[Vector2i] = tiles.filter(state.board.is_solid)
	if not enemy.pos in tiles and objects.is_empty():
		return
	var amount: int = _with_bonuses(_draw(effect["amount"]) + effect.get("bonus_per_thirst", 0) * caster.thirst)
	if enemy.pos in tiles:
		Combat.deal(state, caster, enemy, amount, ability.id, events, true, critical)
	for tile: Vector2i in objects:
		if state.has_dead_unit():
			return
		Scenery.strike(state, rules, caster.player, tile, amount, caster.pos, events)


## Drawn between the two, never critical (docs/15 section 5).
func _op_shield(effect: Dictionary) -> void:
	var limits: Array = _by_spear(effect)
	Combat.give_shield(rules, caster, state.rng.between(limits[0], limits[1]), effect, events)


func _op_heal(effect: Dictionary) -> void:
	Combat.heal(caster, effect["amount"], events)


func _op_push(effect: Dictionary) -> void:
	if ability.has_op("damage_line") and not enemy.pos in _line():
		return
	Combat.push(state, shards, caster, enemy, effect["tiles"], events)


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
	if effect.get("ignite", false):
		state.board.strikes.back()["ignite"] = true
	events.append(GameEvent.new(&"StrikeMarked", {
		"player": caster.player, "tile": target, "amount": amount, "radius": effect["radius"], "critical": critical}))


## The sword of Morgrave falls at the start of his next turn on these tiles. Docs/15 section 9.
func _op_mark_line(effect: Dictionary) -> void:
	var strike: Dictionary = {"pos": target, "owner": caster.player, "amount": _draw(effect["amount"]), "radius": 0,
		"way": target - caster.pos, "length": ability.targeting["length"]}
	if effect.get("miss_thirst", 0) > 0:
		strike["miss_thirst"] = effect["miss_thirst"]
	state.board.strikes.append(strike)
	events.append(GameEvent.new(&"StrikeMarked", {
		"player": caster.player, "tile": target, "amount": strike["amount"], "radius": 0, "critical": critical,
		"way": strike["way"], "length": strike["length"]}))


func _op_gain_thirst(effect: Dictionary) -> void:
	Combat.feed(rules, caster, effect["amount"], events)


## Nothing is spent if the enemy wasn't hurt.
func _op_spend_thirst(effect: Dictionary) -> void:
	if not _has_hurt():
		return
	caster.has_fed = true
	if effect.has("heal") and caster.thirst > 0:
		Combat.heal(caster, effect["heal"] * caster.thirst, events)
	Combat.set_thirst(caster, 0, events)


func _op_dash_to_target(effect: Dictionary) -> void:
	var from: Vector2i = _dash_to(target)
	_dash_from = from
	if effect.get("fire_trail", false):
		var trail: Array[Vector2i] = [from]
		trail.append_array(Targeting.line_tiles(
			state, from, (target - from).sign(), MapDef.distance(from, target) - 1))
		Combat.ignite(state, rules, caster.player, trail, events)
	# Flies over fire, takes the shards on the way: docs/15 section 9.
	_take_crossed(from)
	shards.enter(state, caster, events)
	if caster.hp > 0 and effect.has("slow_if_adjacent") and MapDef.distance(caster.pos, enemy.pos) == 1:
		Combat.apply_status(enemy, "slow", effect["slow_if_adjacent"], events)
	if caster.hp > 0 and effect.has("thirst_if_adjacent") and MapDef.distance(caster.pos, enemy.pos) == 1:
		Combat.feed(rules, caster, effect["thirst_if_adjacent"], events)
	_shield_after_dash()


## The shards on the tiles crossed by a dash, in order. Not the one under the enemy: it is theirs.
func _take_crossed(from: Vector2i) -> void:
	var way: Vector2i = (caster.pos - from).sign()
	for tile: Vector2i in Targeting.line_tiles(state, from, way, MapDef.distance(from, caster.pos) - 1):
		if tile != enemy.pos:
			shards.collect_at(state, caster, tile, events)


func _shield_after_dash() -> void:
	if caster.hp > 0 and caster.boost(&"dash_shield") > 0:
		Combat.give_shield(rules, caster, caster.boost(&"dash_shield"), {}, events)


## After a dash: hurts the enemy if the dash went through their tile (docs/15 section 9).
func _op_strike_crossed(effect: Dictionary) -> void:
	if _dash_from == UnitState.NO_POS:
		return
	var way: Vector2i = (caster.pos - _dash_from).sign()
	if enemy.pos in Targeting.line_tiles(state, _dash_from, way, MapDef.distance(_dash_from, caster.pos) - 1):
		_hit(_draw(effect["amount"]))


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


## Docs/15 section 8: behind the enemy it has hit, or under them when nothing can be planted there.
func _op_plant_spear(_effect: Dictionary) -> void:
	var way: Vector2i = (target - caster.pos).sign()
	var tile: Vector2i = target
	if enemy.pos == target and state.board.is_walkable(target + way):
		tile = target + way
	# It has hit a wall, a barrel or a pillar still standing: it falls in front.
	while not state.board.is_walkable(tile) and tile != caster.pos:
		tile -= way
	if tile == caster.pos:
		return
	caster.spear = tile
	events.append(GameEvent.new(&"SpearPlanted", {"player": caster.player, "tile": tile}))


## Through everything: only the enemy is hurt.
func _op_recall_spear(effect: Dictionary) -> void:
	var path: Array[Vector2i] = Targeting.spear_path(caster)
	# Arc: only the lightning goes along the way, the spear stays planted.
	if effect.get("keep", false):
		if enemy.pos in path:
			_hit(_draw(effect["amount"]))
		return
	events.append(GameEvent.new(&"SpearBack", {"player": caster.player, "from": caster.spear, "flies": true}))
	caster.spear = UnitState.NO_POS
	if enemy.pos in path:
		_hit(_draw(effect["amount"]))


## Nothing for a rooted unit: it can't walk this turn.
func _op_gain_move(effect: Dictionary) -> void:
	if caster.root == 0:
		state.move_left += int(effect["amount"])
		events.append(GameEvent.new(&"MoveChanged", {"player": caster.player, "amount": effect["amount"], "move": state.move_left}))


## Straight on, until something stops the unit.
func _op_slide(_effect: Dictionary) -> void:
	_take_crossed(_dash_to(Targeting.slide_tiles(state, caster.pos, target - caster.pos).back()))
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


## The amount of an effect that changes when the spear isn't in hand, or when the target isn't next to the caster.
func _by_spear(effect: Dictionary) -> Variant:
	if effect.has("amount_at_range") and MapDef.distance(caster.pos, target) > 1:
		return effect["amount_at_range"]
	return effect["amount_without_spear"] if caster.is_spear_planted() and effect.has("amount_without_spear") else effect["amount"]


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
