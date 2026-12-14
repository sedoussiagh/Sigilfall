class_name Combat
extends RefCounted
## Damage, shields, statuses, fire and pushes. Docs/15 sections 5 to 8.


## Step 5 of the damage order, plus what a hit triggers: broken shield, elimination.
## `is_attack`: false for fire and comets, which never trigger what a broken shield does.
## `critical` is only for display: the amount already counts it.
static func deal(state: MatchState, attacker: UnitState, target: UnitState, amount: int, source: StringName,
		events: Array[GameEvent], is_attack: bool = true, critical: bool = false) -> void:
	if amount <= 0 or target.hp <= 0:
		return
	var hidden: int = _smoke_reduction(state, target)
	amount = maxi(0, amount - hidden)
	var absorbed: int = mini(amount, target.shield)
	var break_damage: int = target.shield_break_damage
	var break_bonus: int = target.shield_break_bonus
	var break_chill: int = target.shield_break_chill
	target.shield -= absorbed
	target.hp = maxi(0, target.hp - (amount - absorbed))
	events.append(GameEvent.new(&"DamageDealt", {
		"player": target.player, "amount": amount, "absorbed": absorbed, "source": source, "critical": critical,
		"smoke": hidden,
		"hp": target.hp, "shield": target.shield}))
	var broken: bool = absorbed > 0 and target.shield == 0
	if broken:
		target.clear_shield()
		events.append(GameEvent.new(&"ShieldBroken", {"player": target.player}))
	if target.hp <= 0:
		events.append(GameEvent.new(&"UnitEliminated", {"player": target.player}))
		return
	if not broken or not is_attack:
		return
	if break_bonus > 0:
		apply_status(target, "next_basic_bonus", break_bonus, events)
	if break_chill > 0:
		apply_status(attacker, "chill", break_chill, events)
	if break_damage > 0 and MapDef.distance(attacker.pos, target.pos) == 1:
		deal(state, target, attacker, break_damage, &"shield_break", events, false)


## Shade is harder to hit inside their own smoke.
static func _smoke_reduction(state: MatchState, unit: UnitState) -> int:
	var smoke: Dictionary = state.board.smoke.get(unit.pos, {})
	return smoke["reduction"] if smoke.get("owner", -1) == unit.player else 0


## `effect` may hold what happens when an attack breaks the shield.
static func give_shield(rules: RulesDef, unit: UnitState, amount: int, effect: Dictionary, events: Array[GameEvent]) -> void:
	if amount < unit.shield:
		return
	unit.shield = amount
	unit.shield_expires_in = rules.shield_duration_enemy_turns
	unit.shield_break_damage = effect.get("on_break_damage_adjacent", 0)
	unit.shield_break_bonus = effect.get("on_break_basic_bonus", 0)
	unit.shield_break_chill = effect.get("on_break_chill", 0)
	events.append(GameEvent.new(&"ShieldGained", {"player": unit.player, "shield": amount}))


static func heal(unit: UnitState, amount: int, events: Array[GameEvent]) -> void:
	var healed: int = mini(amount, unit.max_hp - unit.hp)
	unit.hp += healed
	events.append(GameEvent.new(&"Healed", {"player": unit.player, "amount": healed, "hp": unit.hp}))


## The sword has hit the enemy, or its owner has fed it.
static func feed(rules: RulesDef, unit: UnitState, amount: int, events: Array[GameEvent]) -> void:
	set_thirst(unit, mini(rules.thirst_max, unit.thirst + amount), events)


static func set_thirst(unit: UnitState, value: int, events: Array[GameEvent]) -> void:
	if value != unit.thirst:
		unit.thirst = value
		events.append(GameEvent.new(&"ThirstChanged", {"player": unit.player, "thirst": value}))


static func apply_status(unit: UnitState, status: String, amount: int, events: Array[GameEvent]) -> void:
	match status:
		"slow": unit.slow = maxi(unit.slow, amount)
		"root": unit.root = maxi(unit.root, amount)
		"power": unit.power = maxi(unit.power, amount)
		"haste": unit.haste = maxi(unit.haste, amount)
		"energy": unit.energy = maxi(unit.energy, amount)
		"chill": unit.chill += amount
		"next_basic_bonus": unit.next_basic_bonus = maxi(unit.next_basic_bonus, amount)
		_: push_error("Unknown status \"%s\"" % status)
	events.append(GameEvent.new(&"StatusApplied", {"player": unit.player, "status": status, "amount": unit.get(status)}))


## Sets fire to the free floor among these tiles. Nobody is hurt yet.
static func ignite(state: MatchState, rules: RulesDef, owner: int, tiles: Array[Vector2i], events: Array[GameEvent]) -> void:
	var lit: Array[Vector2i] = []
	for tile: Vector2i in tiles:
		if state.board.is_walkable(tile):
			state.board.fire[tile] = {"owner": owner, "timer": rules.fire_duration_enemy_turns + state.units[owner].boost(&"fire_turns")}
			lit.append(tile)
	if not lit.is_empty():
		events.append(GameEvent.new(&"FireLit", {"player": owner, "tiles": lit}))


## The fire under this unit hurts it, whoever lit it.
static func burn(state: MatchState, rules: RulesDef, unit: UnitState, events: Array[GameEvent]) -> void:
	if state.board.fire.has(unit.pos):
		deal(state, state.enemy_of(unit.player), unit, fire_damage(state, rules, unit), &"fire", events, false)


## The traps of the enemy under this unit go off. Not an attack. Docs/15 section 8.
static func spring(state: MatchState, unit: UnitState, events: Array[GameEvent]) -> void:
	for trap: Dictionary in state.board.traps.duplicate():
		if trap["pos"] != unit.pos or trap["owner"] == unit.player or unit.hp <= 0:
			continue
		state.board.traps.erase(trap)
		events.append(GameEvent.new(&"TrapSprung", {"player": trap["owner"], "tile": unit.pos}))
		deal(state, state.units[trap["owner"]], unit, trap["damage"], &"trap", events, false)
		if unit.hp <= 0:
			return
		if state.active_player == unit.player:
			state.move_left = maxi(0, state.move_left - int(trap["move_loss"]))
			events.append(GameEvent.new(&"MoveChanged", {"player": unit.player, "amount": -int(trap["move_loss"]), "move": state.move_left}))
		else:
			apply_status(unit, "slow", trap["move_loss"], events)


## Drawn at each burn. Docs/15 section 8.
static func fire_damage(state: MatchState, rules: RulesDef, unit: UnitState) -> int:
	return maxi(0, state.rng.between(rules.fire_damage[0], rules.fire_damage[1]) - unit.boost(&"fire_reduction"))


## What a burn takes on average, for the bots.
static func fire_damage_mean(rules: RulesDef, unit: UnitState) -> int:
	return maxi(0, (rules.fire_damage[0] + rules.fire_damage[1]) / 2 - unit.boost(&"fire_reduction"))


static func push(state: MatchState, shards: ShardSystem, attacker: UnitState, target: UnitState, tiles: int,
		events: Array[GameEvent]) -> void:
	_shove(state, shards, attacker, target, push_direction(attacker.pos, target.pos), tiles, true, events)


## Draws the target next to the attacker.
static func pull(state: MatchState, shards: ShardSystem, attacker: UnitState, target: UnitState, events: Array[GameEvent]) -> void:
	var tiles: int = MapDef.distance(attacker.pos, target.pos) - 1
	_shove(state, shards, attacker, target, push_direction(target.pos, attacker.pos), tiles, false, events)


## Drawn between the two numbers per tile, each raised by `bonus`, times the tiles left.
static func push_damage(state: MatchState, rules: RulesDef, tiles_left: int, bonus: int) -> int:
	var per_tile: Array = rules.push_damage_per_tile
	return state.rng.between((per_tile[0] + bonus) * tiles_left, (per_tile[1] + bonus) * tiles_left)


static func push_direction(from: Vector2i, to: Vector2i) -> Vector2i:
	var gap: Vector2i = to - from
	if absi(gap.x) >= absi(gap.y):
		return Vector2i(signi(gap.x), 0)
	return Vector2i(0, signi(gap.y))


## Tile by tile. The target takes the shards and the fire on the way.
## Stopped by an obstacle (only if `collides`) or a chasm: damage per tile it still had to go, the blocked one included.
static func _shove(state: MatchState, shards: ShardSystem, attacker: UnitState, target: UnitState, direction: Vector2i,
		tiles: int, collides: bool, events: Array[GameEvent]) -> void:
	var from: Vector2i = target.pos
	var hit: String = ""
	var left_to_go: int = 0
	for i: int in tiles:
		left_to_go = tiles - i
		var next: Vector2i = target.pos + direction
		if state.board.is_chasm(next):
			hit = "chasm"
			break
		if not state.is_free(next):
			hit = "collision"
			break
		var left: Vector2i = target.pos
		target.pos = next
		if state.board.is_special(next) or state.board.is_slab(left):
			events.append(GameEvent.new(&"UnitPushed", {"player": target.player, "from": from, "to": next, "collided": false}))
			from = next
			Scenery.leave(state, left, events)
			shards.enter(state, target, events)
			if target.hp <= 0:
				return
	events.append(GameEvent.new(&"UnitPushed", {
		"player": target.player, "from": from, "to": target.pos, "collided": hit == "collision"}))
	if hit == "chasm":
		deal(state, attacker, target, push_damage(state, shards.data.rules, left_to_go, 0), &"chasm", events)
	elif hit == "collision":
		if collides:
			deal(state, attacker, target, push_damage(state, shards.data.rules, left_to_go, attacker.boost(&"collision")), &"collision", events)
		if state.board.is_barrel(target.pos + direction) and not state.has_dead_unit():
			Scenery.explode(state, shards.data.rules, attacker.player, target.pos + direction, events)
