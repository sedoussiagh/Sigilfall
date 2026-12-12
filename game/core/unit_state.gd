class_name UnitState
extends RefCounted

const NO_POS: Vector2i = Vector2i(-1, -1)

var player: int
var class_id: StringName
var pos: Vector2i = NO_POS
var hp: int
var max_hp: int
var move: int
var shield: int
var shield_expires_in: int
var shield_break_damage: int
var ult_charge: int
var sigil_stacks: int
var slow: int
var root: int
var power: int
var haste: int
var next_basic_bonus: int
var cooldowns: Dictionary[StringName, int] = {}


static func create(owner: int, def: ClassDef) -> UnitState:
	var unit: UnitState = UnitState.new()
	unit.player = owner
	unit.class_id = def.id
	unit.hp = def.hp
	unit.max_hp = def.hp
	unit.move = def.move
	for ability: AbilityDef in def.abilities:
		unit.cooldowns[ability.id] = 0
	return unit


func is_placed() -> bool:
	return pos != NO_POS


func clear_shield() -> void:
	shield = 0
	shield_expires_in = 0
	shield_break_damage = 0


func duplicate_state() -> UnitState:
	var copy: UnitState = UnitState.new()
	copy.player = player
	copy.class_id = class_id
	copy.pos = pos
	copy.hp = hp
	copy.max_hp = max_hp
	copy.move = move
	copy.shield = shield
	copy.shield_expires_in = shield_expires_in
	copy.shield_break_damage = shield_break_damage
	copy.ult_charge = ult_charge
	copy.sigil_stacks = sigil_stacks
	copy.slow = slow
	copy.root = root
	copy.power = power
	copy.haste = haste
	copy.next_basic_bonus = next_basic_bonus
	copy.cooldowns = cooldowns.duplicate()
	return copy


func to_dict() -> Dictionary:
	var cooldown_dict: Dictionary = {}
	for id: StringName in cooldowns:
		cooldown_dict[String(id)] = cooldowns[id]
	return {
		"player": player, "class_id": String(class_id), "pos": [pos.x, pos.y], "hp": hp, "max_hp": max_hp,
		"move": move, "shield": shield, "shield_expires_in": shield_expires_in,
		"shield_break_damage": shield_break_damage, "ult_charge": ult_charge, "sigil_stacks": sigil_stacks,
		"slow": slow, "root": root, "power": power, "haste": haste, "next_basic_bonus": next_basic_bonus,
		"cooldowns": cooldown_dict,
	}


## Reverse of to_dict().
static func from_dict(source: Dictionary) -> UnitState:
	var unit: UnitState = UnitState.new()
	for key: String in source:
		if key not in ["class_id", "pos", "cooldowns"]:
			unit.set(key, source[key])
	unit.class_id = StringName(source["class_id"])
	unit.pos = Vector2i(source["pos"][0], source["pos"][1])
	for id: String in source["cooldowns"]:
		unit.cooldowns[StringName(id)] = source["cooldowns"][id]
	return unit
