class_name Combat
extends RefCounted
## Damage, shields, statuses and pushes. Docs/15 sections 5 to 8.


## Step 5 of the damage order, plus what a hit triggers: ult charge, broken shield, elimination.
static func deal(state: MatchState, rules: RulesDef, attacker: UnitState, target: UnitState, amount: int,
		source: StringName, events: Array[GameEvent], can_reflect: bool = true) -> void:
	if amount <= 0 or target.hp <= 0:
		return
	var absorbed: int = mini(amount, target.shield)
	var break_damage: int = target.shield_break_damage
	target.shield -= absorbed
	target.hp = maxi(0, target.hp - (amount - absorbed))
	events.append(GameEvent.new(&"DamageDealt", {
		"player": target.player, "amount": amount, "absorbed": absorbed, "source": source,
		"hp": target.hp, "shield": target.shield}))
	if attacker.player == state.active_player and not state.damage_charge_gained:
		state.damage_charge_gained = true
		gain_charge(rules, attacker, 1, events)
	if absorbed > 0 and target.shield == 0:
		target.clear_shield()
		events.append(GameEvent.new(&"ShieldBroken", {"player": target.player}))
	if target.hp <= 0:
		events.append(GameEvent.new(&"UnitEliminated", {"player": target.player}))
	elif can_reflect and absorbed > 0 and target.shield == 0 and break_damage > 0 \
			and MapDef.distance(attacker.pos, target.pos) == 1:
		deal(state, rules, target, attacker, break_damage, &"shield_break", events, false)


static func gain_charge(rules: RulesDef, unit: UnitState, amount: int, events: Array[GameEvent]) -> void:
	var before: int = unit.ult_charge
	unit.ult_charge = mini(rules.ult_threshold, unit.ult_charge + amount)
	if unit.ult_charge != before:
		events.append(GameEvent.new(&"UltCharged", {"player": unit.player, "charge": unit.ult_charge}))


static func give_shield(rules: RulesDef, unit: UnitState, amount: int, break_damage: int, events: Array[GameEvent]) -> void:
	if amount < unit.shield:
		return
	unit.shield = amount
	unit.shield_expires_in = rules.shield_duration_enemy_turns
	unit.shield_break_damage = break_damage
	events.append(GameEvent.new(&"ShieldGained", {"player": unit.player, "shield": amount}))


static func heal(unit: UnitState, amount: int, events: Array[GameEvent]) -> void:
	var healed: int = mini(amount, unit.max_hp - unit.hp)
	unit.hp += healed
	events.append(GameEvent.new(&"Healed", {"player": unit.player, "amount": healed, "hp": unit.hp}))


static func apply_status(unit: UnitState, status: String, amount: int, events: Array[GameEvent]) -> void:
	match status:
		"slow": unit.slow = maxi(unit.slow, amount)
		"root": unit.root = maxi(unit.root, amount)
		"power": unit.power = maxi(unit.power, amount)
		"haste": unit.haste = maxi(unit.haste, amount)
		_: push_error("Unknown status \"%s\"" % status)
	events.append(GameEvent.new(&"StatusApplied", {"player": unit.player, "status": status, "amount": amount}))


static func push(state: MatchState, rules: RulesDef, attacker: UnitState, target: UnitState, tiles: int,
		collision_damage: int, events: Array[GameEvent]) -> void:
	var direction: Vector2i = push_direction(attacker.pos, target.pos)
	var from: Vector2i = target.pos
	var hit: String = ""
	for i: int in tiles:
		var next: Vector2i = target.pos + direction
		if state.board.map.at(next) == MapDef.CHASM:
			hit = "chasm"
			break
		if not state.is_free(next):
			hit = "collision"
			break
		target.pos = next
	events.append(GameEvent.new(&"UnitPushed", {
		"player": target.player, "from": from, "to": target.pos, "collided": hit == "collision"}))
	if hit == "chasm":
		deal(state, rules, attacker, target, rules.chasm_push_damage, &"chasm", events)
	elif hit == "collision":
		deal(state, rules, attacker, target, collision_damage, &"collision", events)


static func push_direction(from: Vector2i, to: Vector2i) -> Vector2i:
	var gap: Vector2i = to - from
	if absi(gap.x) >= absi(gap.y):
		return Vector2i(signi(gap.x), 0)
	return Vector2i(0, signi(gap.y))
