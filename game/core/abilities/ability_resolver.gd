class_name AbilityResolver
extends RefCounted
## Runs the effects of an ability, in the order of the data. One function per op.

const SUPPORTED_OPS: Array[String] = [
	"damage", "damage_line", "shield", "heal", "push", "dash_to_target", "apply_status",
	"next_basic_bonus", "ult_charge",
]
## Ops that act on the enemy: skipped once it is eliminated.
const ENEMY_OPS: Array[String] = ["damage", "damage_line", "push", "apply_status"]

var state: MatchState
var rules: RulesDef
var caster: UnitState
var enemy: UnitState
var ability: AbilityDef
var target: Vector2i
var events: Array[GameEvent]


func _init(match_state: MatchState, rules_def: RulesDef, unit: UnitState, def: AbilityDef, at: Vector2i,
		out_events: Array[GameEvent]) -> void:
	state = match_state
	rules = rules_def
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
	var amount: int = effect["amount"]
	if effect.has("execute_amount") and enemy.hp * 100 <= enemy.max_hp * int(effect["execute_below_pct"]):
		amount = effect["execute_amount"]
	if ability.id == &"basic":
		amount += caster.next_basic_bonus
		caster.next_basic_bonus = 0
	_hit(amount)


func _op_damage_line(effect: Dictionary) -> void:
	var tiles: Array[Vector2i] = Targeting.line_tiles(
		state, caster.pos, target - caster.pos, ability.targeting["length"])
	if effect.get("destroy_walls", false):
		for tile: Vector2i in tiles:
			if state.board.walls.erase(tile):
				events.append(GameEvent.new(&"WallMelted", {"tile": tile}))
	if enemy.pos in tiles:
		_hit(effect["amount"])


func _op_shield(effect: Dictionary) -> void:
	Combat.give_shield(rules, caster, effect["amount"], effect.get("on_break_damage_adjacent", 0), events)


func _op_heal(effect: Dictionary) -> void:
	Combat.heal(caster, effect["amount"], events)


func _op_push(effect: Dictionary) -> void:
	Combat.push(state, rules, caster, enemy, effect["tiles"], effect["collision_damage"], events)


func _op_apply_status(effect: Dictionary) -> void:
	Combat.apply_status(enemy, effect["status"], effect["amount"], events)


func _op_next_basic_bonus(effect: Dictionary) -> void:
	caster.next_basic_bonus = maxi(caster.next_basic_bonus, effect["amount"])
	events.append(GameEvent.new(&"StatusApplied", {
		"player": caster.player, "status": "next_basic_bonus", "amount": caster.next_basic_bonus}))


func _op_ult_charge(effect: Dictionary) -> void:
	Combat.gain_charge(rules, caster, effect["amount"], events)


func _op_dash_to_target(effect: Dictionary) -> void:
	var from: Vector2i = caster.pos
	var crossed: bool = enemy.pos != target and _is_between(enemy.pos, from, target)
	caster.pos = target
	events.append(GameEvent.new(&"UnitMoved", {"player": caster.player, "from": from, "path": [target], "dash": true}))
	if crossed and effect.has("damage_crossed"):
		Combat.deal(state, rules, caster, enemy, effect["damage_crossed"], ability.id, events)
	if effect.has("slow_if_adjacent") and MapDef.distance(caster.pos, enemy.pos) == 1:
		Combat.apply_status(enemy, "slow", effect["slow_if_adjacent"], events)


## Steps 3 and 4 of the damage order, then the hit.
func _hit(base: int) -> void:
	var amount: int = base + caster.sigil_stacks + caster.power
	caster.power = 0
	Combat.deal(state, rules, caster, enemy, amount, ability.id, events)


static func _is_between(tile: Vector2i, from: Vector2i, to: Vector2i) -> bool:
	return MapDef.distance(from, tile) + MapDef.distance(tile, to) == MapDef.distance(from, to)
