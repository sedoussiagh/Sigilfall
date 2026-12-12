class_name AbilityResolver
extends RefCounted
## Runs the effects of an ability, in the order of the data. One function per op.

const SUPPORTED_OPS: Array[String] = [
	"damage", "damage_line", "shield", "heal", "push", "pull", "dash_to_target", "apply_status",
	"ignite", "mark_strike",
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
var events: Array[GameEvent]


func _init(match_state: MatchState, shard_system: ShardSystem, unit: UnitState, def: AbilityDef, at: Vector2i,
		out_events: Array[GameEvent]) -> void:
	state = match_state
	shards = shard_system
	rules = shard_system.data.rules
	caster = unit
	enemy = match_state.enemy_of(unit.player)
	ability = def
	target = at
	events = out_events


## True if every effect of the class is available in this version.
static func supports(def: ClassDef) -> bool:
	for ability_def: AbilityDef in def.abilities:
		for effect: Dictionary in ability_def.effects:
			if not effect["op"] in SUPPORTED_OPS:
				return false
	return true


func run() -> void:
	for effect: Dictionary in ability.effects:
		if caster.hp <= 0:
			return
		if enemy.hp <= 0 and effect["op"] in ENEMY_OPS:
			continue
		call("_op_%s" % effect["op"], effect)


func _op_damage(effect: Dictionary) -> void:
	if ability.targeting_type() == "tile" and enemy.pos != target:
		return
	var amount: int = effect["amount"]
	if effect.has("execute_amount") and enemy.hp * 100 <= enemy.max_hp * int(effect["execute_below_pct"]):
		amount = effect["execute_amount"]
	if state.board.fire.has(enemy.pos):
		amount += effect.get("bonus_on_fire", 0)
	if ability.id == &"basic":
		amount += caster.next_basic_bonus
		caster.next_basic_bonus = 0
	_hit(amount)


func _op_damage_line(effect: Dictionary) -> void:
	var tiles: Array[Vector2i] = _line()
	if effect.get("destroy_walls", false):
		for tile: Vector2i in tiles:
			if state.board.walls.erase(tile):
				events.append(GameEvent.new(&"WallMelted", {"tile": tile}))
	if enemy.pos in tiles:
		_hit(effect["amount"])


func _op_shield(effect: Dictionary) -> void:
	Combat.give_shield(rules, caster, effect["amount"], effect, events)


func _op_heal(effect: Dictionary) -> void:
	Combat.heal(caster, effect["amount"], events)


func _op_push(effect: Dictionary) -> void:
	Combat.push(state, shards, caster, enemy, effect["tiles"], effect["collision_damage"], events)


func _op_pull(_effect: Dictionary) -> void:
	Combat.pull(state, shards, caster, enemy, events)


func _op_apply_status(effect: Dictionary) -> void:
	Combat.apply_status(enemy, effect["status"], effect["amount"], events)


func _op_ignite(effect: Dictionary) -> void:
	var tiles: Array[Vector2i] = _line() if effect["shape"] == "line" else Targeting.cross_tiles(state, target)
	Combat.ignite(state, rules, caster.player, tiles, events)


## The comet lands at the start of the caster's next turn: GameEngine does it.
func _op_mark_strike(effect: Dictionary) -> void:
	state.board.strikes.append({
		"pos": target, "owner": caster.player, "amount": effect["amount"], "radius": effect["radius"]})
	events.append(GameEvent.new(&"StrikeMarked", {
		"player": caster.player, "tile": target, "amount": effect["amount"], "radius": effect["radius"]}))


func _op_dash_to_target(effect: Dictionary) -> void:
	var from: Vector2i = caster.pos
	caster.pos = target
	events.append(GameEvent.new(&"UnitMoved", {"player": caster.player, "from": from, "path": [target], "dash": true}))
	if effect.get("fire_trail", false):
		var trail: Array[Vector2i] = [from]
		trail.append_array(Targeting.line_tiles(
			state, from, (target - from).sign(), MapDef.distance(from, target) - 1))
		Combat.ignite(state, rules, caster.player, trail, events)
	# Flies over shards and fire: only the landing tile counts.
	shards.enter(state, caster, events)
	if caster.hp > 0 and effect.has("slow_if_adjacent") and MapDef.distance(caster.pos, enemy.pos) == 1:
		Combat.apply_status(enemy, "slow", effect["slow_if_adjacent"], events)


func _line() -> Array[Vector2i]:
	return Targeting.line_tiles(state, caster.pos, target - caster.pos, ability.targeting["length"])


## Steps 3 and 4 of the damage order, then the hit.
func _hit(base: int) -> void:
	var amount: int = base + caster.sigil_stacks * rules.sigil_stack_damage + caster.power
	caster.power = 0
	Combat.deal(caster, enemy, amount, ability.id, events)
